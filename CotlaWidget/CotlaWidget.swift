//
//  CotlaWidget.swift
//  CotlaWidget
//

import WidgetKit
import SwiftUI
import UIKit

struct PortfolioEntry: TimelineEntry {
    let date: Date
    let total: Double
    let changePercent: Double?
    let favorites: [StockEntity]
    let favoritesUpdatedAt: Date?
}

struct PortfolioProvider: TimelineProvider {
    func placeholder(in context: Context) -> PortfolioEntry {
        PortfolioEntry(date: .now, total: 0, changePercent: nil, favorites: [], favoritesUpdatedAt: nil)
    }

    func getSnapshot(in context: Context, completion: @escaping (PortfolioEntry) -> Void) {
        completion(currentEntry())
    }

    /// Reaparece com o que já está salvo a cada 5 min, no máximo (o iOS decide a frequência real pelo
    /// orçamento de atualização do widget) — e também quando o app salva algo (`WidgetCenter.reloadTimelines`).
    func getTimeline(in context: Context, completion: @escaping (Timeline<PortfolioEntry>) -> Void) {
        let reloadAfter = Date().addingTimeInterval(5 * 60)
        completion(Timeline(entries: [currentEntry()], policy: .after(reloadAfter)))
    }

    /// Lê do grupo compartilhado com o app, sem rede: mostra o que o app já calculou.
    private func currentEntry() -> PortfolioEntry {
        let positions = Self.decode([PositionEntity].self, key: "portfolio") ?? []
        let open      = positions.filter { !$0.isClosed }
        let total     = open.reduce(0) { $0 + $1.currentValue }
        let invested  = open.reduce(0) { $0 + $1.invested }

        return PortfolioEntry(date: .now, total: total,
                              changePercent: invested > 0 ? (total / invested - 1) * 100 : nil,
                              favorites: FavoritesStore.all(),
                              favoritesUpdatedAt: FavoritesStore.updatedAt)
    }

    private static func decode<T: Decodable>(_ type: T.Type, key: String) -> T? {
        guard let data = UserDefaults(suiteName: "group.com.costa.cotla-app")?.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }
}

struct CotlaWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: PortfolioEntry

    /// Quantas linhas de favoritos cabem razoavelmente em cada tamanho.
    private var favoritesLimit: Int { family == .systemLarge ? 6 : 3 }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            patrimonyHeader

            if family != .systemSmall {
                Divider()
                favoritesSection
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var patrimonyHeader: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) {
                Image(systemName: "chart.pie.fill")
                    .font(.caption2)
                    .foregroundStyle(Color.brandGreen)
                Text("Patrimônio")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Text(entry.total.asCurrency)
                .font(.title2.bold())
                .minimumScaleFactor(0.6)
                .lineLimit(1)

            if let changePercent = entry.changePercent {
                changeBadge(changePercent, font: .caption)
            }
        }
    }

    private var favoritesSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Favoritos")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.secondary)
                .textCase(.uppercase)

            if entry.favorites.isEmpty {
                Text("Favorite um ativo para acompanhar aqui.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(entry.favorites.prefix(favoritesLimit), id: \.symbol) { favorite in
                    favoriteRow(favorite)
                }
            }

            Spacer(minLength: 0)

            if let updatedAt = entry.favoritesUpdatedAt {
                HStack(spacing: 3) {
                    Image(systemName: "clock")
                        .font(.caption2)
                    Text("Atualizado \(updatedAt, style: .time)")
                        .font(.caption2)
                }
                .foregroundStyle(.secondary)
            }
        }
    }

    private func favoriteRow(_ favorite: StockEntity) -> some View {
        HStack(spacing: 6) {
            Text(favorite.displaySymbol)
                .font(.caption.weight(.semibold))
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)

            Text(favorite.quote.lastPrice.asCurrency)
                .font(.caption)
                .lineLimit(1)

            if !favorite.isTreasury {
                changeBadge(favorite.quote.changePercent, font: .caption2)
            }
        }
    }

    /// Selo com seta e percentual, no mesmo espírito do selo verde/vermelho da lista de ativos no app.
    private func changeBadge(_ percent: Double, font: Font) -> some View {
        let isUp  = percent >= 0
        let color = isUp ? Color.brandGreen : Color.red

        return HStack(spacing: 2) {
            Image(systemName: isUp ? "arrow.up.right" : "arrow.down.right")
            Text("\(abs(percent).asPrice)%")
        }
        .font(font)
        .foregroundStyle(color)
        .padding(.horizontal, 6)
        .padding(.vertical, 2)
        .background(color.opacity(0.15))
        .clipShape(Capsule())
    }
}

struct CotlaWidget: Widget {
    let kind = "CotlaWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PortfolioProvider()) { entry in
            CotlaWidgetView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Patrimônio e favoritos")
        .description("Seu patrimônio e as cotações dos ativos favoritos, sempre que o app atualizar.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

private extension Color {
    /// Mesma cor da marca (BrandGreen), que é um asset do app principal e não existe neste target.
    static let brandGreen = Color(UIColor { $0.userInterfaceStyle == .dark
        ? UIColor(red: 0.059, green: 0.420, blue: 0.310, alpha: 1)
        : UIColor(red: 0.122, green: 0.682, blue: 0.478, alpha: 1)
    })
}
