import SwiftUI
import SwiftData

// MARK: - 进货记录列表

struct PurchasesView: View {
    @Query(sort: \Purchase.date, order: .reverse) private var purchases: [Purchase]
    @State private var showNew = false

    var body: some View {
        Group {
            if purchases.isEmpty {
                ContentUnavailableView("暂无进货记录", systemImage: "arrow.down.circle",
                                       description: Text("点右上角 + 登记进货"))
            } else {
                List(purchases) { purchase in
                    HStack(spacing: 12) {
                        Image(systemName: "arrow.down.circle.fill")
                            .foregroundStyle(.white)
                            .frame(width: 38, height: 38)
                            .background(Theme.deepGreen, in: RoundedRectangle(cornerRadius: 11))
                        VStack(alignment: .leading, spacing: 3) {
                            Text(purchase.productName)
                                .font(.subheadline.weight(.semibold))
                            Text("\(Fmt.day(purchase.date))\(purchase.supplier.isEmpty ? "" : " · \(purchase.supplier)")")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            Text(Fmt.money(purchase.totalAmount))
                                .font(.subheadline.weight(.bold))
                            Text("\(Fmt.jin(purchase.jin)) × \(Fmt.money(purchase.unitPrice))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }
                .listStyle(.plain)
            }
        }
        .background(Theme.creamBackground)
        .navigationTitle("进货记录")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showNew = true
                } label: {
                    Image(systemName: "plus.circle.fill")
                }
            }
        }
        .sheet(isPresented: $showNew) { NewPurchaseView() }
    }
}

// MARK: - 登记进货

struct NewPurchaseView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @Query(sort: \Product.name) private var products: [Product]

    @State private var productID: UUID?
    @State private var jinText = ""
    @State private var priceText = ""
    @State private var supplier = ""
    @State private var date = Date()
    @State private var note = ""
    @State private var isPaid = true
    @State private var errorMessage: String?

    private var selectedProduct: Product? {
        products.first { $0.id == productID }
    }
    private var total: Double {
        (jinText.asDouble ?? 0) * (priceText.asDouble ?? 0)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("进货信息") {
                    Picker("商品", selection: $productID) {
                        Text("请选择商品").tag(UUID?.none)
                        ForEach(products) { product in
                            Text(product.name).tag(Optional(product.id))
                        }
                    }
                    NumberFieldRow(label: "数量", unit: "斤", text: $jinText)
                    NumberFieldRow(label: "进价", unit: "元/斤", text: $priceText)
                    HStack {
                        Text("进货金额").fontWeight(.semibold)
                        Spacer()
                        Text(Fmt.money(total))
                            .font(.headline)
                            .foregroundStyle(Theme.cornOrange)
                    }
                }
                Section("其他") {
                    TextField("供应商名称", text: $supplier)
                    DatePicker("日期", selection: $date, displayedComponents: .date)
                    TextField("备注（选填）", text: $note)
                    Toggle("已付进货款（自动记支出）", isOn: $isPaid)
                }
                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .foregroundStyle(Theme.danger)
                            .font(.footnote)
                    }
                }
            }
            .navigationTitle("登记进货")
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
        }
    }

    private func save() {
        guard let product = selectedProduct else {
            errorMessage = "请选择商品"
            return
        }
        guard let jin = jinText.asDouble, jin > 0 else {
            errorMessage = "请输入斤数"
            return
        }
        guard let price = priceText.asDouble, price > 0 else {
            errorMessage = "请输入进价"
            return
        }

        let purchase = Purchase(date: date, productName: product.name, jin: jin,
                                unitPrice: price, supplier: supplier, note: note)
        purchase.product = product
        product.stockJin += jin
        modelContext.insert(purchase)
        if isPaid {
            modelContext.insert(LedgerEntry(
                date: date, category: .purchasePayment, amount: jin * price,
                note: "\(product.name) \(Fmt.jin(jin)) 进货款",
                relatedName: supplier, isAuto: true))
        }
        try? modelContext.save()
        dismiss()
    }
}

// MARK: - 损耗记录列表

struct LossesView: View {
    @Query(sort: \LossRecord.date, order: .reverse) private var losses: [LossRecord]
    @State private var showNew = false

    var body: some View {
        Group {
            if losses.isEmpty {
                ContentUnavailableView("暂无损耗记录", systemImage: "leaf",
                                       description: Text("点右上角 + 登记损耗"))
            } else {
                List(losses) { loss in
                    HStack(spacing: 12) {
                        Image(systemName: "trash.fill")
                            .foregroundStyle(.white)
                            .frame(width: 38, height: 38)
                            .background(Theme.danger, in: RoundedRectangle(cornerRadius: 11))
                        VStack(alignment: .leading, spacing: 3) {
                            Text(loss.productName)
                                .font(.subheadline.weight(.semibold))
                            Text("\(Fmt.day(loss.date))\(loss.reason.isEmpty ? "" : " · \(loss.reason)")")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text("-\(Fmt.jin(loss.jin))")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(Theme.danger)
                    }
                    .padding(.vertical, 4)
                }
                .listStyle(.plain)
            }
        }
        .background(Theme.creamBackground)
        .navigationTitle("损耗记录")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showNew = true
                } label: {
                    Image(systemName: "plus.circle.fill")
                }
            }
        }
        .sheet(isPresented: $showNew) { NewLossView() }
    }
}

// MARK: - 登记损耗

struct NewLossView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @Query(sort: \Product.name) private var products: [Product]

    @State private var productID: UUID?
    @State private var jinText = ""
    @State private var reason = ""
    @State private var date = Date()
    @State private var errorMessage: String?

    private var selectedProduct: Product? {
        products.first { $0.id == productID }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("损耗信息") {
                    Picker("商品", selection: $productID) {
                        Text("请选择商品").tag(UUID?.none)
                        ForEach(products) { product in
                            Text("\(product.name)（库存 \(Fmt.jin(product.stockJin))）")
                                .tag(Optional(product.id))
                        }
                    }
                    NumberFieldRow(label: "损耗数量", unit: "斤", text: $jinText)
                    TextField("原因（如：变质、破损、失水）", text: $reason)
                    DatePicker("日期", selection: $date, displayedComponents: .date)
                }
                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .foregroundStyle(Theme.danger)
                            .font(.footnote)
                    }
                }
            }
            .navigationTitle("登记损耗")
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
        }
    }

    private func save() {
        guard let product = selectedProduct else {
            errorMessage = "请选择商品"
            return
        }
        guard let jin = jinText.asDouble, jin > 0 else {
            errorMessage = "请输入损耗斤数"
            return
        }
        guard jin <= product.stockJin else {
            errorMessage = "损耗不能超过库存 \(Fmt.jin(product.stockJin))"
            return
        }

        let loss = LossRecord(date: date, productName: product.name, jin: jin, reason: reason)
        loss.product = product
        product.stockJin -= jin
        modelContext.insert(loss)
        try? modelContext.save()
        dismiss()
    }
}
