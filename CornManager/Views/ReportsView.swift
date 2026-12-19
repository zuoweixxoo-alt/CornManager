import SwiftUI
import SwiftData

struct ReportsView: View {
    @Query private var orders: [SalesOrder]
    @Query private var purchases: [Purchase]
    @Query private var customers: [Customer]
    @Query private var ledger: [LedgerEntry]
    @Query private var arrivals: [VehicleArrival]
    @Query private var losses: [LossRecord]

    private func inThisMonth(_ date: Date) -> Bool {
        Calendar.current.isDate(date, equalTo: Date(), toGranularity: .month)
    }

    private var monthOrders: [SalesOrder] { orders.filter { inThisMonth($0.date) } }
    private var monthSales: Double { monthOrders.reduce(0) { $0 + $1.totalAmount } }
    private var monthJin: Double { monthOrders.reduce(0) { $0 + $1.jin } }
    private var monthPurchases: [Purchase] { purchases.filter { inThisMonth($0.date) } }
    private var monthPurchaseAmount: Double { monthPurchases.reduce(0) { $0 + $1.totalAmount } }

    /// 全部进货的平均进价（元/斤），用于毛利估算
    private var averagePurchasePrice: Double {
        let totalJin = purchases.reduce(0) { $0 + $1.jin }
        guard totalJin > 0 else { return 0 }
        return purchases.reduce(0) { $0 + $1.totalAmount } / totalJin
    }
    private var estimatedGrossProfit: Double {
        monthSales - monthJin * averagePurchasePrice
    }

    private var monthLedger: [LedgerEntry] { ledger.filter { inThisMonth($0.date) } }
    private var monthIncome: Double {
        monthLedger.filter { $0.kind == .income }.reduce(0) { $0 + $1.amount }
    }
    private var monthExpense: Double {
        monthLedger.filter { $0.kind == .expense }.reduce(0) { $0 + $1.amount }
    }

    private var monthArrivals: [VehicleArrival] { arrivals.filter { inThisMonth($0.date) } }
    private var monthLossJin: Double {
        losses.filter { inThisMonth($0.date) }.reduce(0) { $0 + $1.jin }
    }

    private var debtRanking: [Customer] {
        customers.filter { $0.debt > 0.005 }.sorted { $0.debt > $1.debt }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        StatCard(title: "本月销售额", value: Fmt.money(monthSales),
                                 icon: "yensign.circle.fill", color: Theme.cornOrange)
                        StatCard(title: "本月销量", value: Fmt.jin(monthJin),
                                 icon: "scalemass.fill", color: Theme.leafGreen)
                        StatCard(title: "本月进货额", value: Fmt.money(monthPurchaseAmount),
                                 icon: "arrow.down.circle.fill", color: Theme.deepGreen)
                        StatCard(title: "毛利估算", value: Fmt.money(estimatedGrossProfit),
                                 icon: "chart.line.uptrend.xyaxis", color: Theme.cornYellow)
                    }

                    Card {
                        VStack(alignment: .leading, spacing: 12) {
                            Label("本月收支汇总", systemImage: "banknote.fill")
                                .font(.headline)
                                .foregroundStyle(Theme.deepGreen)
                            row("收入", Fmt.money(monthIncome), Theme.leafGreen)
                            row("支出", Fmt.money(monthExpense), Theme.danger)
                            Divider()
                            row("净额", Fmt.money(monthIncome - monthExpense),
                                monthIncome - monthExpense >= 0 ? Theme.cornOrange : Theme.danger)
                            NavigationLink {
                                LedgerView()
                            } label: {
                                Text("查看收支账本明细 ›")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(Theme.deepGreen)
                            }
                        }
                    }

                    Card {
                        VStack(alignment: .leading, spacing: 12) {
                            Label("本月车辆与损耗", systemImage: "truck.box.fill")
                                .font(.headline)
                                .foregroundStyle(Theme.deepGreen)
                            row("到车", "\(monthArrivals.count) 辆", .primary)
                            row("到货", Fmt.jin(monthArrivals.reduce(0) { $0 + $1.jin }), .primary)
                            row("运费", Fmt.money(monthArrivals.reduce(0) { $0 + $1.freight }), .primary)
                            row("损耗", Fmt.jin(monthLossJin), Theme.danger)
                        }
                    }

                    Card {
                        VStack(alignment: .leading, spacing: 12) {
                            Label("欠款客户排行", systemImage: "person.crop.circle.badge.exclamationmark")
                                .font(.headline)
                                .foregroundStyle(Theme.deepGreen)
                            if debtRanking.isEmpty {
                                Text("太好了，没有客户欠款")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            } else {
                                ForEach(Array(debtRanking.enumerated()), id: \.element.id) { index, customer in
                                    NavigationLink {
                                        CustomerDetailView(customer: customer)
                                    } label: {
                                        HStack {
                                            Text("\(index + 1)")
                                                .font(.caption.weight(.bold))
                                                .foregroundStyle(.white)
                                                .frame(width: 22, height: 22)
                                                .background(index == 0 ? Theme.danger : Theme.cornOrange,
                                                            in: Circle())
                                            Text(customer.name)
                                                .foregroundStyle(.primary)
                                            Spacer()
                                            Text(Fmt.money(customer.debt))
                                                .fontWeight(.bold)
                                                .foregroundStyle(Theme.danger)
                                        }
                                        .font(.subheadline)
                                        .padding(.vertical, 3)
                                        .contentShape(Rectangle())
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }

                    Text("毛利估算 = 本月销售额 - 本月销量 × 全部进货平均进价（\(Fmt.money(averagePurchasePrice))/斤），仅供参考。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(16)
            }
            .background(Theme.creamBackground)
            .navigationTitle("报表")
        }
    }

    private func row(_ label: String, _ value: String, _ color: Color) -> some View {
        HStack {
            Text(label).foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .fontWeight(.semibold)
                .foregroundStyle(color)
        }
        .font(.subheadline)
    }
}
