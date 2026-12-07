//
//  PriceTargetChecker.swift
//  cotla.app
//

import BackgroundTasks
import UserNotifications

/// Confere a mira de preço dos favoritos em segundo plano.
/// ponytail: pedir a cada hora é só um pedido ao iOS, que decide quando roda de verdade pelo orçamento
/// de background refresh (pode ser bem menos frequente). Fazer disso uma garantia exigiria servidor e
/// push, fora do escopo aqui.
enum PriceTargetChecker {
    static let taskIdentifier = "com.costa.cotla-app.priceTargets"
    private static let interval: TimeInterval = 60 * 60

    static func register() {
        _ = BGTaskScheduler.shared.register(forTaskWithIdentifier: taskIdentifier, using: nil) { task in
            handle(task as! BGAppRefreshTask)
        }
    }

    static func scheduleNext() {
        let request = BGAppRefreshTaskRequest(identifier: taskIdentifier)
        request.earliestBeginDate = Date().addingTimeInterval(interval)
        try? BGTaskScheduler.shared.submit(request)
    }

    private static func handle(_ task: BGAppRefreshTask) {
        scheduleNext()

        let work = Task {
            await checkTargets()
            task.setTaskCompleted(success: true)
        }
        task.expirationHandler = { work.cancel() }
    }

    /// Busca a cotação de cada mira (no máximo `PriceTargetStore.limit`) e, pra quem cruzou o valor,
    /// notifica e libera a vaga. Mesmo jeito de buscar da tela de Favoritos: não cobre cripto/Tesouro.
    static func checkTargets() async {
        // Fora do pregão o preço não muda: não vale gastar requisição nem o orçamento do background refresh.
        guard BusinessDays.isMarketOpen() else { return }

        for target in PriceTargetStore.all() {
            guard let response = try? await ApiService.shared.getAllTickers(for: 1, search: target.symbol, kind: nil),
                  let price = response.results.first(where: { $0.symbol == target.symbol })?.quote.lastPrice else { continue }

            guard target.isReached(at: price) else { continue }

            notify(target: target, price: price)
            PriceTargetStore.remove(symbol: target.symbol)
        }
    }

    private static func notify(target: PriceTargetStore.Target, price: Double) {
        guard ProfileSettings.notificationsEnabled else { return }

        let content   = UNMutableNotificationContent()
        content.title = "Mira de preço atingida"
        content.body  = "\(target.name) chegou a \(price.asCurrency); sua mira era \(target.target.asCurrency)."
        content.sound = .default

        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "priceTarget-\(target.symbol)",
                                                                       content: content, trigger: nil))
    }
}
