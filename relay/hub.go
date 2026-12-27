package main

import (
	"context"
	"crypto/rand"
	"encoding/json"
	"fmt"
	"math/big"
	"net"
	"net/http"
	"strings"
	"sync"
	"time"

	"github.com/gorilla/websocket"
)

// PKPacket little-endian magic bytes (0x504B = "PK").
var pkMagic = [2]byte{0x4B, 0x50}

type Config struct {
	IdleTTL         time.Duration
	MaxRoomLifetime time.Duration
	SweepInterval   time.Duration
	MaxPayloadBytes int64
	MaxMsgPerSec    int
	MaxConnsPerIP   int
	PingInterval    time.Duration
	ReadTimeout     time.Duration
}

type controlMsg struct {
	Type string `json:"type"`
	Room string `json:"room,omitempty"`
	Code string `json:"code,omitempty"`
}

type peer struct {
	conn    *websocket.Conn
	role    string // "host" or "guest"
	room    string
	ip      string
	writeMu sync.Mutex
	closed  bool
}

func (p *peer) sendJSON(msg controlMsg) error {
	p.writeMu.Lock()
	defer p.writeMu.Unlock()
	if p.closed {
		return net.ErrClosed
	}
	_ = p.conn.SetWriteDeadline(time.Now().Add(5 * time.Second))
	return p.conn.WriteJSON(msg)
}

func (p *peer) sendBinary(payload []byte) error {
	p.writeMu.Lock()
	defer p.writeMu.Unlock()
	if p.closed {
		return net.ErrClosed
	}
	_ = p.conn.SetWriteDeadline(time.Now().Add(5 * time.Second))
	return p.conn.WriteMessage(websocket.BinaryMessage, payload)
}

func (p *peer) sendPing() error {
	p.writeMu.Lock()
	defer p.writeMu.Unlock()
	if p.closed {
		return net.ErrClosed
	}
	_ = p.conn.SetWriteDeadline(time.Now().Add(5 * time.Second))
	return p.conn.WriteMessage(websocket.PingMessage, nil)
}

func (p *peer) close() {
	p.writeMu.Lock()
	defer p.writeMu.Unlock()
	if p.closed {
		return
	}
	p.closed = true
	_ = p.conn.Close()
}

type room struct {
	code       string
	host       *peer
	guest      *peer
	createdAt  time.Time
	lastActive time.Time
}

type Hub struct {
	cfg      Config
	upgrader websocket.Upgrader

	mu      sync.Mutex
	rooms   map[string]*room
	ipConns map[string]int
}

func NewHub(cfg Config) *Hub {
	if cfg.MaxPayloadBytes <= 0 {
		cfg.MaxPayloadBytes = 2048
	}
	if cfg.MaxMsgPerSec <= 0 {
		cfg.MaxMsgPerSec = 120
	}
	if cfg.MaxConnsPerIP <= 0 {
		cfg.MaxConnsPerIP = 16
	}
	if cfg.IdleTTL <= 0 {
		cfg.IdleTTL = 5 * time.Minute
	}
	if cfg.MaxRoomLifetime <= 0 {
		cfg.MaxRoomLifetime = 15 * time.Minute
	}
	if cfg.SweepInterval <= 0 {
		cfg.SweepInterval = 30 * time.Second
	}
	if cfg.PingInterval <= 0 {
		cfg.PingInterval = 15 * time.Second
	}
	if cfg.ReadTimeout <= 0 {
		cfg.ReadTimeout = 35 * time.Second
	}

	return &Hub{
		cfg: cfg,
		upgrader: websocket.Upgrader{
			ReadBufferSize:  2048,
			WriteBufferSize: 2048,
			CheckOrigin:     func(_ *http.Request) bool { return true },
		},
		rooms:   make(map[string]*room),
		ipConns: make(map[string]int),
	}
}

func (h *Hub) RoomCount() int {
	h.mu.Lock()
	defer h.mu.Unlock()
	return len(h.rooms)
}

func (h *Hub) RunSweeper(ctx context.Context) {
	ticker := time.NewTicker(h.cfg.SweepInterval)
	defer ticker.Stop()
	for {
		select {
		case <-ctx.Done():
			return
		case <-ticker.C:
			h.SweepExpired(time.Now())
		}
	}
}

