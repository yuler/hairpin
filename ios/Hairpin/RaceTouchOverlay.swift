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
/// (compact 23% × 50% lower-corner hot zones) and touch-anywhere handbrake in Tilt mode,
/// while carving out the top floating HUD and bottom Brake + Telemetry + Nitro FAB dock.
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
    struct TouchZoneMetrics {
        let leftEdge: CGFloat
        let rightEdge: CGFloat
        let topY: CGFloat
        let bottomY: CGFloat
        let width: CGFloat
        let height: CGFloat
    }

    static let sideZoneRatio: CGFloat = 0.23
    static let touchZoneHeightRatio: CGFloat = 0.50
    static let touchZoneMinHeight: CGFloat = 132
    static let touchZoneMaxHeight: CGFloat = 216
    static let touchZoneSideInset: CGFloat = 20
    static let touchZoneBottomInset: CGFloat = 20
    static let topExclusionHeight: CGFloat = 62
    static let bottomExclusionHeight: CGFloat = 20
    /// Carved-out bottom-center dock bounding box covering BRAKE FAB (58pt) + Telemetry Card (~224pt) + NITRO FAB (58pt).
    static let bottomDockExclusionWidth: CGFloat = 396
    static let bottomDockExclusionHeight: CGFloat = 86

    /// Shared geometry for both hit-testing (`MultiTouchRacePadView`) and dashed visuals (`TouchZoneVisualOverlay`)
    /// so the interactive hot zones stay 1:1 aligned with the compact lower-corner thumb pads.
    static func touchZoneMetrics(in size: CGSize) -> TouchZoneMetrics {
        let bottomY = max(topExclusionHeight + 80, size.height - touchZoneBottomInset)
        let maxAvailableH = max(80, bottomY - topExclusionHeight)
        let targetH = min(touchZoneMaxHeight, max(touchZoneMinHeight, size.height * touchZoneHeightRatio))
        let height = min(maxAvailableH, targetH)
        let topY = bottomY - height
        let leftEdge = size.width * sideZoneRatio
        let rightEdge = size.width * (1.0 - sideZoneRatio)
        let width = max(84, leftEdge - touchZoneSideInset)
        return TouchZoneMetrics(
            leftEdge: leftEdge,
            rightEdge: rightEdge,
            topY: topY,
            bottomY: bottomY,
            width: width,
            height: height
        )
    }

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

    private func isInsideBottomDockExclusion(_ point: CGPoint) -> Bool {
        let dockW = min(Self.bottomDockExclusionWidth, bounds.width * 0.72)
        let dockLeft = (bounds.width - dockW) * 0.5
        let dockRight = dockLeft + dockW
        let dockTop = bounds.height - safeAreaInsets.bottom - Self.bottomDockExclusionHeight
        return point.x >= dockLeft && point.x <= dockRight && point.y >= dockTop
    }

    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        guard captureMode != .disabled, bounds.width > 0, bounds.height > 0 else {
            return false
        }
        if isInsideBottomDockExclusion(point) {
            return false
        }

        switch captureMode {
        case .disabled:
            return false
        case .tiltHandbrake:
            let topLimit = safeAreaInsets.top + Self.topExclusionHeight
            let bottomLimit = bounds.height - max(Self.bottomExclusionHeight, safeAreaInsets.bottom + 8)
            return point.y >= topLimit && point.y <= bottomLimit
        case .touchZones:
            let metrics = Self.touchZoneMetrics(in: bounds.size)
            let bottomLimit = bounds.height - max(8, safeAreaInsets.bottom * 0.5)
            guard point.y >= metrics.topY, point.y <= bottomLimit else {
                return false
            }
            return point.x <= metrics.leftEdge || point.x >= metrics.rightEdge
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
        guard bounds.width > 0, bounds.height > 0, !isInsideBottomDockExclusion(point) else { return nil }
        switch captureMode {
        case .disabled:
            return nil
        case .tiltHandbrake:
            return .anywhere
        case .touchZones:
            let metrics = Self.touchZoneMetrics(in: bounds.size)
            guard point.y >= metrics.topY else { return nil }
            if point.x <= metrics.leftEdge { return .left }
            if point.x >= metrics.rightEdge { return .right }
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

/// Prototype 04 & 05 Visual Touch Zones:
/// - Rounded dashed rectangles (`22pt` radius) inset from edges
/// - Persistent subtle `‹` / `›` chevrons + gold steering glow + red dual-hold handbrake glow & `手刹` tag
/// - Circular gold flick ripple + floating `甩尾起漂` tag on short-tap flick
/// - Persistent `点空白处 = 手刹` bottom-right pill in Tilt mode
struct TouchZoneVisualOverlay: View {
    let inputSource: InputSource
    let leftPressed: Bool
    let rightPressed: Bool
    let isHandbrakeActive: Bool
    let flickSide: Int // -1 left, +1 right, 0 none
    let showOnboardingHints: Bool
    let palette: CompanionPalette

    private var isDualHandbrake: Bool { leftPressed && rightPressed }

    var body: some View {
        GeometryReader { geo in
            let metrics = MultiTouchRacePadView.touchZoneMetrics(in: geo.size)
            let sideInset = MultiTouchRacePadView.touchZoneSideInset
            let bottomInset = MultiTouchRacePadView.touchZoneBottomInset
            let badgeTopInset: CGFloat = 60

            ZStack {
                if inputSource == .phoneTouch {
                    VStack(spacing: 0) {
                        Spacer(minLength: 0)
                        HStack(spacing: 0) {
                            zoneSurface(
                                isLeft: true,
                                isActive: leftPressed,
                                showFlickRipple: flickSide < 0,
                                width: metrics.width,
                                height: metrics.height
                            )
                            Spacer(minLength: 0)
                            zoneSurface(
                                isLeft: false,
                                isActive: rightPressed,
                                showFlickRipple: flickSide > 0,
                                width: metrics.width,
                                height: metrics.height
                            )
                        }
                    }
                    .padding(.horizontal, sideInset)
                    .padding(.bottom, bottomInset)

                    if isDualHandbrake {
                        VStack {
                            Text("touch_handbrake_badge")
                                .font(.system(size: 12, weight: .black, design: .rounded))
                                .foregroundStyle(palette.accentRed)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 5)
                                .background(palette.accentRed.opacity(0.18), in: Capsule())
                                .overlay(Capsule().stroke(palette.accentRed.opacity(0.75), lineWidth: 1.2))
                                .padding(.top, badgeTopInset)
                            Spacer()
                        }
                        .transition(.opacity.combined(with: .scale(scale: 0.92)))
                    } else if showOnboardingHints {
                        VStack {
                            Text("touch_hint_handbrake")
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .foregroundStyle(.white.opacity(0.92))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 5)
                                .background(Color.black.opacity(0.62), in: Capsule())
                                .overlay(Capsule().stroke(Color.white.opacity(0.24), lineWidth: 1))
                                .padding(.top, badgeTopInset)
                            Spacer()
                        }
                        .transition(.opacity)
                    }
                } else if inputSource == .phoneTilt {
                    VStack {
                        Spacer()
                        HStack {
                            Spacer()
                            Text("tilt_hint_handbrake_short")
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .foregroundStyle(.white.opacity(isHandbrakeActive ? 0.95 : 0.72))
                                .padding(.horizontal, 11)
                                .padding(.vertical, 5)
                                .background(
                                    (isHandbrakeActive ? palette.accentRed.opacity(0.24) : Color.black.opacity(0.54)),
                                    in: Capsule()
                                )
                                .overlay(
                                    Capsule().stroke(
                                        isHandbrakeActive ? palette.accentRed.opacity(0.7) : Color.white.opacity(0.18),
                                        lineWidth: 1
                                    )
                                )
                                .padding(.trailing, 18)
                                .padding(.bottom, 22)
                        }
                    }
                }
            }
            .animation(.easeOut(duration: 0.25), value: showOnboardingHints)
            .animation(.easeOut(duration: 0.16), value: flickSide)
            .animation(.easeOut(duration: 0.14), value: isDualHandbrake)
        }
        .allowsHitTesting(false)
    }

    private func zoneSurface(
        isLeft: Bool,
        isActive: Bool,
        showFlickRipple: Bool,
        width: CGFloat,
        height: CGFloat
    ) -> some View {
        let activeColor = isDualHandbrake ? palette.accentRed : palette.accentGold
        let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
        let borderOpacity: Double = isActive ? 0.78 : (showOnboardingHints ? 0.36 : 0.14)

        return ZStack {
            if isActive {
                shape
                    .fill(
                        RadialGradient(
                            colors: [activeColor.opacity(0.26), activeColor.opacity(0.03)],
                            center: .center,
                            startRadius: 10,
                            endRadius: max(width, height) * 0.65
                        )
                    )
            } else if showOnboardingHints {
                shape.fill(Color.white.opacity(0.04))
            }

            shape
                .stroke(
                    (isActive ? activeColor : Color.white).opacity(borderOpacity),
                    style: StrokeStyle(lineWidth: isActive ? 1.5 : 1.1, dash: [6, 6])
                )

            // Persistent subtle directional chevron (`‹` / `›`)
            Image(systemName: isLeft ? "chevron.left" : "chevron.right")
                .font(.system(size: 28, weight: .semibold))
                .foregroundStyle(isActive ? activeColor : Color.white.opacity(showOnboardingHints ? 0.55 : 0.20))

            // Flick ripple ring + floating gold `甩尾起漂` tag
            if showFlickRipple {
                VStack(spacing: 8) {
                    Circle()
                        .stroke(palette.accentGold.opacity(0.85), lineWidth: 2)
                        .frame(width: 56, height: 56)
                        .background(palette.accentGold.opacity(0.14), in: Circle())
                    Text("touch_flick_badge")
                        .font(.system(size: 11.5, weight: .black, design: .rounded))
                        .foregroundStyle(palette.accentGold)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Color.black.opacity(0.68), in: Capsule())
                        .overlay(Capsule().stroke(palette.accentGold.opacity(0.75), lineWidth: 1))
                }
                .transition(.scale(scale: 0.75).combined(with: .opacity))
            } else if showOnboardingHints {
                VStack {
                    Spacer()
                    Text(isLeft ? "touch_hint_left_steer" : "touch_hint_right_steer")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.92))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Color.black.opacity(0.58), in: Capsule())
                        .overlay(Capsule().stroke(palette.accentGold.opacity(0.45), lineWidth: 1))
                        .padding(.bottom, 16)
                }
            }
        }
        .frame(width: width, height: height)
    }
}
