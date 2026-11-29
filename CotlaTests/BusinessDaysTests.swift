//
//  BusinessDaysTests.swift
//  CotlaTests
//

import Testing
import Foundation

@Suite("Diuuas úteis: calendário ANBIMA (fins de semana, feriados fixos e móveis pela Páscoa)")
struct BusinessDaysTests {

    private static let isoDay = Date.ISO8601FormatStyle(timeZone: .gmt).year().month().day()

    private static func date(_ iso: String) -> Date {
        try! Date(iso, strategy: isoDay)
    }

    @Test("Sábado e domingo não são dia útil")
    func weekendIsNotBusinessDay() {
        #expect(BusinessDays.isBusinessDay(date("2026-01-03")) == false) // sábado
        #expect(BusinessDays.isBusinessDay(date("2026-01-04")) == false) // domingo
    }

    @Test("Segunda-feira comum, sem feriado, é dia útil")
    func plainMondayIsBusinessDay() {
        #expect(BusinessDays.isBusinessDay(date("2026-01-05")) == true)
    }

    @Test("Feriado fixo (Ano Novo) não é dia útil mesmo caindo num dia de semana")
    func fixedHolidayIsNotBusinessDay() {
        // 01/01/2026 cai numa quinta-feira: só o feriado explica não ser dia útil.
        #expect(BusinessDays.isBusinessDay(date("2026-01-01")) == false)
    }

    @Test("Feriados móveis pela Páscoa de 2026 (Carnaval, Sexta Santa e Corpus Christi)")
    func easterBasedHolidays() {
        // Páscoa 2026 = 5 de abril (fonte: timeanddate.com / Old Farmer's Almanac).
        #expect(BusinessDays.isBusinessDay(date("2026-02-16")) == false) // Carnaval (segunda)
        #expect(BusinessDays.isBusinessDay(date("2026-02-17")) == false) // Carnaval (terça)
        #expect(BusinessDays.isBusinessDay(date("2026-04-03")) == false) // Sexta-feira Santa
        #expect(BusinessDays.isBusinessDay(date("2026-06-04")) == false) // Corpus Christi

        // Um dia antes e um depois de cada um já voltam a ser dia útil comum.
        #expect(BusinessDays.isBusinessDay(date("2026-02-18")) == true)
        #expect(BusinessDays.isBusinessDay(date("2026-04-02")) == true)
    }

    @Test("Conta só os dias úteis de uma semana comum, do início (incl.) ao fim (excl.)")
    func countsBusinessDaysInAWeek() {
        // 05/01 (seg) a 09/01 (sex): 5 dias úteis; 10/01 (sáb) fica de fora por ser o limite exclusivo.
        #expect(BusinessDays.count(from: "2026-01-05", to: "2026-01-10") == 5)
    }

    @Test("Início igual ao fim não conta nenhum dia")
    func sameStartAndEndCountsZero() {
        #expect(BusinessDays.count(from: "2026-01-05", to: "2026-01-05") == 0)
    }

    private static func saoPauloDate(_ iso: String, hour: Int) -> Date {
        var calendar      = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Sao_Paulo")!
        let parts         = iso.split(separator: "-").compactMap { Int($0) }
        return calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2], hour: hour))!
    }

    @Test("Mercado só está aberto em dia útil e entre 10h e 18h, horário de Brasília")
    func marketOpenWindow() {
        #expect(BusinessDays.isMarketOpen(at: Self.saoPauloDate("2026-01-05", hour: 14)) == true)  // segunda, 14h
        #expect(BusinessDays.isMarketOpen(at: Self.saoPauloDate("2026-01-05", hour: 9)) == false)  // antes de abrir
        #expect(BusinessDays.isMarketOpen(at: Self.saoPauloDate("2026-01-05", hour: 19)) == false) // depois de fechar
        #expect(BusinessDays.isMarketOpen(at: Self.saoPauloDate("2026-01-03", hour: 14)) == false) // sábado
    }
}
