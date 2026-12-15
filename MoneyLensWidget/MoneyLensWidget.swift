import SwiftUI
import WidgetKit

private struct QuickActionsProvider: TimelineProvider {
    func placeholder(in context: Context) -> QuickActionsEntry { QuickActionsEntry(date: .now) }

    func getSnapshot(in context: Context, completion: @escaping (QuickActionsEntry) -> Void) {
        completion(placeholder(in: context))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<QuickActionsEntry>) -> Void) {
        completion(Timeline(entries: [placeholder(in: context)], policy: .never))
    }
}

private struct QuickActionsEntry: TimelineEntry {
    let date: Date
}

private struct QuickActionsView: View {
    @Environment(\.widgetFamily) private var family

    private let newEntry = URL(string: "moneylens://new-transaction")!
    private let history = URL(string: "moneylens://history")!

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("MoneyLens").font(.headline)
            if family == .systemSmall {
                action("New entry", icon: "plus.circle.fill")
            } else {
                HStack(spacing: 10) {
                    Link(destination: newEntry) { action("New entry", icon: "plus.circle.fill") }
                    Link(destination: history) { action("History", icon: "list.bullet.rectangle") }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .foregroundStyle(.white)
        .widgetURL(newEntry)
        .containerBackground(Color(red: 0.07, green: 0.14, blue: 0.12), for: .widget)
    }

    private func action(_ title: String, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Image(systemName: icon).font(.title3).foregroundStyle(.mint)
            Text(title).font(.subheadline.weight(.semibold))
        }
        .frame(maxWidth: .infinity, minHeight: 60, alignment: .leading)
        .padding(9)
        .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 12))
    }
}

@main
struct MoneyLensWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "MoneyLensQuickActions", provider: QuickActionsProvider()) { _ in
            QuickActionsView()
        }
        .configurationDisplayName("MoneyLens Quick Actions")
        .description("Open a new transaction or jump to your history.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