func (h *Hub) SweepExpired(now time.Time) {
	var toClose []*peer
	h.mu.Lock()
	for code, r := range h.rooms {
		idleExpired := now.Sub(r.lastActive) > h.cfg.IdleTTL
		lifeExpired := now.Sub(r.createdAt) > h.cfg.MaxRoomLifetime
		if idleExpired || lifeExpired {
			if r.host != nil {
				toClose = append(toClose, r.host)
			}
			if r.guest != nil {
				toClose = append(toClose, r.guest)
			}
			delete(h.rooms, code)
		}
	}
	h.mu.Unlock()
	for _, p := range toClose {
		p.close()
	}
}

func (h *Hub) CloseAll() {
	var toClose []*peer
	h.mu.Lock()
	for code, r := range h.rooms {
		if r.host != nil {
			toClose = append(toClose, r.host)
		}
		if r.guest != nil {
			toClose = append(toClose, r.guest)
		}
		delete(h.rooms, code)
	}
	h.mu.Unlock()
	for _, p := range toClose {
		p.close()
	}
}

func (h *Hub) HandleWS(w http.ResponseWriter, r *http.Request) {
	ip := clientIP(r)
	if !h.acquireIP(ip) {
		http.Error(w, "too many connections", http.StatusTooManyRequests)
		return
	}

	role := r.URL.Query().Get("role")
	requestedRoom := strings.TrimSpace(r.URL.Query().Get("room"))

	conn, err := h.upgrader.Upgrade(w, r, nil)
	if err != nil {
		h.releaseIP(ip)
		return
	}

	p := &peer{conn: conn, role: role, ip: ip}
	defer func() {
		h.detachPeer(p)
		p.close()
		h.releaseIP(ip)
	}()

	if role != "host" && role != "guest" {
		_ = p.sendJSON(controlMsg{Type: "error", Code: "invalid_role"})
		return
	}

	var assignedCode string
	var pairedHost *peer

	switch role {
	case "host":
		code, ok := h.createRoom(p, requestedRoom)
		if !ok {
			_ = p.sendJSON(controlMsg{Type: "error", Code: "room_unavailable"})
			return
		}
		assignedCode = code
		p.room = assignedCode
		if err := p.sendJSON(controlMsg{Type: "created", Room: assignedCode}); err != nil {
			return
		}
	case "guest":
		if !isValidRoomCode(requestedRoom) {
			_ = p.sendJSON(controlMsg{Type: "error", Code: "invalid_room"})
			return
		}
		hostPeer, errCode := h.joinRoom(p, requestedRoom)
		if errCode != "" {
			_ = p.sendJSON(controlMsg{Type: "error", Code: errCode})
			return
		}
		assignedCode = requestedRoom
		p.room = assignedCode
		pairedHost = hostPeer
	}

	if pairedHost != nil {
		msg := controlMsg{Type: "paired", Room: assignedCode}
		_ = pairedHost.sendJSON(msg)
		if err := p.sendJSON(msg); err != nil {
			return
		}
	}

	h.pump(p)
}

func (h *Hub) pump(p *peer) {
	p.conn.SetReadLimit(h.cfg.MaxPayloadBytes)
	_ = p.conn.SetReadDeadline(time.Now().Add(h.cfg.ReadTimeout))
	p.conn.SetPongHandler(func(string) error {
		_ = p.conn.SetReadDeadline(time.Now().Add(h.cfg.ReadTimeout))
		return nil
	})

	done := make(chan struct{})
	defer close(done)
	go func() {
		ticker := time.NewTicker(h.cfg.PingInterval)
		defer ticker.Stop()
		for {
			select {
			case <-done:
				return
			case <-ticker.C:
				if err := p.sendPing(); err != nil {
					p.close()
					return
				}
			}
		}
	}()

	windowStart := time.Now()
	windowCount := 0

	for {
		msgType, data, err := p.conn.ReadMessage()
		if err != nil {
			return
		}
		now := time.Now()
		_ = p.conn.SetReadDeadline(now.Add(h.cfg.ReadTimeout))

		if now.Sub(windowStart) >= time.Second {
			windowStart = now
			windowCount = 0
		}
		windowCount++
		if windowCount > h.cfg.MaxMsgPerSec {
			_ = p.sendJSON(controlMsg{Type: "error", Code: "rate_limited"})
			return
		}

		if msgType != websocket.BinaryMessage {
			continue
		}
		if len(data) < 3 || data[0] != pkMagic[0] || data[1] != pkMagic[1] {
			continue
		}

		target := h.peerTarget(p, now)
		if target != nil {
			_ = target.sendBinary(data)
		}
	}
}

