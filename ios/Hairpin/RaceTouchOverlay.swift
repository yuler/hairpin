import HairpinKit
import SwiftUI
import UIKit

/// Input capture mode for the full-screen landscape multi-touch surface.
enum RaceTouchCaptureMode: Equatable {
    case touchZones
    case tiltHandbrake
    case disabled
}

/// UIKit multi-touch capture layer supporting simultaneous two-finger left/right steering
/// (36% side hot zones) and touch-anywhere handbrake in Tilt mode, while excluding the
/// top floating HUD and bottom Home Indicator strip.
struct RaceMultiTouchPad: UIViewRepresentable {
    let mode: RaceTouchCaptureMode
    let onTouchZonesChanged: (Bool, Bool) -> Void
    let onTiltHandbrakeChanged: (Bool) -> Void

    func makeUIView(context: Context) -> MultiTouchRacePadView {
        let view = MultiTouchRacePadView()
        view.backgroundColor = .clear
        view.isMultipleTouchEnabled = true
        view.isExclusiveTouch = false
        view.onTouchZonesChanged = onTouchZonesChanged
        view.onTiltHandbrakeChanged = onTiltHandbrakeChanged
        view.captureMode = mode
        return view
    }

    func updateUIView(_ uiView: MultiTouchRacePadView, context: Context) {
        uiView.onTouchZonesChanged = onTouchZonesChanged
        uiView.onTiltHandbrakeChanged = onTiltHandbrakeChanged
        if uiView.captureMode != mode {
            uiView.captureMode = mode
        }
    }
}

final class MultiTouchRacePadView: UIView {
    static let sideZoneRatio: CGFloat = 0.36
    static let topExclusionHeight: CGFloat = 62
    static let bottomExclusionHeight: CGFloat = 26

    private enum Zone {
        case left
        case right
        case anywhere
    }

    var onTouchZonesChanged: ((Bool, Bool) -> Void)?
    var onTiltHandbrakeChanged: ((Bool) -> Void)?

    var captureMode: RaceTouchCaptureMode = .disabled {
        didSet {
            guard oldValue != captureMode else { return }
            clearAllTouches()
        }
    }

    private var activeTouches: [ObjectIdentifier: Zone] = [:]
    private var lastReportedLeft: Bool = false
    private var lastReportedRight: Bool = false
    private var lastReportedTiltHandbrake: Bool = false

    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        guard captureMode != .disabled, bounds.width > 0, bounds.height > 0 else {
            return false
        }
        let topLimit = safeAreaInsets.top + Self.topExclusionHeight
        let bottomLimit = bounds.height - max(Self.bottomExclusionHeight, safeAreaInsets.bottom + 14)
        guard point.y >= topLimit, point.y <= bottomLimit else {
            return false
        }

        switch captureMode {
        case .disabled:
            return false
        case .tiltHandbrake:
            return true
        case .touchZones:
            let leftEdge = bounds.width * Self.sideZoneRatio
            let rightEdge = bounds.width * (1.0 - Self.sideZoneRatio)
            return point.x <= leftEdge || point.x >= rightEdge
        }
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        updateZones(for: touches)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        updateZones(for: touches)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        removeTouches(touches)
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        removeTouches(touches)
    }

    private func updateZones(for touches: Set<UITouch>) {
        guard captureMode != .disabled else {
            clearAllTouches()
            return
        }
        for touch in touches {
            let id = ObjectIdentifier(touch)
            let loc = touch.location(in: self)
            if let zone = zone(for: loc) {
                activeTouches[id] = zone
            } else {
                activeTouches.removeValue(forKey: id)
            }
        }
        emitState()
    }

    private func removeTouches(_ touches: Set<UITouch>) {
        for touch in touches {
            activeTouches.removeValue(forKey: ObjectIdentifier(touch))
        }
        emitState()
    }

    private func clearAllTouches() {
        activeTouches.removeAll()
        emitState()
    }

    private func zone(for point: CGPoint) -> Zone? {
        guard bounds.width > 0, bounds.height > 0 else { return nil }
        switch captureMode {
        case .disabled:
            return nil
        case .tiltHandbrake:
            return .anywhere
        case .touchZones:
            let leftEdge = bounds.width * Self.sideZoneRatio
            let rightEdge = bounds.width * (1.0 - Self.sideZoneRatio)
            if point.x <= leftEdge { return .left }
            if point.x >= rightEdge { return .right }
            return nil
        }
    }

    private func emitState() {
        let left = activeTouches.values.contains(.left)
        let right = activeTouches.values.contains(.right)
        let tiltBrake = captureMode == .tiltHandbrake && !activeTouches.isEmpty

        if left != lastReportedLeft || right != lastReportedRight {
            lastReportedLeft = left
            lastReportedRight = right
            onTouchZonesChanged?(left, right)
        }
        if tiltBrake != lastReportedTiltHandbrake {
            lastReportedTiltHandbrake = tiltBrake
            onTiltHandbrakeChanged?(tiltBrake)
        }
    }
}

