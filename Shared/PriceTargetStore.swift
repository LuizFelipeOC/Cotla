//
//  PriceTargetStore.swift
//  cotla.app
//

import Foundation

/// Mira de preço: até `limit` favoritos no plano grátis (o app passa o do Pro em `set`), avisados quando o preço cruzar o valor marcado.
/// Só o app principal confere (em segundo plano), então não precisa do grupo compartilhado com o widget.
enum PriceTargetStore {
    private static let key = "priceTargets"
    static let limit       = 5

    struct Target: Codable {
        let symbol: String
        let name: String
        let target: Double
        /// Preço no momento em que a mira foi definida: decide se espera a alta ou a queda até lá.
        let referencePrice: Double

        /// true quando `price` cruzou o alvo partindo do lado em que estava `referencePrice`.
        func isReached(at price: Double) -> Bool {
            target >= referencePrice ? price >= target : price <= target
        }
    }

    static func all() -> [Target] {
        guard let data = UserDefaults.standard.data(forKey: key) else { return [] }
        return (try? JSONDecoder().decode([Target].self, from: data)) ?? []
    }

    static func target(for symbol: String) -> Target? {
        all().first { $0.symbol == symbol }
    }

    /// false se já tem `limit` miras e esse símbolo não é uma delas.
    @discardableResult
    static func set(symbol: String, name: String, target: Double, referencePrice: Double, limit: Int = PriceTargetStore.limit) -> Bool {
        var targets = all()
        guard targets.contains(where: { $0.symbol == symbol }) || targets.count < limit else { return false }

        targets.removeAll { $0.symbol == symbol }
        targets.append(Target(symbol: symbol, name: name, target: target, referencePrice: referencePrice))
        save(targets)
        return true
    }

    static func remove(symbol: String) {
        save(all().filter { $0.symbol != symbol })
    }

    private static func save(_ targets: [Target]) {
        UserDefaults.standard.set(try? JSONEncoder().encode(targets), forKey: key)
    }
}
