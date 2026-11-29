//
//  FavoritesStore.swift
//  cotla.app
//

import Foundation
import WidgetKit

/// Guarda um snapshot de cada ativo favoritado, assim a lista abre na hora, mesmo offline.
/// Compartilhado com o widget: mesmo grupo de app usado pelo `PortfolioStore`.
enum FavoritesStore {
    private static let key        = "favorites"
    private static let updatedKey = "favoritesUpdatedAt"
    private static let groupId    = "group.com.costa.cotla-app"

    private static let defaults: UserDefaults = {
        guard let shared = UserDefaults(suiteName: groupId) else { return .standard }
        migrateToSharedIfNeeded(shared)
        return shared
    }()

    /// Favoritos salvos antes do widget ficavam no UserDefaults padrão: move uma vez para o grupo compartilhado.
    private static func migrateToSharedIfNeeded(_ shared: UserDefaults) {
        guard shared.data(forKey: key) == nil, let legacy = UserDefaults.standard.data(forKey: key) else { return }
        shared.set(legacy, forKey: key)
    }

    static func all() -> [StockEntity] {
        guard let data = defaults.data(forKey: key) else { return [] }
        return (try? JSONDecoder().decode([StockEntity].self, from: data)) ?? []
    }

    /// Hora da última vez que as cotações dos favoritos foram buscadas, pro widget mostrar "atualizado às".
    static var updatedAt: Date? {
        defaults.object(forKey: updatedKey) as? Date
    }

    static func isFavorite(_ symbol: String) -> Bool {
        all().contains { $0.symbol == symbol }
    }

    static func toggle(_ stock: StockEntity) {
        var favorites = all()

        if let index = favorites.firstIndex(where: { $0.symbol == stock.symbol }) {
            favorites.remove(at: index)
        } else {
            favorites.append(stock)
        }

        save(favorites)
    }

    static func save(_ favorites: [StockEntity]) {
        defaults.set(try? JSONEncoder().encode(favorites), forKey: key)
        defaults.set(Date(), forKey: updatedKey)
        WidgetCenter.shared.reloadTimelines(ofKind: "CotlaWidget")
    }
}
