import SwiftUI
import SwiftData

struct ProductsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Product.name) private var products: [Product]

    @State private var showNew = false
    @State private var editingProduct: Product?

    var body: some View {
        Group {
            if products.isEmpty {
                ContentUnavailableView("暂无商品", systemImage: "shippingbox",
                                       description: Text("点右上角 + 添加玉米规格"))
            } else {
                List {
                    ForEach(products) { product in
                        Button {
                            editingProduct = product
                        } label: {
                            HStack(spacing: 12) {
                                Text("🌽")
                                    .font(.title2)
                                    .frame(width: 44, height: 44)
                                    .background(Theme.cornYellow.opacity(0.2),
                                                in: RoundedRectangle(cornerRadius: 12))
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(product.name)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.primary)
                                    Text("默认售价 \(Fmt.money(product.defaultPrice)) / 斤")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                VStack(alignment: .trailing, spacing: 2) {
                                    Text(Fmt.jin(product.stockJin))
                                        .font(.subheadline.weight(.bold))
                                        .foregroundStyle(product.stockJin < 500 ? Theme.danger : Theme.deepGreen)
                                    Text("库存")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .padding(.vertical, 4)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                    .onDelete(perform: deleteProducts)
                }
                .listStyle(.plain)
            }
        }
        .background(Theme.creamBackground)
        .navigationTitle("商品管理")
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
        .sheet(isPresented: $showNew) { ProductFormView() }
        .sheet(item: $editingProduct) { product in
            ProductFormView(product: product)
        }
    }

    private func deleteProducts(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(products[index])
        }
        try? modelContext.save()
    }
}

// MARK: - 新增 / 编辑商品

struct ProductFormView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    var product: Product?

    @State private var name = ""
    @State private var priceText = ""
    @State private var stockText = ""
    @State private var note = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("商品信息") {
                    TextField("名称（如：精品甜玉米）", text: $name)
                    NumberFieldRow(label: "默认售价", unit: "元/斤", text: $priceText)
                    NumberFieldRow(label: "当前库存", unit: "斤", text: $stockText)
                    TextField("备注", text: $note)
                }
                if product != nil {
                    Section {
                        Text("提示：库存一般通过进货、开单、损耗自动增减，这里可手动校正盘点数。")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle(product == nil ? "新增商品" : "编辑商品")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }
                        .fontWeight(.bold)
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear {
                if let product {
                    name = product.name
                    priceText = String(format: "%g", product.defaultPrice)
                    stockText = String(format: "%g", product.stockJin)
                    note = product.note
                }
            }
        }
    }

    private func save() {
        if let product {
            product.name = name
            product.defaultPrice = priceText.asDouble ?? product.defaultPrice
            product.stockJin = stockText.asDouble ?? product.stockJin
            product.note = note
        } else {
            modelContext.insert(Product(name: name,
                                        defaultPrice: priceText.asDouble ?? 0,
                                        stockJin: stockText.asDouble ?? 0,
                                        note: note))
        }
        try? modelContext.save()
        dismiss()
    }
}