func (h *Hub) createRoom(host *peer, requested string) (string, bool) {
	h.mu.Lock()
	defer h.mu.Unlock()

	now := time.Now()
	code := ""
	if isValidRoomCode(requested) {
		if _, exists := h.rooms[requested]; !exists {
			code = requested
		}
	}
	if code == "" {
		for range 32 {
			candidate := randomRoomCode()
			if _, exists := h.rooms[candidate]; !exists {
				code = candidate
				break
			}
		}
	}
	if code == "" {
		return "", false
	}
	h.rooms[code] = &room{
		code:       code,
		host:       host,
		createdAt:  now,
		lastActive: now,
	}
	return code, true
}

func (h *Hub) joinRoom(guest *peer, code string) (*peer, string) {
	h.mu.Lock()
	defer h.mu.Unlock()

	r, ok := h.rooms[code]
	if !ok || r.host == nil {
		return nil, "room_not_found"
	}
	if r.guest != nil {
		return nil, "room_full"
	}
	r.guest = guest
	r.lastActive = time.Now()
	return r.host, ""
}

func (h *Hub) peerTarget(p *peer, now time.Time) *peer {
	h.mu.Lock()
	defer h.mu.Unlock()
	r, ok := h.rooms[p.room]
	if !ok {
		return nil
	}
	r.lastActive = now
	if r.host == p {
		return r.guest
	}
	if r.guest == p {
		return r.host
	}
	return nil
}

func (h *Hub) detachPeer(p *peer) {
	if p.room == "" {
		return
	}
	var other *peer
	h.mu.Lock()
	if r, ok := h.rooms[p.room]; ok {
		if r.host == p {
			r.host = nil
			other = r.guest
		} else if r.guest == p {
			r.guest = nil
			other = r.host
		}
		if r.host == nil && r.guest == nil {
			delete(h.rooms, p.room)
		} else if r.host == nil {
			// Host left; tear down the room so the Guest is notified immediately.
			delete(h.rooms, p.room)
		}
	}
	h.mu.Unlock()
	if other != nil {
		_ = other.sendJSON(controlMsg{Type: "peer_left"})
	}
}

func (h *Hub) acquireIP(ip string) bool {
	h.mu.Lock()
	defer h.mu.Unlock()
	if h.ipConns[ip] >= h.cfg.MaxConnsPerIP {
		return false
	}
	h.ipConns[ip]++
	return true
}

func (h *Hub) releaseIP(ip string) {
	h.mu.Lock()
	defer h.mu.Unlock()
	if h.ipConns[ip] <= 1 {
		delete(h.ipConns, ip)
	} else {
		h.ipConns[ip]--
	}
}

func isValidRoomCode(code string) bool {
	if len(code) != 4 {
		return false
	}
	for i := 0; i < 4; i++ {
		if code[i] < '0' || code[i] > '9' {
			return false
		}
	}
	return true
}

func randomRoomCode() string {
	n, err := rand.Int(rand.Reader, big.NewInt(9000))
	if err != nil {
		return fmt.Sprintf("%04d", time.Now().UnixNano()%9000+1000)
	}
	return fmt.Sprintf("%04d", n.Int64()+1000)
}

func clientIP(r *http.Request) string {
	if xff := r.Header.Get("X-Forwarded-For"); xff != "" {
		if first, _, ok := strings.Cut(xff, ","); ok {
			return strings.TrimSpace(first)
		}
		return strings.TrimSpace(xff)
	}
	host, _, err := net.SplitHostPort(r.RemoteAddr)
	if err != nil {
		return r.RemoteAddr
	}
	return host
}

// Helper for tests to read JSON control messages cleanly.
func decodeControl(raw []byte) (controlMsg, error) {
	var msg controlMsg
	err := json.Unmarshal(raw, &msg)
	return msg, err
}
