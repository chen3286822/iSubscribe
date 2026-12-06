import WidgetKit
import SwiftUI

private let appGroupId = "group.com.isubscribe.shared"
private let snapshotKey = "widget_snapshot_json"

struct WidgetUpcomingItem: Codable, Hashable {
    let name: String
    let brandColor: String
    let formattedAmount: String
    let dueDate: String
    let daysUntilDue: Int
    let isTrial: Bool

    enum CodingKeys: String, CodingKey {
        case name
        case brandColor = "brand_color"
        case formattedAmount = "formatted_amount"
        case dueDate = "due_date"
        case daysUntilDue = "days_until_due"
        case isTrial = "is_trial"
    }
}

struct WidgetSnapshotPayload: Codable {
    let baseCurrency: String
    let currencySymbol: String
    let monthlyRemainingAmount: Double
    let monthlyTotalAmount: Double
    let activeCount: Int
    let updatedAtMs: Int64
    let upcomingItems: [WidgetUpcomingItem]

    enum CodingKeys: String, CodingKey {
        case baseCurrency = "base_currency"
        case currencySymbol = "currency_symbol"
        case monthlyRemainingAmount = "monthly_remaining_amount"
        case monthlyTotalAmount = "monthly_total_amount"
        case activeCount = "active_count"
        case updatedAtMs = "updated_at_ms"
        case upcomingItems = "upcoming_items"
    }

    static let placeholder = WidgetSnapshotPayload(
        baseCurrency: "CNY",
        currencySymbol: "¥",
        monthlyRemainingAmount: 128.0,
        monthlyTotalAmount: 268.0,
        activeCount: 6,
        updatedAtMs: 0,
        upcomingItems: [
            WidgetUpcomingItem(
                name: "iCloud+",
                brandColor: "#007AFF",
                formattedAmount: "¥68.00",
                dueDate: "2026-12-15",
                daysUntilDue: 2,
                isTrial: false
            ),
            WidgetUpcomingItem(
                name: "ChatGPT Plus",
                brandColor: "#10A37F",
                formattedAmount: "$20.00",
                dueDate: "2026-12-20",
                daysUntilDue: 7,
                isTrial: false
            )
        ]
    )
}

struct SubscriptionEntry: TimelineEntry {
    let date: Date
    let payload: WidgetSnapshotPayload
}

struct SubscriptionProvider: TimelineProvider {
    func placeholder(in context: Context) -> SubscriptionEntry {
        SubscriptionEntry(date: Date(), payload: .placeholder)
    }

    func getSnapshot(in context: Context, completion: @escaping (SubscriptionEntry) -> Void) {
        completion(SubscriptionEntry(date: Date(), payload: loadPayload()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SubscriptionEntry>) -> Void) {
        let entry = SubscriptionEntry(date: Date(), payload: loadPayload())
        let nextRefresh = Calendar.current.date(byAdding: .hour, value: 4, to: Date()) ?? Date().addingTimeInterval(14400)
        completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
    }

    private func loadPayload() -> WidgetSnapshotPayload {
        guard
            let defaults = UserDefaults(suiteName: appGroupId),
            let raw = defaults.string(forKey: snapshotKey),
            let data = raw.data(using: .utf8),
            let decoded = try? JSONDecoder().decode(WidgetSnapshotPayload.self, from: data)
        else {
            return .placeholder
        }
        return decoded
    }
}

struct iSubscribeWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    var entry: SubscriptionEntry

    var body: some View {
        switch family {
        case .systemSmall:
            smallView
        case .systemMedium:
            mediumView
        case .accessoryRectangular:
            accessoryRectangularView
        case .accessoryInline:
            accessoryInlineView
        case .accessoryCircular:
            accessoryCircularView
        default:
            smallView
        }
    }

    private var remainingFormatted: String {
        String(format: "%@%.0f", entry.payload.currencySymbol, entry.payload.monthlyRemainingAmount)
    }