/// Visual touch zone boundaries and fading onboarding captions for landscape phone play.
struct TouchZoneVisualOverlay: View {
    let inputSource: InputSource
    let leftPressed: Bool
    let rightPressed: Bool
    let showOnboardingHints: Bool
    let palette: CompanionPalette

    private var isDualHandbrake: Bool { leftPressed && rightPressed }

    var body: some View {
        GeometryReader { geo in
            let zoneW = geo.size.width * MultiTouchRacePadView.sideZoneRatio
            let topInset: CGFloat = 58
            let bottomInset: CGFloat = 24
            let zoneH = max(80, geo.size.height - topInset - bottomInset)

            ZStack {
                if inputSource == .phoneTouch {
                    HStack(spacing: 0) {
                        zoneSurface(
                            isLeft: true,
                            isActive: leftPressed,
                            width: zoneW,
                            height: zoneH
                        )
                        Spacer(minLength: 0)
                        zoneSurface(
                            isLeft: false,
                            isActive: rightPressed,
                            width: zoneW,
                            height: zoneH
                        )
                    }
                    .padding(.top, topInset)
                    .padding(.bottom, bottomInset)

                    if showOnboardingHints {
                        VStack {
                            Text("touch_hint_handbrake")
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .foregroundStyle(.white.opacity(0.92))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 5)
                                .background(Color.black.opacity(0.62), in: Capsule())
                                .overlay(Capsule().stroke(Color.white.opacity(0.24), lineWidth: 1))
                                .padding(.top, topInset + 8)
                            Spacer()
                        }
                        .transition(.opacity)
                    }
                } else if inputSource == .phoneTilt && showOnboardingHints {
                    VStack {
                        Spacer()
                        HStack {
                            Spacer()
                            Text("tilt_hint_handbrake")
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .foregroundStyle(.white.opacity(0.88))
                                .padding(.horizontal, 11)
                                .padding(.vertical, 5)
                                .background(Color.black.opacity(0.58), in: Capsule())
                                .overlay(Capsule().stroke(Color.white.opacity(0.22), lineWidth: 1))
                                .padding(.trailing, 20)
                                .padding(.bottom, 26)
                        }
                    }
                    .transition(.opacity)
                }
            }
            .animation(.easeOut(duration: 0.45), value: showOnboardingHints)
        }
        .allowsHitTesting(false)
    }

    private func zoneSurface(isLeft: Bool, isActive: Bool, width: CGFloat, height: CGFloat) -> some View {
        let activeColor = isDualHandbrake ? palette.accentRed : palette.accentCyan
        let fillOpacity: Double = isActive ? 0.14 : (showOnboardingHints ? 0.08 : 0.0)
        let borderOpacity: Double = isActive ? 0.65 : (showOnboardingHints ? 0.36 : 0.12)

        return ZStack {
            Rectangle()
                .fill(activeColor.opacity(fillOpacity))

            HStack {
                if isLeft { Spacer() }
                Rectangle()
                    .fill(.clear)
                    .frame(width: 1.5)
                    .overlay(
                        Path { path in
                            path.move(to: CGPoint(x: 0.75, y: 8))
                            path.addLine(to: CGPoint(x: 0.75, y: max(8, height - 8)))
                        }
                        .stroke(
                            (isActive || showOnboardingHints ? activeColor : Color.white).opacity(borderOpacity),
                            style: StrokeStyle(lineWidth: 1.2, dash: [6, 6])
                        )
                    )
                if !isLeft { Spacer() }
            }

            if showOnboardingHints {
                VStack(spacing: 6) {
                    Image(systemName: isLeft ? "chevron.left.2" : "chevron.right.2")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(palette.accentCyan)
                    Text(isLeft ? "touch_hint_left_steer" : "touch_hint_right_steer")
                        .font(.system(size: 11.5, weight: .bold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.92))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Color.black.opacity(0.58), in: Capsule())
                        .overlay(Capsule().stroke(palette.accentCyan.opacity(0.45), lineWidth: 1))
                }
            }
        }
        .frame(width: width, height: height)
    }
}
