import SwiftUI

enum Theme {
    static let mist = Color(red: 0.902, green: 0.933, blue: 0.933)
    static let ink = Color(red: 0.059, green: 0.165, blue: 0.188)
    static let sun = Color(red: 1.0, green: 0.776, blue: 0.180)
    static let alert = Color(red: 0.62, green: 0.13, blue: 0.10)
}

// The tag: two halves that slide together when latched
struct TagDisc: View {
    var latched: Bool
    var size: CGFloat = 220

    var body: some View {
        VStack(spacing: size * 0.04) {
            UnevenRoundedRectangle(topLeadingRadius: size / 2, topTrailingRadius: size / 2, style: .circular)
                .frame(width: size, height: size / 2)
                .offset(x: latched ? 0 : -size * 0.11)
            UnevenRoundedRectangle(bottomLeadingRadius: size / 2, bottomTrailingRadius: size / 2, style: .circular)
                .frame(width: size, height: size / 2)
                .offset(x: latched ? 0 : size * 0.11)
        }
        .foregroundStyle(latched ? Theme.sun : Theme.ink)
        .accessibilityHidden(true)
    }
}

struct PrimaryButton: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .frame(maxWidth: .infinity, minHeight: 56)
            .foregroundStyle(Theme.mist)
            .background(Theme.ink, in: Capsule())
            .opacity(isEnabled ? (configuration.isPressed ? 0.8 : 1) : 0.35)
    }
}
