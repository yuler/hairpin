package main

import (
	"bytes"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"

	"github.com/gorilla/websocket"
)

func startTestRelay(t *testing.T, cfg Config) (*Hub, string) {
	t.Helper()
	hub := NewHub(cfg)
	mux := http.NewServeMux()
	mux.HandleFunc("/ws", hub.HandleWS)
	srv := httptest.NewServer(mux)
	t.Cleanup(func() {
		hub.CloseAll()
		srv.Close()
	})
	wsURL := "ws" + strings.TrimPrefix(srv.URL, "http") + "/ws"
	return hub, wsURL
}

func dialWS(t *testing.T, url string) *websocket.Conn {
	t.Helper()
	conn, _, err := websocket.DefaultDialer.Dial(url, nil)
	if err != nil {
		t.Fatalf("dial %s: %v", url, err)
	}
	t.Cleanup(func() { _ = conn.Close() })
	return conn
}

func readControl(t *testing.T, conn *websocket.Conn) controlMsg {
	t.Helper()
	_ = conn.SetReadDeadline(time.Now().Add(2 * time.Second))
	mt, data, err := conn.ReadMessage()
	if err != nil {
		t.Fatalf("read control: %v", err)
	}
	if mt != websocket.TextMessage {
		t.Fatalf("expected text control frame, got %d", mt)
	}
	msg, err := decodeControl(data)
	if err != nil {
		t.Fatalf("decode control: %v", err)
	}
	return msg
}

func TestRelayPairAndBinaryForwarding(t *testing.T) {
	hub, baseURL := startTestRelay(t, Config{})

	host := dialWS(t, baseURL+"?role=host&room=4242")
	created := readControl(t, host)
	if created.Type != "created" || created.Room != "4242" {
		t.Fatalf("unexpected created msg: %+v", created)
	}

	guest := dialWS(t, baseURL+"?role=guest&room=4242")
	hostPaired := readControl(t, host)
	guestPaired := readControl(t, guest)
	if hostPaired.Type != "paired" || guestPaired.Type != "paired" {
		t.Fatalf("expected paired on both peers: host=%+v guest=%+v", hostPaired, guestPaired)
	}
	if hub.RoomCount() != 1 {
		t.Fatalf("expected 1 room, got %d", hub.RoomCount())
	}

	// Send invalid magic packet (should be silently dropped), then valid PK packet.
	if err := host.WriteMessage(websocket.BinaryMessage, []byte{0x00, 0x00, 0x01}); err != nil {
		t.Fatalf("write invalid: %v", err)
	}
	validPacket := []byte{0x4B, 0x50, 0x09, 0x01, 0x02, 0x03}
	if err := host.WriteMessage(websocket.BinaryMessage, validPacket); err != nil {
		t.Fatalf("write valid: %v", err)
	}

	_ = guest.SetReadDeadline(time.Now().Add(2 * time.Second))
	mt, got, err := guest.ReadMessage()
	if err != nil {
		t.Fatalf("guest read: %v", err)
	}
	if mt != websocket.BinaryMessage || !bytes.Equal(got, validPacket) {
		t.Fatalf("expected valid packet %x, got mt=%d %x", validPacket, mt, got)
	}

	// Third peer attempting to join the same room gets room_full.
	extra := dialWS(t, baseURL+"?role=guest&room=4242")
	errMsg := readControl(t, extra)
	if errMsg.Type != "error" || errMsg.Code != "room_full" {
		t.Fatalf("expected room_full, got %+v", errMsg)
	}

	// Host disconnects -> Guest receives peer_left and room is cleaned up.
	_ = host.Close()
	leftMsg := readControl(t, guest)
	if leftMsg.Type != "peer_left" {
		t.Fatalf("expected peer_left, got %+v", leftMsg)
	}
}

func TestRelayRoomNotFoundAndCollisionReassign(t *testing.T) {
	_, baseURL := startTestRelay(t, Config{})

	guest := dialWS(t, baseURL+"?role=guest&room=9999")
	errMsg := readControl(t, guest)
	if errMsg.Type != "error" || errMsg.Code != "room_not_found" {
		t.Fatalf("expected room_not_found, got %+v", errMsg)
	}

	host1 := dialWS(t, baseURL+"?role=host&room=1234")
	msg1 := readControl(t, host1)
	if msg1.Room != "1234" {
		t.Fatalf("expected 1234, got %+v", msg1)
	}

	// Second host requesting occupied code 1234 receives an auto-reassigned 4-digit code.
	host2 := dialWS(t, baseURL+"?role=host&room=1234")
	msg2 := readControl(t, host2)
	if msg2.Type != "created" || msg2.Room == "1234" || !isValidRoomCode(msg2.Room) {
		t.Fatalf("expected reassigned 4-digit code, got %+v", msg2)
	}
}

func TestRelayTTLSweepAndRateLimit(t *testing.T) {
	hub, baseURL := startTestRelay(t, Config{
		IdleTTL:      50 * time.Millisecond,
		MaxMsgPerSec: 5,
	})

	host := dialWS(t, baseURL+"?role=host&room=7777")
	_ = readControl(t, host)
	if hub.RoomCount() != 1 {
		t.Fatalf("expected 1 room")
	}

	// Exceed rate limit (5 msg/s)
	for i := 0; i < 8; i++ {
		_ = host.WriteMessage(websocket.BinaryMessage, []byte{0x4B, 0x50, 0x04})
	}
	rateMsg := readControl(t, host)
	if rateMsg.Type != "error" || rateMsg.Code != "rate_limited" {
		t.Fatalf("expected rate_limited, got %+v", rateMsg)
	}

	// Create another room and verify TTL sweep removes it.
	host2 := dialWS(t, baseURL+"?role=host&room=8888")
	_ = readControl(t, host2)
	hub.SweepExpired(time.Now().Add(time.Second))
	if hub.RoomCount() != 0 {
		t.Fatalf("expected 0 rooms after sweep, got %d", hub.RoomCount())
	}
}
