//
//  Plan.swift
//  cotla.app
//

import SwiftUI

/// Planos do Cotla. Por enquanto só mostra o que cada um oferece; ainda não há compra no app.
/// ponytail: sem assinatura, todo mundo é grátis. Quando a compra existir (StoreKit 2), `isPro` passa a vir dela.
/// Os limites valem só no app (o Supabase não confere).
enum Plan {
    static let isPro = false
    static let seenKey = "hasSeenPlans"
    static var name: String { isPro ? "Pro" : "Grátis" }

    static let freeWalletLimit = 3
    /// Pro: cada mira é uma requisição na checagem em segundo plano, então tem teto mesmo assim.
    static let proMiraLimit    = 30

    static var walletLimit: Int { isPro ? .max : freeWalletLimit }
    static var miraLimit: Int { isPro ? proMiraLimit : PriceTargetStore.limit }

    /// Página com mais detalhes dos planos. Trocar pelo endereço definitivo quando ela existir.
    static let learnMoreURL = URL(string: "https://cotla.app/planos")!

    static func presentPlans(from presenter: UIViewController, reason: String? = nil) {
        presenter.present(UIHostingController(rootView: PlansView(reason: reason)), animated: true)
    }
}

/// Grátis x Pro lado a lado, com link para a página que explica melhor.
struct PlansView: View {
    let reason: String?
    @Environment(\.dismiss) private var dismiss

    private let brand = Color("BrandGreen")

    var body: some View {
        NavigationStack {
            List {
                if let reason {
                    Section {
                        Label(reason, systemImage: "info.circle").foregroundStyle(.secondary)
                    }
                }

                Section {
                    feature("briefcase.fill", "Carteiras", "Até \(Plan.freeWalletLimit)")
                    feature("scope", "Miras de preço", "Até \(PriceTargetStore.limit)")
                    feature("chart.line.uptrend.xyaxis", "Cotações, desempenho e proventos", "Incluído")
                } header: {
                    planHeader("Grátis", icon: "person.fill", badge: Plan.isPro ? nil : "Seu plano")
                }

                Section {
                    feature("briefcase.fill", "Carteiras", "Ilimitadas")
                    feature("scope", "Miras de preço", "Até \(Plan.proMiraLimit)")
                    feature("chart.pie.fill", "Patrimônio consolidado", "Todas as carteiras somadas")
                    feature("checkmark.seal.fill", "Tudo do plano Grátis", "Incluído")
                } header: {
                    planHeader("Pro", icon: "crown.fill", badge: Plan.isPro ? "Seu plano" : "Em breve")
                }

                Section {
                    Link(destination: Plan.learnMoreURL) {
                        Label("Conhecer melhor os planos", systemImage: "safari")
                    }
                    .tint(brand)
                }
            }
            .navigationTitle("Planos")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("OK") { dismiss() }
                }
            }
        }
    }

    private func planHeader(_ title: String, icon: String, badge: String?) -> some View {
        HStack {
            Label(title, systemImage: icon).font(.title3.bold()).foregroundStyle(brand)
            Spacer()
            if let badge {
                Text(badge).font(.caption.bold()).padding(.horizontal, 8).padding(.vertical, 2)
                    .background(brand.opacity(0.15), in: Capsule())
                    .foregroundStyle(brand)
            }
        }
        .textCase(nil)
    }

    private func feature(_ icon: String, _ title: String, _ detail: String) -> some View {
        LabeledContent {
            Text(detail)
        } label: {
            Label { Text(title) } icon: { Image(systemName: icon).foregroundStyle(brand) }
        }
    }
}
