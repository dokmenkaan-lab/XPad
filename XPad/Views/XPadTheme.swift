import SwiftUI

enum XPadPalette {
    static let xboxGreen = Color(red: 0.063, green: 0.486, blue: 0.063)       // #107C10
    static let xboxNeon = Color(red: 0.322, green: 0.690, blue: 0.263)        // #52B043
    static let xboxGlow = Color(red: 0.380, green: 0.920, blue: 0.450)
    static let obsidian = Color(red: 0.043, green: 0.055, blue: 0.067)        // #0B0E11
    static let surface = Color(red: 0.090, green: 0.110, blue: 0.133)         // #171C22
    static let surfaceElevated = Color(red: 0.125, green: 0.155, blue: 0.185)
    static let bladeCobalt = Color(red: 0.090, green: 0.420, blue: 0.800)
    static let bladeAmber = Color(red: 0.840, green: 0.510, blue: 0.090)
    static let bladePurple = Color(red: 0.450, green: 0.240, blue: 0.780)
    static let bladeSlate = Color(red: 0.280, green: 0.360, blue: 0.460)
}

struct XPadGlassCardModifier: ViewModifier {
    var borderColor: Color = .white.opacity(0.12)
    var cornerRadius: CGFloat = 16

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(XPadPalette.surface.opacity(0.86))
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(borderColor, lineWidth: 1)
            )
    }
}

extension View {
    func xpadGlassCard(border: Color = .white.opacity(0.12), radius: CGFloat = 16) -> some View {
        modifier(XPadGlassCardModifier(borderColor: border, cornerRadius: radius))
    }
}
