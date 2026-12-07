//
//  ConsolidatedView.swift
//  cotla.app
//

import Charts
import SwiftUI

/// Pro: todas as carteiras somadas, quanto cada uma pesa e a divisão por categoria.
/// ponytail: as carteiras fora da ativa usam a última cotação de quando foram abertas (só a ativa é atualizada).
/// Buscar cotações de todas aqui se a diferença incomodar.
struct ConsolidatedView: View {
    let wallets: [PortfolioStore.Wallet]

    private var open: [PositionEntity] { wallets.flatMap(\.positions).filter { !$0.isClosed } }
    private var total: Double { open.reduce(0) { $0 + $1.currentValue } }
    private var invested: Double { open.reduce(0) { $0 + $1.invested } }

    private var byKind: [(kind: AssetKind, value: Double)] {
        AssetKind.allCases
            .map { kind in (kind, open.filter { $0.kind == kind }.reduce(0) { $0 + $1.currentValue }) }
            .filter { $0.1 > 0 }
    }

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Patrimônio total").font(.subheadline).foregroundStyle(.secondary)
                    Text(total.asCurrency).font(.largeTitle.bold())
                    let variation = total - invested
                    Text("Investido \(invested.asCurrency) · \(variation >= 0 ? "+" : "-")\(abs(variation).asCurrency)")
                        .font(.subheadline)
                        .foregroundStyle(variation >= 0 ? .green : .red)
                }
            }

            Section("Por carteira") {
                ForEach(wallets, id: \.id) { wallet in
                    let value = wallet.positions.filter { !$0.isClosed }.reduce(0) { $0 + $1.currentValue }
                    VStack(alignment: .leading, spacing: 6) {
                        LabeledContent(wallet.name, value: value.asCurrency)
                        ProgressView(value: total > 0 ? value / total : 0).tint(Color("BrandGreen"))
                    }
                }
            }

            if !byKind.isEmpty {
                Section("Por categoria") {
                    Chart(byKind, id: \.kind) { item in
                        SectorMark(angle: .value("Valor", item.value), innerRadius: .ratio(0.6), angularInset: 1.5)
                            .foregroundStyle(Color(item.kind.color))
                    }
                    .frame(height: 180)
                    .padding(.vertical, 8)

                    ForEach(byKind, id: \.kind) { item in
                        LabeledContent {
                            Text("\(item.value.asCurrency) · \(item.value / total * 100, specifier: "%.1f")%")
                        } label: {
                            Label { Text(item.kind.title) } icon: { Circle().fill(Color(item.kind.color)).frame(width: 10) }
                        }
                    }
                }
            }
        }
    }
}
