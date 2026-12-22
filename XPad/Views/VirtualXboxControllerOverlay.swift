import SwiftUI

enum XPadVirtualLayout: String, CaseIterable, Identifiable, Codable {
    case seriesX = "Series X"
    case xbox360 = "Xbox 360"
    case originalDuke = "Original Xbox (Black/White)"

    var id: String { rawValue }
}

/// Customizable multi-touch on-screen Xbox controller supporting Series X, 360, and Original Xbox Duke/S layouts.
struct VirtualXboxControllerOverlay: View {
    @ObservedObject var controllerHub: XPadControllerHub
    let layout: XPadVirtualLayout
    let opacity: Double
    let scale: Double
    let onGuideTap: () -> Void

    @State private var leftStickOffset: CGSize = .zero
    @State private var rightStickOffset: CGSize = .zero

    private let stickRadius: CGFloat = 46

    var body: some View {
        GeometryReader { geo in
            ZStack {
                VStack(spacing: 0) {
                    // Top shoulder / trigger strip
                    HStack {
                        VStack(spacing: 8) {
                            shoulderButton("LT", color: accentColor) { pressed in
                                controllerHub.setVirtualTrigger(left: true, value: pressed ? 1.0 : 0.0)
                            }
                            shoulderButton("LB", color: .white.opacity(0.85)) { pressed in
                                controllerHub.setVirtualButton(XPadControllerHub.ButtonMask.leftShoulder, pressed: pressed)
                            }
                        }

                        Spacer()

                        // Center Xbox Guide pill
                        HStack(spacing: 16) {
                            pillButton("VIEW", icon: "rectangle.on.rectangle") { pressed in
                                controllerHub.setVirtualButton(XPadControllerHub.ButtonMask.back, pressed: pressed)
                            }
                            Button(action: {
                                controllerHub.triggerLightTap()
                                onGuideTap()
                            }) {
                                ZStack {
                                    Circle()
                                        .fill(
                                            RadialGradient(
                                                colors: [Color(red: 0.35, green: 0.90, blue: 0.42), Color(red: 0.06, green: 0.49, blue: 0.06)],
                                                center: .topLeading,
                                                startRadius: 4,
                                                endRadius: 34
                                            )
                                        )
                                        .frame(width: 48, height: 48)
                                        .overlay(
                                            Circle().stroke(Color.white.opacity(0.55), lineWidth: 1.5)
                                        )
                                        .shadow(color: Color.green.opacity(0.55), radius: 10)
                                    Image(systemName: "xbox.logo")
                                        .font(.system(size: 26, weight: .bold))
                                        .foregroundColor(.white)
                                }
                            }
                            pillButton("MENU", icon: "line.3.horizontal") { pressed in
                                controllerHub.setVirtualButton(XPadControllerHub.ButtonMask.start, pressed: pressed)
                            }
                        }

                        Spacer()

                        VStack(spacing: 8) {
                            shoulderButton("RT", color: accentColor) { pressed in
                                controllerHub.setVirtualTrigger(left: false, value: pressed ? 1.0 : 0.0)
                            }
                            shoulderButton("RB", color: .white.opacity(0.85)) { pressed in
                                controllerHub.setVirtualButton(XPadControllerHub.ButtonMask.rightShoulder, pressed: pressed)
                            }
                        }
                    }
                    .padding(.horizontal, 26)
                    .padding(.top, 20)

                    Spacer()

                    // Bottom left (D-Pad + Left Stick) & bottom right (ABXY + Right Stick)
                    HStack(alignment: .bottom) {
                        HStack(alignment: .bottom, spacing: 20) {
                            dpadCluster
                            thumbstick(label: "LS", offset: $leftStickOffset) { nx, ny in
                                controllerHub.setVirtualStick(left: true, x: nx, y: ny)
                            }
                        }

                        Spacer()

                        HStack(alignment: .bottom, spacing: 20) {
                            thumbstick(label: "RS", offset: $rightStickOffset) { nx, ny in
                                controllerHub.setVirtualStick(left: false, x: nx, y: ny)
                            }
                            VStack(spacing: 10) {
                                if layout == .originalDuke {
                                    HStack(spacing: 12) {
                                        dukeSubButton("W", fill: .white, text: .black) { pressed in
                                            controllerHub.setVirtualButton(XPadControllerHub.ButtonMask.leftShoulder, pressed: pressed)
                                        }
                                        dukeSubButton("B", fill: Color(white: 0.14), text: .white) { pressed in
                                            controllerHub.setVirtualButton(XPadControllerHub.ButtonMask.rightShoulder, pressed: pressed)
                                        }
                                    }
                                }
                                abxyCluster
                            }
                        }
                    }
                    .padding(.horizontal, max(24, geo.safeAreaInsets.leading + 20))
                    .padding(.bottom, max(20, geo.safeAreaInsets.bottom + 12))
                }
                .scaleEffect(scale)
                .opacity(opacity)
            }
        }
        .allowsHitTesting(true)
    }

    private var accentColor: Color {
        switch layout {
        case .seriesX: return Color(red: 0.32, green: 0.78, blue: 0.35)
        case .xbox360: return Color(red: 0.45, green: 0.85, blue: 0.25)
        case .originalDuke: return Color(red: 0.20, green: 0.82, blue: 0.32)
        }
    }

