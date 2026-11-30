import SwiftUI

enum MoneyLensTheme {
    static let background = Color(hex: 0x101512)
    static let elevated = Color(hex: 0x1C231F)
    static let elevatedStrong = Color.white.opacity(0.08)
    static let border = Color.white.opacity(0.10)
    static let text = Color(hex: 0xF0F2F5)
    static let mutedText = Color(hex: 0xB2BCB5)
    static let teal = Color(hex: 0xA6D8B5)
    static let violet = Color(hex: 0x7C5CF0)
    static let red = Color(hex: 0xEF4444)
    static let orange = Color(hex: 0xF97316)
}

extension Color {
    init(hex: UInt, opacity: Double = 1) {
        let red = Double((hex >> 16) & 0xff) / 255
        let green = Double((hex >> 8) & 0xff) / 255
        let blue = Double(hex & 0xff) / 255
        self.init(.sRGB, red: red, green: green, blue: blue, opacity: opacity)
    }
}

extension SpendCategory {
    var tint: Color {
        switch self {
        case .groceries: MoneyLensTheme.teal
        case .foodDelivery: MoneyLensTheme.orange
        case .shopping: MoneyLensTheme.violet
        case .beauty: .pink
        case .supplements: .mint
        case .clothing: .indigo
        case .bills: MoneyLensTheme.red
        case .transport: .cyan
        case .subscriptions: .purple
        case .other: .gray
        default: .teal
        }
    }
}

struct MoneyLensCard<Content: View>: View {
    var bottomSpacing: CGFloat = 0
    private let content: Content

    init(bottomSpacing: CGFloat = 0, @ViewBuilder content: () -> Content) {
        self.bottomSpacing = bottomSpacing
        self.content = content()
    }

    var body: some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(MoneyLensTheme.elevated)
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(MoneyLensTheme.border, lineWidth: 0.5)
            )
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .padding(.bottom, bottomSpacing)
    }
}

struct MoneyLensSectionLabel: View {
    var title: String

    var body: some View {
        Text(title)
            .font(.subheadline.weight(.semibold))
            .tracking(0.25)
            .foregroundStyle(MoneyLensTheme.mutedText)
    }
}

struct MoneyLensScreen<Content: View>: View {
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        ScrollView {
            content
                #if targetEnvironment(macCatalyst)
                .frame(maxWidth: 1500, alignment: .topLeading)
                .padding(.horizontal, 28)
                .padding(.top, 20)
                .padding(.bottom, 32)
                .frame(maxWidth: .infinity, alignment: .topLeading)
                #else
                .frame(maxWidth: 640, alignment: .leading)
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 28)
                .frame(maxWidth: .infinity, alignment: .top)
                #endif
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .background(MoneyLensTheme.background.ignoresSafeArea())
        .toolbarBackground(MoneyLensTheme.background, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
    }
}


extension View {
    /// Full-width input with a readable label supplied by the containing form.
    func moneyLensField() -> some View {
        self.font(.body)
            .textFieldStyle(.plain)
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: 46, alignment: .leading)
            .background(MoneyLensTheme.background, in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(MoneyLensTheme.border, lineWidth: 1))
    }
}
