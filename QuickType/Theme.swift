import SwiftUI

/// Colors taken from the app icon.
enum Theme {
    static let blue = Color(hex: 0x2F7BFF)
    static let purple = Color(hex: 0x7A2FE0)
    /// The text cursor on the icon.
    static let orange = Color(hex: 0xFF8A00)
    /// The letter on the icon.
    static let ink = Color(hex: 0x232650)
    /// The side of the keycap.
    static let keycapSide = Color(hex: 0xC9CEE8)
    /// Stands out on the background better than red.
    static let warning = Color(hex: 0xFFD60A)

    static let background = LinearGradient(
        colors: [blue, purple], startPoint: .topLeading, endPoint: .bottomTrailing
    )
}

extension Color {
    init(hex: Int) {
        self.init(
            red: Double(hex >> 16 & 0xFF) / 255,
            green: Double(hex >> 8 & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}

extension View {
    /// A white keycap like the one on the icon. Colored text stays readable on it.
    func keycap() -> some View {
        background {
            ZStack {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(Theme.keycapSide)
                    .offset(y: 8)
                    .shadow(color: .black.opacity(0.25), radius: 12, y: 6)
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(.white)
            }
        }
    }
}