    private var dpadCluster: some View {
        ZStack {
            Circle()
                .fill(Color.black.opacity(0.42))
                .frame(width: 118, height: 118)
                .overlay(Circle().stroke(Color.white.opacity(0.22), lineWidth: 1))
            VStack(spacing: 26) {
                dpadButton("chevron.up", mask: XPadControllerHub.ButtonMask.dpadUp)
                dpadButton("chevron.down", mask: XPadControllerHub.ButtonMask.dpadDown)
            }
            HStack(spacing: 26) {
                dpadButton("chevron.left", mask: XPadControllerHub.ButtonMask.dpadLeft)
                dpadButton("chevron.right", mask: XPadControllerHub.ButtonMask.dpadRight)
            }
        }
    }

    private func dpadButton(_ icon: String, mask: UInt16) -> some View {
        Image(systemName: icon)
            .font(.system(size: 16, weight: .bold))
            .foregroundColor(.white.opacity(0.9))
            .frame(width: 34, height: 34)
            .background(Circle().fill(Color.white.opacity(0.14)))
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in controllerHub.setVirtualButton(mask, pressed: true) }
                    .onEnded { _ in controllerHub.setVirtualButton(mask, pressed: false) }
            )
    }

    private var abxyCluster: some View {
        ZStack {
            VStack(spacing: 38) {
                faceButton("Y", color: Color(red: 0.96, green: 0.78, blue: 0.14), mask: XPadControllerHub.ButtonMask.y)
                faceButton("A", color: Color(red: 0.22, green: 0.78, blue: 0.30), mask: XPadControllerHub.ButtonMask.a)
            }
            HStack(spacing: 38) {
                faceButton("X", color: Color(red: 0.16, green: 0.56, blue: 0.96), mask: XPadControllerHub.ButtonMask.x)
                faceButton("B", color: Color(red: 0.92, green: 0.24, blue: 0.24), mask: XPadControllerHub.ButtonMask.b)
            }
        }
        .frame(width: 132, height: 132)
    }

    private func faceButton(_ title: String, color: Color, mask: UInt16) -> some View {
        Text(title)
            .font(.system(size: 18, weight: .black, design: .rounded))
            .foregroundColor(color)
            .frame(width: 44, height: 44)
            .background(Circle().fill(Color.black.opacity(0.55)))
            .overlay(Circle().stroke(color.opacity(0.85), lineWidth: 2))
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in controllerHub.setVirtualButton(mask, pressed: true) }
                    .onEnded { _ in controllerHub.setVirtualButton(mask, pressed: false) }
            )
    }

    private func dukeSubButton(_ label: String, fill: Color, text: Color, action: @escaping (Bool) -> Void) -> some View {
        Text(label)
            .font(.system(size: 11, weight: .black))
            .foregroundColor(text)
            .frame(width: 28, height: 22)
            .background(Capsule().fill(fill.opacity(0.85)))
            .overlay(Capsule().stroke(Color.white.opacity(0.45), lineWidth: 1))
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in action(true) }
                    .onEnded { _ in action(false) }
            )
    }

    private func shoulderButton(_ label: String, color: Color, action: @escaping (Bool) -> Void) -> some View {
        Text(label)
            .font(.system(size: 13, weight: .bold, design: .rounded))
            .foregroundColor(color)
            .frame(width: 78, height: 32)
            .background(RoundedRectangle(cornerRadius: 10).fill(Color.black.opacity(0.52)))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(color.opacity(0.55), lineWidth: 1.5))
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in action(true) }
                    .onEnded { _ in action(false) }
            )
    }

    private func pillButton(_ label: String, icon: String, action: @escaping (Bool) -> Void) -> some View {
        Image(systemName: icon)
            .font(.system(size: 13, weight: .semibold))
            .foregroundColor(.white.opacity(0.88))
            .accessibilityLabel(label)
            .frame(width: 40, height: 28)
            .background(Capsule().fill(Color.black.opacity(0.52)))
            .overlay(Capsule().stroke(Color.white.opacity(0.28), lineWidth: 1))
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in action(true) }
                    .onEnded { _ in action(false) }
            )
    }

    private func thumbstick(
        label: String,
        offset: Binding<CGSize>,
        onChange: @escaping (Float, Float) -> Void
    ) -> some View {
        ZStack {
            Circle()
                .fill(Color.black.opacity(0.38))
                .frame(width: stickRadius * 2, height: stickRadius * 2)
                .overlay(Circle().stroke(Color.white.opacity(0.22), lineWidth: 1.5))
            Circle()
                .fill(Color.white.opacity(0.28))
                .frame(width: 42, height: 42)
                .overlay(
                    Text(label)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.white.opacity(0.9))
                )
                .offset(offset.wrappedValue)
        }
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    let dx = value.translation.width
                    let dy = value.translation.height
                    let dist = sqrt(dx * dx + dy * dy)
                    let clamped = min(dist, stickRadius)
                    let angle = atan2(dy, dx)
                    let ox = cos(angle) * clamped
                    let oy = sin(angle) * clamped
                    offset.wrappedValue = CGSize(width: ox, height: oy)
                    onChange(Float(ox / stickRadius), Float(-oy / stickRadius))
                }
                .onEnded { _ in
                    withAnimation(.spring(response: 0.18, dampingFraction: 0.7)) {
                        offset.wrappedValue = .zero
                    }
                    onChange(0, 0)
                }
        )
    }
}
