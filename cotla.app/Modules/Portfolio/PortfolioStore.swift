//
//  PortfolioStore.swift
//  cotla.app
//

import Foundation
import WidgetKit

/// Carteiras no aparelho, que é de onde as telas leem. Com conta, cada mudança também sobe para a nuvem (`PortfolioSync`).
/// `all()`/`save()` são sempre da carteira ativa, guardada em "portfolio" (a mesma chave que o widget lê);
/// as outras ficam em "wallets" e trocam de lugar com ela em `switchTo`.
enum PortfolioStore {
    private static let key         = "portfolio"
    private static let modifiedKey = "portfolioModifiedAt"
    private static let walletsKey  = "wallets"
    private static let activeKey   = "activeWallet"

    nonisolated struct Wallet: Codable {
        let id: UUID
        var name: String
        var positions: [PositionEntity]
        /// Metas de alocação desta carteira, em fração (0,4 = 40%) por `AssetKind.rawValue`. nil em carteiras sem metas.
        var targets: [String: Double]? = nil
    }
    /// Mesmo grupo nas capabilities do app e do widget (Signing & Capabilities → App Groups).
    private static let groupId     = "group.com.costa.cotla-app"

    /// A carteira foi trocada pela versão da nuvem: telas abertas precisam recarregar.
    static let didReplace = Notification.Name("PortfolioStore.didReplace")

    /// Compartilhado com o widget. Sem a capability configurada ainda, cai no padrão do app (como antes).
    private static let defaults: UserDefaults = {
        guard let shared = UserDefaults(suiteName: groupId) else { return .standard }
        migrateToSharedIfNeeded(shared)
        return shared
    }()

    /// Carteiras salvas antes do widget ficavam no UserDefaults padrão: move uma vez para o grupo compartilhado.
    private static func migrateToSharedIfNeeded(_ shared: UserDefaults) {
        guard shared.data(forKey: key) == nil, let legacy = UserDefaults.standard.data(forKey: key) else { return }
        shared.set(legacy, forKey: key)
        shared.set(UserDefaults.standard.object(forKey: modifiedKey), forKey: modifiedKey)
    }

    /// Hora da última edição feita neste aparelho. nil em carteiras de antes da sincronização.
    static var modifiedAt: Date? {
        defaults.object(forKey: modifiedKey) as? Date
    }

    static func all() -> [PositionEntity] {
        guard let data = defaults.data(forKey: key) else { return [] }
        return (try? JSONDecoder().decode([PositionEntity].self, from: data)) ?? []
    }

    /// `touch: false` para atualizações que não são edição do usuário (cotações, proventos, rendimento),
    /// senão um aparelho desatualizado passaria a parecer o mais recente só por ter aberto o app.
    static func save(_ positions: [PositionEntity], touch: Bool = true) {
        defaults.set(try? JSONEncoder().encode(positions), forKey: key)
        if touch {
            defaults.set(Date(), forKey: modifiedKey)
        }
        PortfolioSync.push()
        WidgetCenter.shared.reloadTimelines(ofKind: "CotlaWidget")
    }

    /// Versão que veio da nuvem: substitui a local sem contar como edição deste aparelho e sem subir de volta.
    /// Vazia = volta a uma carteira só, sem nada.
    static func replace(with wallets: [Wallet], modifiedAt: Date?) {
        let wallets = wallets.isEmpty ? [Wallet(id: UUID(), name: "Principal", positions: [])] : wallets
        let active  = wallets.first { $0.id == activeId } ?? wallets[0]

        defaults.set(try? JSONEncoder().encode(wallets), forKey: walletsKey)
        defaults.set(active.id.uuidString, forKey: activeKey)
        defaults.set(modifiedAt, forKey: modifiedKey)
        showActive(active.positions)
    }

    // MARK: - Carteiras

    private static var activeId: UUID? {
        defaults.string(forKey: activeKey).flatMap(UUID.init)
    }

    /// Todas, com as posições atuais da ativa. Na primeira vez, a carteira que já existia vira a "Principal".
    static func wallets() -> [Wallet] {
        let stored = defaults.data(forKey: walletsKey).flatMap { try? JSONDecoder().decode([Wallet].self, from: $0) } ?? []
        guard let activeId = activeId, stored.contains(where: { $0.id == activeId }) else {
            let first = Wallet(id: UUID(), name: "Principal", positions: all(), targets: AllocationPlan.legacyTargets())
            defaults.set(try? JSONEncoder().encode([first]), forKey: walletsKey)
            defaults.set(first.id.uuidString, forKey: activeKey)
            return [first]
        }
        return stored.map { wallet in
            guard wallet.id == activeId else { return wallet }
            var active = wallet
            active.positions = all()
            return active
        }
    }

