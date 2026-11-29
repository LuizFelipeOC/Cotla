//
//  PositionEntityTests.swift
//  CotlaTests
//

import Testing
import Foundation

@Suite("Posição: preço médio, cotas por data, venda e proventos")
struct PositionEntityTests {

    @Test("Valor investido é quantidade vezes preço médio; quantidade zero encerra a posição")
    func investedAndClosed() {
        let open = PositionEntity(symbol: "PETR4", kind: .stock, quantity: 100, averagePrice: 30)
        #expect(open.invested == 3000)
        #expect(open.isClosed == false)

        let closed = PositionEntity(symbol: "PETR4", kind: .stock, quantity: 0, averagePrice: 30)
        #expect(closed.isClosed == true)
    }

    @Test("Quantidade em carteira numa data soma as compras até ela, ignorando compras futuras")
    func quantityOnDate() {
        var position = PositionEntity(symbol: "PETR4", kind: .stock, quantity: 150, averagePrice: 30)
        position.lots = [
            .init(date: "2026-01-10", quantity: 100),
            .init(date: "2026-02-10", quantity: 50)
        ]

        #expect(position.quantity(on: "2026-01-15") == 100)
        #expect(position.quantity(on: "2026-01-09") == 0)
        #expect(position.quantity(on: "2026-02-10") == 150)
    }

    @Test("Venda parcial reduz todas as compras anteriores na mesma proporção")
    func heldLotsAfterPartialSale() {
        var position = PositionEntity(symbol: "PETR4", kind: .stock, quantity: 50, averagePrice: 30)
        position.lots  = [.init(date: "2026-01-10", quantity: 100)]
        position.sales = [.init(date: "2026-02-01", quantity: 50, price: 35, fees: 0, averagePrice: 30)]

        let held = position.heldLots
        #expect(held.count == 1)
        #expect(abs(held[0].quantity - 50) < 1e-9)
    }

    @Test("Não deixa vender mais do que a quantidade disponível em nenhuma data")
    func canSellRespectsAvailableQuantity() {
        var position = PositionEntity(symbol: "PETR4", kind: .stock, quantity: 100, averagePrice: 30)
        position.lots = [.init(date: "2026-01-10", quantity: 100)]

        #expect(position.canSell(100, on: "2026-01-15") == true)
        #expect(position.canSell(101, on: "2026-01-15") == false)
        #expect(position.canSell(50, on: "2026-01-05") == false) // antes de a compra existir
    }

    @Test("Ganho de capital é a venda líquida menos o preço médio vezes a quantidade")
    func saleProfitUsesAveragePriceAtSaleTime() {
        let sale = PositionEntity.Sale(date: "2026-02-01", quantity: 50, price: 35, fees: 5, averagePrice: 30)

        #expect(sale.proceeds == 1745) // 50 * 35 - 5
        #expect(sale.profit == 245)    // 1745 - 50 * 30
    }

    @Test("Tem direito ao provento quem tinha a cota até o fim da data com")
    func entitledQuantityUsesDataCom() {
        var position = PositionEntity(symbol: "PETR4", kind: .stock, quantity: 100, averagePrice: 30)
        position.lots = [.init(date: "2026-01-10", quantity: 100)]

        let dividend = CashDividendEntity(rate: 0.5, paymentDate: "2026-02-01", exDate: "2026-01-20", lastDatePrior: "2026-01-19")

        #expect(position.entitledQuantity(for: dividend) == 100)
    }

    @Test("Compra depois da data com não dá direito ao provento")
    func entitledQuantityExcludesLatePurchase() {
        var position = PositionEntity(symbol: "PETR4", kind: .stock, quantity: 100, averagePrice: 30)
        position.lots = [.init(date: "2026-01-25", quantity: 100)]

        let dividend = CashDividendEntity(rate: 0.5, paymentDate: "2026-02-01", exDate: "2026-01-20", lastDatePrior: "2026-01-19")

        #expect(position.entitledQuantity(for: dividend) == 0)
    }

    @Test("Provento anunciado só entra em dividendsReceived depois de pago")
    func dividendsReceivedOnlyCountsPaidOnes() {
        var position = PositionEntity(symbol: "PETR4", kind: .stock, quantity: 100, averagePrice: 30)
        position.lots = [.init(date: "2026-01-10", quantity: 100)]

        let paid     = CashDividendEntity(rate: 0.5, paymentDate: "2026-01-20", lastDatePrior: "2026-01-15")
        let notYet   = CashDividendEntity(rate: 0.3, paymentDate: "2026-03-01", lastDatePrior: "2026-01-15")

        #expect(position.dividendsReceived(from: [paid, notYet], today: "2026-02-01") == 50) // 100 cotas * 0,5
    }
}
