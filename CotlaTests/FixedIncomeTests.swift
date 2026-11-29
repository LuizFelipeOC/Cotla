//
//  FixedIncomeTests.swift
//  CotlaTests
//

import Testing
import Foundation

@Suite("Renda fixa: IOF, IR e rendimento")
struct FixedIncomeTests {

    // MARK: IOF (Decreto 6.306/2007)

    @Test("IOF cai todo dia até zerar no 30º dia corrido")
    func iofTable() {
        #expect(FixedIncome.iofRate(daysHeld: 1) == 0.96)
        #expect(FixedIncome.iofRate(daysHeld: 10) == 0.66)
        #expect(FixedIncome.iofRate(daysHeld: 29) == 0.03)
        #expect(FixedIncome.iofRate(daysHeld: 30) == 0)
        #expect(FixedIncome.iofRate(daysHeld: 365) == 0)
    }

    // MARK: IR (Lei 11.033/2004, tabela regressiva)

    @Test("Alíquota de IR cai por faixa de dias corridos, nos limites exatos de cada uma")
    func incomeTaxBrackets() {
        #expect(FixedIncome.incomeTaxRate(daysHeld: 180) == 0.225)
        #expect(FixedIncome.incomeTaxRate(daysHeld: 181) == 0.20)
        #expect(FixedIncome.incomeTaxRate(daysHeld: 360) == 0.20)
        #expect(FixedIncome.incomeTaxRate(daysHeld: 361) == 0.175)
        #expect(FixedIncome.incomeTaxRate(daysHeld: 720) == 0.175)
        #expect(FixedIncome.incomeTaxRate(daysHeld: 721) == 0.15)
    }

    // MARK: breakdown — bruto, IOF, IR e líquido de um resgate

    @Test("CDB com 10 dias: paga IOF e IR sobre o rendimento")
    func cdbBreakdownWithIof() {
        let cdb = FixedIncome(product: .cdb, indexer: .cdiPercent, rate: 110, maturity: nil, dailyLiquidity: true)
        let result = cdb.breakdown(invested: 1000, gross: 1100, daysHeld: 10)

        // income = 100; IOF = 100 * 66% = 66; IR = (100 - 66) * 22,5% = 7,65
        #expect(result.iof == 66)
        #expect(abs(result.incomeTax - 7.65) < 0.001)
        #expect(abs(result.net - 1026.35) < 0.001)
    }

    @Test("LCI é isenta de IR, mas ainda paga IOF nos primeiros dias")
    func lciIsExemptFromIncomeTax() {
        let lci = FixedIncome(product: .lci, indexer: .cdiPercent, rate: 95, maturity: nil, dailyLiquidity: true)
        let result = lci.breakdown(invested: 1000, gross: 1100, daysHeld: 10)

        #expect(result.iof == 66)
        #expect(result.incomeTax == 0)
    }

    @Test("Debênture comum não paga IOF, só IR sobre o rendimento inteiro")
    func debentureHasNoIof() {
        let debenture = FixedIncome(product: .debenture, indexer: .prefixed, rate: 14, maturity: nil, dailyLiquidity: false)
        let result = debenture.breakdown(invested: 1000, gross: 1200, daysHeld: 200)

        // income = 200; sem IOF; IR = 200 * 20% (181-360 dias)
        #expect(result.iof == 0)
        #expect(abs(result.incomeTax - 40) < 0.001)
    }

    @Test("Resgate depois do vencimento não rende mais nada: fica no valor pago no vencimento")
    func redemptionStopsAtMaturity() {
        let maturity = "2026-06-01"
        let cdb = FixedIncome(product: .cdb, indexer: .cdiPercent, rate: 100, maturity: maturity, dailyLiquidity: false)

        // Dias úteis antes do vencimento (rendem) e depois dele (não deveriam contar).
        let days = ["2026-05-25", "2026-05-26", "2026-05-27", "2026-05-28", "2026-05-29", "2026-05-30", "2026-05-31",
                   "2026-06-01", "2026-06-02", "2026-06-03"].map { iso in
            let parts = iso.split(separator: "-")
            return CdiDayEntity(data: "\(parts[2])/\(parts[1])/\(parts[0])", valor: "0.04")
        }

        let atMaturity    = cdb.redemption(invested: 1000, appliedOn: "2026-05-25", on: maturity, cdi: days)
        let afterMaturity = cdb.redemption(invested: 1000, appliedOn: "2026-05-25", on: "2026-06-10", cdi: days)

        #expect(atMaturity.gross > 1000)
        #expect(atMaturity.gross == afterMaturity.gross)
    }

    // MARK: Fator diário por indexador

    @Test("Pós-fixado % do CDI aplica a porcentagem direto na taxa do dia")
    func cdiPercentDailyFactor() {
        let cdb = FixedIncome(product: .cdb, indexer: .cdiPercent, rate: 110, maturity: nil, dailyLiquidity: true)
        // CDI do dia 0,04%; 110% disso = 0,044%
        #expect(abs(cdb.dailyFactor(cdiDailyRate: 0.0004) - 1.00044) < 1e-9)
    }

    @Test("Prefixado rende a mesma taxa todo dia útil, não depende do CDI")
    func prefixedDailyFactorIgnoresCdi() {
        let cdb = FixedIncome(product: .cdb, indexer: .prefixed, rate: 12, maturity: nil, dailyLiquidity: true)
        #expect(cdb.dailyFactor(cdiDailyRate: 0.1) == cdb.dailyFactor(cdiDailyRate: 0))
    }
}
