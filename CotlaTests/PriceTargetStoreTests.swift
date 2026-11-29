//
//  PriceTargetStoreTests.swift
//  CotlaTests
//

import Testing
import Foundation

/// `PriceTargetStore` guarda em `UserDefaults.standard`, real mesmo em teste; `.serialized` evita que
/// dois testes rodando em paralelo pisem no mesmo estado compartilhado.
@Suite("Mira de preço: limite de 5, substituição e detecção de alvo atingido", .serialized)
struct PriceTargetStoreTests {

    init() { Self.clearAll() }

    private static func clearAll() {
        for target in PriceTargetStore.all() { PriceTargetStore.remove(symbol: target.symbol) }
    }

    @Test("Salva e lê uma mira pelo símbolo")
    func setAndReadBack() {
        PriceTargetStore.set(symbol: "PETR4", name: "Petrobras", target: 40, referencePrice: 35)

        let saved = PriceTargetStore.target(for: "PETR4")
        #expect(saved?.target == 40)
        #expect(saved?.referencePrice == 35)
    }

    @Test("Remover tira a mira da lista")
    func remove() {
        PriceTargetStore.set(symbol: "PETR4", name: "Petrobras", target: 40, referencePrice: 35)
        PriceTargetStore.remove(symbol: "PETR4")

        #expect(PriceTargetStore.target(for: "PETR4") == nil)
    }

    @Test("Não aceita a 6ª mira diferente, mas deixa editar uma das 5 já existentes")
    func enforcesLimitOfFive() {
        for index in 1...5 {
            let saved = PriceTargetStore.set(symbol: "ATIVO\(index)", name: "Ativo \(index)", target: 10, referencePrice: 5)
            #expect(saved == true)
        }

        let rejected = PriceTargetStore.set(symbol: "ATIVO6", name: "Ativo 6", target: 10, referencePrice: 5)
        #expect(rejected == false)
        #expect(PriceTargetStore.all().count == 5)

        // Editar uma mira que já existe não deveria contar como uma nova.
        let edited = PriceTargetStore.set(symbol: "ATIVO1", name: "Ativo 1", target: 99, referencePrice: 5)
        #expect(edited == true)
        #expect(PriceTargetStore.target(for: "ATIVO1")?.target == 99)
    }

    @Test("Mira para cima dispara quando o preço sobe até ela, não antes")
    func targetAboveReferenceTriggersOnRise() {
        let target = PriceTargetStore.Target(symbol: "PETR4", name: "Petrobras", target: 40, referencePrice: 35)

        #expect(target.isReached(at: 36) == false)
        #expect(target.isReached(at: 40) == true)
        #expect(target.isReached(at: 45) == true)
    }

    @Test("Mira para baixo dispara quando o preço cai até ela, não antes")
    func targetBelowReferenceTriggersOnFall() {
        let target = PriceTargetStore.Target(symbol: "PETR4", name: "Petrobras", target: 30, referencePrice: 35)

        #expect(target.isReached(at: 32) == false)
        #expect(target.isReached(at: 30) == true)
        #expect(target.isReached(at: 25) == true)
    }
}
