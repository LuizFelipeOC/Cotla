//
//  PortfolioNotifications.swift
//  cotla.app
//

import UserNotifications

/// Avisos locais de vencimento de renda fixa e de data com/pagamento de provento.
/// Sem servidor: a cada atualização da carteira, troca os avisos pendentes pelos que valem com os dados de agora.
enum PortfolioNotifications {

    private static let center   = UNUserNotificationCenter.current()
    private static let prefixes = ["maturity-", "datacom-", "payment-"]

    static func requestAuthorization() {
        center.requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }

    static func schedule(positions: [PositionEntity], dividends: [UpcomingDividend], today: String) {
        guard ProfileSettings.notificationsEnabled else { return }

        var requests = positions.compactMap { position -> UNNotificationRequest? in
            guard let fixedIncome = position.fixedIncome, let maturity = fixedIncome.maturity,
                  !position.isClosed, !fixedIncome.isMatured(on: today) else { return nil }

            return request(id: "maturity-\(position.symbol)", date: maturity, title: "Vencimento hoje",
                           body: "\(position.name ?? fixedIncome.product.title) vence hoje e cai na sua conta.")
        }

        for dividend in dividends {
            if let dataCom = dividend.dataCom, dataCom > today {
                requests.append(request(id: "datacom-\(dividend.id)", date: dataCom, title: "Data com hoje",
                                        body: "Hoje é a data com de \(dividend.symbol): quem tiver na carteira até o fim do dia recebe o provento."))
            }

            requests.append(request(id: "payment-\(dividend.id)", date: dividend.paymentDate, title: "Provento hoje",
                                    body: "\(dividend.symbol) paga \(dividend.amount.asCurrency) de \(dividend.label.lowercased()) hoje."))
        }

        // Reagenda do zero: evita acumular avisos de posições vendidas ou proventos já pagos.
        center.getPendingNotificationRequests { pending in
            let stale = pending.map(\.identifier).filter { id in prefixes.contains { id.hasPrefix($0) } }
            center.removePendingNotificationRequests(withIdentifiers: stale)
            requests.forEach { center.add($0) }
        }
    }

    private static func request(id: String, date: String, title: String, body: String) -> UNNotificationRequest {
        let content   = UNMutableNotificationContent()
        content.title  = title
        content.body   = body
        content.sound  = .default

        var components  = Self.components(from: date)
        components.hour = 9

        return UNNotificationRequest(identifier: id, content: content,
                                     trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: false))
    }

    /// "2026-12-21" → ano/mês/dia pro gatilho do calendário.
    private static func components(from isoDate: String) -> DateComponents {
        let parts = isoDate.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return DateComponents() }
        return DateComponents(year: parts[0], month: parts[1], day: parts[2])
    }
}