    static var activeWallet: Wallet {
        let list = wallets()
        return list.first { $0.id == activeId } ?? list[0]
    }

    /// Trocar de carteira não é edição: não muda a hora nem sobe para a nuvem.
    static func switchTo(_ id: UUID) {
        let list = wallets()
        guard id != activeId, let target = list.first(where: { $0.id == id }) else { return }
        defaults.set(try? JSONEncoder().encode(list), forKey: walletsKey)
        defaults.set(id.uuidString, forKey: activeKey)
        showActive(target.positions)
    }

    /// Cria vazia e já abre nela. Quem chama confere o limite do plano (`Plan.walletLimit`).
    static func createWallet(named name: String) {
        let wallet = Wallet(id: UUID(), name: name, positions: [])
        saveWallets(wallets() + [wallet])
        switchTo(wallet.id)
    }

    static func renameWallet(_ id: UUID, to name: String) {
        saveWallets(wallets().map { wallet in
            guard wallet.id == id else { return wallet }
            var renamed = wallet
            renamed.name = name
            return renamed
        })
        NotificationCenter.default.post(name: didReplace, object: nil)
    }

    /// Metas de alocação da carteira aberta.
    static var allocationTargets: [AssetKind: Double] {
        let stored = activeWallet.targets ?? [:]
        return Dictionary(uniqueKeysWithValues: stored.compactMap { raw, value in AssetKind(rawValue: raw).map { ($0, value) } })
    }

    /// Salva na carteira aberta e sobe para a nuvem junto com ela.
    static func setAllocationTargets(_ targets: [AssetKind: Double]) {
        let id = activeWallet.id
        saveWallets(wallets().map { wallet in
            guard wallet.id == id else { return wallet }
            var updated = wallet
            updated.targets = Dictionary(uniqueKeysWithValues: targets.map { ($0.key.rawValue, $0.value) })
            return updated
        })
    }

    /// A última não sai. Apagando a ativa, abre a primeira que sobrou.
    static func deleteWallet(_ id: UUID) {
        let remaining = wallets().filter { $0.id != id }
        guard !remaining.isEmpty else { return }
        if id == activeId { switchTo(remaining[0].id) }
        saveWallets(remaining)
    }

    private static func saveWallets(_ list: [Wallet]) {
        defaults.set(try? JSONEncoder().encode(list), forKey: walletsKey)
        defaults.set(Date(), forKey: modifiedKey)
        PortfolioSync.push()
    }

    private static func showActive(_ positions: [PositionEntity]) {
        defaults.set(try? JSONEncoder().encode(positions), forKey: key)
        NotificationCenter.default.post(name: didReplace, object: nil)
        WidgetCenter.shared.reloadTimelines(ofKind: "CotlaWidget")
    }

    /// Adicionar um ativo que já está na carteira soma ao que existe, recalculando o preço médio.
    static func add(_ position: PositionEntity) {
        var positions = all()

        if let index = positions.firstIndex(where: { $0.symbol == position.symbol && $0.kind == position.kind }) {
            let existing = positions[index]
            let quantity = existing.quantity + position.quantity

            positions[index].averagePrice = (existing.invested + position.invested) / quantity
            positions[index].quantity     = quantity
            positions[index].currentPrice = position.currentPrice ?? existing.currentPrice
            positions[index].logoUrl      = position.logoUrl ?? existing.logoUrl
            positions[index].lots         = (existing.lots ?? []) + (position.lots ?? [])
        } else {
            positions.append(position)
        }

        save(positions)
    }

    /// Tira as cotas e guarda a venda; o preço médio não muda. Zerada, a posição fica como encerrada
    /// (uma compra nova do mesmo ativo volta a abri-la, com PM só das compras novas).
    static func sell(_ sale: PositionEntity.Sale, of position: PositionEntity) {
        save(all().map { current in
            guard current.symbol == position.symbol && current.kind == position.kind else { return current }

            var updated       = current
            let remaining     = current.quantity - sale.quantity
            updated.quantity  = remaining < 1e-9 ? 0 : remaining
            updated.sales     = (current.sales ?? []) + [sale]
            return updated
        })
    }

    /// Desfaz uma venda registrada por engano: as cotas voltam com o mesmo preço médio.
    /// Só vale sem compra depois dela, porque uma compra posterior já recalculou o PM.
    static func undoSale(at index: Int, of position: PositionEntity) {
        save(all().map { current in
            guard current.symbol == position.symbol && current.kind == position.kind,
                  var sales = current.sales, sales.indices.contains(index) else { return current }

            var updated      = current
            updated.quantity = current.quantity + sales.remove(at: index).quantity
            updated.sales    = sales
            return updated
        })
    }

    static func remove(_ position: PositionEntity) {
        save(all().filter { !($0.symbol == position.symbol && $0.kind == position.kind) })
    }
}