    private var smallView: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("本月待扣")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(.secondary)
                Spacer()
                Text("\(entry.payload.activeCount) 项")
                    .font(.caption2.weight(.semibold))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.accentColor.opacity(0.14))
                    .clipShape(Capsule())
            }
            Text(remainingFormatted)
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .minimumScaleFactor(0.6)
                .lineLimit(1)

            Spacer()

            if let first = entry.payload.upcomingItems.first {
                HStack(spacing: 6) {
                    Circle()
                        .fill(colorFromHex(first.brandColor))
                        .frame(width: 8, height: 8)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(first.name)
                            .font(.caption.weight(.semibold))
                            .lineLimit(1)
                        Text("\(daysLabel(first.daysUntilDue)) · \(first.formattedAmount)")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                    }
                }
            } else {
                Text("近期无待扣费")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(14)
    }

    private var mediumView: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                Text("本月剩余待扣")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(.secondary)
                Text(remainingFormatted)
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                Spacer()
                Text("活跃订阅 \(entry.payload.activeCount) 项")
                    .font(.caption2.weight(.medium))
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: 120, alignment: .leading)

            Divider()

            VStack(alignment: .leading, spacing: 8) {
                if entry.payload.upcomingItems.isEmpty {
                    Spacer()
                    Text("近期暂无即将到期订阅")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Spacer()
                } else {
                    ForEach(Array(entry.payload.upcomingItems.prefix(3)), id: \.self) { item in
                        HStack(spacing: 8) {
                            Circle()
                                .fill(colorFromHex(item.brandColor))
                                .frame(width: 8, height: 8)
                            Text(item.name)
                                .font(.caption.weight(.semibold))
                                .lineLimit(1)
                            Spacer()
                            Text(item.formattedAmount)
                                .font(.caption.weight(.medium))
                            Text(daysLabel(item.daysUntilDue))
                                .font(.caption2.weight(.semibold))
                                .foregroundColor(item.daysUntilDue <= 1 ? .orange : .secondary)
                        }
                    }
                    Spacer(minLength: 0)
                }
            }
        }
        .padding(14)
    }

    private var accessoryRectangularView: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("本月待扣 \(remainingFormatted)")
                .font(.headline)
            if let first = entry.payload.upcomingItems.first {
                Text("\(first.name) · \(daysLabel(first.daysUntilDue))")
                    .font(.caption)
                    .lineLimit(1)
                Text(first.formattedAmount)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            } else {
                Text("近期无待扣费")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
    }

    private var accessoryInlineView: some View {
        if let first = entry.payload.upcomingItems.first {
            return Text("待扣 \(remainingFormatted) · \(first.name) \(daysLabel(first.daysUntilDue))")
        }
        return Text("本月待扣 \(remainingFormatted)")
    }

    private var accessoryCircularView: some View {
        ZStack {
            AccessoryWidgetBackground()
            if let first = entry.payload.upcomingItems.first {
                VStack(spacing: 0) {
                    Text("\(max(0, first.daysUntilDue))d")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                    Text("到期")
                        .font(.system(size: 9))
                }
            } else {
                Image(systemName: "checkmark.circle")
                    .font(.title3)
            }
        }
    }

    private func daysLabel(_ days: Int) -> String {
        if days <= 0 { return "今天" }
        return "\(days)天后"
    }

    private func colorFromHex(_ hex: String) -> Color {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r = Double((int >> 16) & 0xFF) / 255.0
        let g = Double((int >> 8) & 0xFF) / 255.0
        let b = Double(int & 0xFF) / 255.0
        return Color(red: r, green: g, blue: b)
    }
}

struct iSubscribeWidget: Widget {
    let kind: String = "iSubscribeWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: SubscriptionProvider()) { entry in
            if #available(iOS 17.0, *) {
                iSubscribeWidgetEntryView(entry: entry)
                    .containerBackground(.fill.tertiary, for: .widget)
            } else {
                iSubscribeWidgetEntryView(entry: entry)
                    .padding()
                    .background()
            }
        }
        .configurationDisplayName("iSubscribe 订阅看板")
        .description("展示本月剩余待扣费金额与近期即将到期的订阅。")
        .supportedFamilies([
            .systemSmall,
            .systemMedium,
            .accessoryRectangular,
            .accessoryInline,
            .accessoryCircular,
        ])
    }
}
