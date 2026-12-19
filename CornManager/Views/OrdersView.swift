import SwiftUI
import SwiftData

// MARK: - 订单列表

struct OrdersView: View {
    @Query(sort: \SalesOrder.date, order: .reverse) private var orders: [SalesOrder]
    @State private var filter: Filter = .all
    @State private var showNewOrder = false

    enum Filter: String, CaseIterable, Identifiable {
        case all = "全部"
        case unsettled = "未结清"
        case settled = "已结清"
        var id: String { rawValue }
    }

    private var filtered: [SalesOrder] {
        switch filter {
        case .all: return orders
        case .unsettled: return orders.filter { !$0.isSettled }
        case .settled: return orders.filter { $0.isSettled }
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("筛选", selection: $filter) {
                    ForEach(Filter.allCases) { f in
                        Text(f.rawValue).tag(f)
                    }
                }
                .pickerStyle(.segmented)
                .padding(16)

                if filtered.isEmpty {
                    Spacer()
                    ContentUnavailableView("暂无订单", systemImage: "doc.text",
                                           description: Text("点右上角 + 新建订单"))
                    Spacer()
                } else {
                    List(filtered) { order in
                        NavigationLink {
                            OrderDetailView(order: order)
                        } label: {
                            OrderRow(order: order)
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .background(Theme.creamBackground)
            .navigationTitle("销售订单")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showNewOrder = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                    }
                }
            }
            .sheet(isPresented: $showNewOrder) { NewOrderView() }
        }
    }
}

// MARK: - 订单详情

struct OrderDetailView: View {
    let order: SalesOrder
    @State private var showRepayment = false

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Card {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            Text(order.productName)
                                .font(.title3.bold())
                            Spacer()
                            StatusBadge(settled: order.isSettled)
                        }
                        detailRow("客户", order.customer?.name ?? "散客")
                        detailRow("日期", Fmt.day(order.date))
                        detailRow("数量", Fmt.jin(order.jin))
                        detailRow("单价", "\(Fmt.money(order.unitPrice)) / 斤")
                        detailRow("付款方式", order.paymentTypeRaw)
                        if !order.note.isEmpty {
                            detailRow("备注", order.note)
                        }
                        Divider()
                        detailRow("订单金额", Fmt.money(order.totalAmount), bold: true)
                        detailRow("已付", Fmt.money(order.paidAmount))
                        detailRow("未付", Fmt.money(order.unpaidAmount),
                                  color: order.isSettled ? .secondary : Theme.danger, bold: !order.isSettled)
                    }
                }

                if !order.isSettled, order.customer != nil {
                    Button {
                        showRepayment = true
                    } label: {
                        Label("登记收款", systemImage: "banknote.fill")
                            .font(.headline)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 15)
                            .background(Theme.headerGradient, in: RoundedRectangle(cornerRadius: 16))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(16)
        }
        .background(Theme.creamBackground)
        .navigationTitle("订单详情")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showRepayment) {
            NewRepaymentView(preselectedCustomer: order.customer)
        }
    }

    private func detailRow(_ label: String, _ value: String,
                           color: Color = .primary, bold: Bool = false) -> some View {
        HStack {
            Text(label).foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .foregroundStyle(color)
                .fontWeight(bold ? .bold : .regular)
        }
        .font(.subheadline)
    }
}

// MARK: - 新建订单（开单）

struct NewOrderView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @Query(sort: \Customer.name) private var customers: [Customer]
    @Query(sort: \Product.name) private var products: [Product]

    @State private var customerID: UUID?
    @State private var productID: UUID?
    @State private var jinText = ""
    @State private var priceText = ""
    @State private var paymentType: PaymentType = .cash
    @State private var paidText = ""
    @State private var date = Date()
    @State private var note = ""
    @State private var errorMessage: String?

    private var selectedProduct: Product? {
        products.first { $0.id == productID }
    }
    private var selectedCustomer: Customer? {
        customers.first { $0.id == customerID }
    }
    private var jin: Double { jinText.asDouble ?? 0 }
    private var price: Double { priceText.asDouble ?? 0 }
    private var total: Double { jin * price }

    private var paidAmount: Double {
        switch paymentType {
        case .cash: return total
        case .credit: return 0
        case .partial: return min(paidText.asDouble ?? 0, total)
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("客户与商品") {
                    Picker("客户", selection: $customerID) {
                        Text("请选择客户").tag(UUID?.none)
                        ForEach(customers) { customer in
                            Text(customer.name).tag(Optional(customer.id))
                        }
                    }
                    Picker("商品", selection: $productID) {
                        Text("请选择商品").tag(UUID?.none)
                        ForEach(products) { product in
                            Text("\(product.name)（库存 \(Fmt.jin(product.stockJin))）")
                                .tag(Optional(product.id))
                        }
                    }
                }

                Section("数量与价格") {
                    NumberFieldRow(label: "数量", unit: "斤", text: $jinText)
                    NumberFieldRow(label: "单价", unit: "元/斤", text: $priceText)
                    HStack {
                        Text("订单金额").fontWeight(.semibold)
                        Spacer()
                        Text(Fmt.money(total))
                            .font(.headline)
                            .foregroundStyle(Theme.cornOrange)
                    }
                }

                Section("付款") {
                    Picker("付款方式", selection: $paymentType) {
                        ForEach(PaymentType.allCases) { type in
                            Text(type.rawValue).tag(type)
                        }
                    }
                    .pickerStyle(.segmented)

                    if paymentType == .partial {
                        NumberFieldRow(label: "已付金额", unit: "元", text: $paidText)
                    }
                    if paymentType != .cash {
                        HStack {
                            Text("赊账金额")
                            Spacer()
                            Text(Fmt.money(total - paidAmount))
                                .foregroundStyle(Theme.danger)
                                .fontWeight(.semibold)
                        }
                    }
                }

                Section("其他") {
                    DatePicker("日期", selection: $date, displayedComponents: .date)
                    TextField("备注（选填）", text: $note)
                }

                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .foregroundStyle(Theme.danger)
                            .font(.footnote)
                    }
                }
            }
            .navigationTitle("销售开单")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }
                        .fontWeight(.bold)
                }
            }
            .onChange(of: productID) { _, _ in
                if let product = selectedProduct {
                    priceText = String(format: "%g", product.defaultPrice)
                }
            }
        }
    }

    private func save() {
        guard let customer = selectedCustomer else {
            errorMessage = "请选择客户"
            return
        }
        guard let product = selectedProduct else {
            errorMessage = "请选择商品"
            return
        }
        guard jin > 0 else {
            errorMessage = "请输入斤数"
            return
        }
        guard price > 0 else {
            errorMessage = "请输入单价"
            return
        }
        guard jin <= product.stockJin else {
            errorMessage = "库存不足：\(product.name) 只剩 \(Fmt.jin(product.stockJin))"
            return
        }

        let order = SalesOrder(date: date, productName: product.name, jin: jin,
                               unitPrice: price, paidAmount: paidAmount,
                               paymentType: paymentType, note: note)
        order.customer = customer
        order.product = product
        product.stockJin -= jin
        modelContext.insert(order)
        // 现结/部分付款的已付部分自动记入收支（赊账部分不计收入，还款时再记）
        if paidAmount > 0 {
            modelContext.insert(LedgerEntry(
                date: date, category: .salesReceipt, amount: paidAmount,
                note: "\(product.name) \(Fmt.jin(jin)) 开单收款",
                relatedName: customer.name, isAuto: true))
        }
        try? modelContext.save()
        dismiss()
    }
}
