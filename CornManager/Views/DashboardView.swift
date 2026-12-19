import SwiftUI
import SwiftData
import Charts

struct DashboardView: View {
    @AppStorage("companyName") private var companyName = "鲜食玉米批发"

    @Query(sort: \SalesOrder.date, order: .reverse) private var orders: [SalesOrder]
    @Query private var products: [Product]
    @Query private var customers: [Customer]
    @Query private var arrivals: [VehicleArrival]
    @Query private var ledger: [LedgerEntry]

    @State private var showNewOrder = false
    @State private var showNewPurchase = false
    @State private var showNewRepayment = false

    private var todayOrders: [SalesOrder] {
        orders.filter { Calendar.current.isDateInToday($0.date) }
    }
    private var todaySales: Double { todayOrders.reduce(0) { $0 + $1.totalAmount } }
    private var todayJin: Double { todayOrders.reduce(0) { $0 + $1.jin } }
    private var totalReceivable: Double {
        customers.reduce(0) { $0 + max($1.debt, 0) }
    }
    private var totalStock: Double { products.reduce(0) { $0 + $1.stockJin } }
    private var todayVehicleCount: Int {
        arrivals.filter { Calendar.current.isDateInToday($0.date) }.count
    }
    private var todayNetIncome: Double {
        ledger
            .filter { Calendar.current.isDateInToday($0.date) }
            .reduce(0) { $0 + $1.signedAmount }
    }

    private struct DaySales: Identifiable {
        let id = UUID()
        let label: String
        let amount: Double
    }

    private var last7Days: [DaySales] {
        let cal = Calendar.current
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "E"
        return (0..<7).reversed().map { offset in
            let day = cal.date(byAdding: .day, value: -offset, to: Date()) ?? Date()
            let amount = orders
                .filter { cal.isDate($0.date, inSameDayAs: day) }
                .reduce(0) { $0 + $1.totalAmount }
            return DaySales(label: offset == 0 ? "今天" : f.string(from: day), amount: amount)
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    header
                    statsGrid
                    quickActions
                    chartCard
                    recentOrders
                }
                .padding(16)
            }
            .background(Theme.creamBackground)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showNewOrder) { NewOrderView() }
            .sheet(isPresented: $showNewPurchase) { NewPurchaseView() }
            .sheet(isPresented: $showNewRepayment) { NewRepaymentView() }
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            Text("🌽")
                .font(.system(size: 34))
                .frame(width: 56, height: 56)
                .background(.white.opacity(0.18), in: RoundedRectangle(cornerRadius: 16))
            VStack(alignment: .leading, spacing: 3) {
                Text(companyName)
                    .font(.title3.bold())
                    .foregroundStyle(.white)
                Text(Fmt.day(Date()))
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.85))
            }
            Spacer()
        }
        .padding(18)
        .background(Theme.headerGradient, in: RoundedRectangle(cornerRadius: 22))
        .shadow(color: Theme.deepGreen.opacity(0.35), radius: 12, x: 0, y: 6)
    }

    private var statsGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            StatCard(title: "今日销售额", value: Fmt.money(todaySales),
                     icon: "yensign.circle.fill", color: Theme.cornOrange)
            StatCard(title: "今日销量", value: Fmt.jin(todayJin),
                     icon: "scalemass.fill", color: Theme.leafGreen)
            StatCard(title: "应收账款", value: Fmt.money(totalReceivable),
                     icon: "clock.badge.exclamationmark.fill", color: Theme.danger)
            StatCard(title: "库存总量", value: Fmt.jin(totalStock),
                     icon: "shippingbox.fill", color: Theme.deepGreen)
            StatCard(title: "今日到车", value: "\(todayVehicleCount) 辆",
                     icon: "truck.box.fill", color: Theme.leafGreen)
            StatCard(title: "今日净收入", value: Fmt.money(todayNetIncome),
                     icon: "banknote.fill", color: Theme.cornOrange)
        }
    }

    private var quickActions: some View {
        HStack(spacing: 12) {
            QuickActionButton(title: "开单", icon: "plus.circle.fill",
                              gradient: Theme.cornGradient) { showNewOrder = true }
            QuickActionButton(title: "进货", icon: "arrow.down.circle.fill",
                              gradient: Theme.headerGradient) { showNewPurchase = true }
            QuickActionButton(title: "收款", icon: "banknote.fill",
                              gradient: LinearGradient(colors: [Theme.leafGreen, Theme.cornYellow],
                                                       startPoint: .topLeading, endPoint: .bottomTrailing)) {
                showNewRepayment = true
            }
        }
    }

    private var chartCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                Label("近 7 天销售额", systemImage: "chart.bar.fill")
                    .font(.headline)
                    .foregroundStyle(Theme.deepGreen)
                Chart(last7Days) { day in
                    BarMark(
                        x: .value("日期", day.label),
                        y: .value("销售额", day.amount)
                    )
                    .foregroundStyle(Theme.cornGradient)
                    .cornerRadius(6)
                }
                .frame(height: 170)
                .chartYAxis {
                    AxisMarks(position: .leading)
                }
            }
        }
    }

    private var recentOrders: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                Label("最近订单", systemImage: "doc.text.fill")
                    .font(.headline)
                    .foregroundStyle(Theme.deepGreen)
                if orders.isEmpty {
                    Text("暂无订单，点上方「开单」开始第一单")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(orders.prefix(5))) { order in
                        NavigationLink {
                            OrderDetailView(order: order)
                        } label: {
                            OrderRow(order: order)
                        }
                        .buttonStyle(.plain)
                        if order.id != orders.prefix(5).last?.id {
                            Divider()
                        }
                    }
                }
            }
        }
    }
}

/// 订单行（首页与订单列表共用）
struct OrderRow: View {
    let order: SalesOrder

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "leaf.fill")
                .foregroundStyle(.white)
                .frame(width: 38, height: 38)
                .background(Theme.leafGreen, in: RoundedRectangle(cornerRadius: 11))
            VStack(alignment: .leading, spacing: 3) {
                Text(order.customer?.name ?? "散客")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                Text("\(order.productName) · \(Fmt.jin(order.jin)) · \(Fmt.date(order.date))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 4) {
                Text(Fmt.money(order.totalAmount))
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.primary)
                StatusBadge(settled: order.isSettled)
            }
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }
}
