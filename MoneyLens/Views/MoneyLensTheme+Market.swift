import SwiftUI

extension MarketSignal {
    var color: Color {
        switch self {
        case .bullish: return MoneyLensTheme.teal
        case .neutral: return MoneyLensTheme.orange
        case .bearish: return MoneyLensTheme.red
        case .loading: return Color.white.opacity(0.30)
        case .error: return Color.gray
        }
    }
}

