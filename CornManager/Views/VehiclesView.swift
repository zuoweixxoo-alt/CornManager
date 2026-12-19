import SwiftUI
import SwiftData

// MARK: - 车辆到货列表 + 统计

struct VehiclesView: View {
    @Query(sort: \VehicleArrival.date, order: .reverse) private var arrivals: [VehicleArrival]
    @State private var showNew = false
    @State private var showCommonVehicles = false

    private var todayArrivals: [VehicleArrival] {
        arrivals.filter { Calendar.current.isDateInToday($0.date) }
    }
    private var monthFreight: Double {
        let cal = Calendar.current
        return arrivals
            .filter { cal.isDate($0.date, equalTo: Date(), toGranularity: .month) }
            .reduce(0) { $0 + $1.freight }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())],
                          spacing: 10) {
                    miniStat("今日到车", "\(todayArrivals.count) 辆", "truck.box.fill", Theme.deepGreen)
                    miniStat("今日到货", Fmt.jin(todayArrivals.reduce(0) { $0 + $1.jin }),
                             "scalemass.fill", Theme.leafGreen)
                    miniStat("本月运费", Fmt.money(monthFreight), "yensign.circle.fill", Theme.cornOrange)
                }

                if arrivals.isEmpty {
                    ContentUnavailableView("暂无到货记录", systemImage: "truck.box",
                                           description: Text("点右上角 + 登记到货车辆"))
                        .padding(.top, 40)
                } else {
                    ForEach(arrivals) { arrival in
                        NavigationLink {
                            VehicleArrivalDetailView(arrival: arrival)
                        } label: {
                            arrivalCard(arrival)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(16)
        }
        .background(Theme.creamBackground)
        .navigationTitle("车辆到货")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: 16) {
                    Button {
                        showCommonVehicles = true
                    } label: {
                        Image(systemName: "star.circle")
                    }
                    Button {
                        showNew = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                    }
                }
            }
        }
        .sheet(isPresented: $showNew) { NewVehicleArrivalView() }
        .sheet(isPresented: $showCommonVehicles) { CommonVehiclesView() }
    }

    private func miniStat(_ title: String, _ value: String, _ icon: String, _ color: Color) -> some View {
        VStack(spacing: 5) {
            Image(systemName: icon)
                .foregroundStyle(color)
            Text(value)
                .font(.subheadline.weight(.bold))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(Theme.cardBackground, in: RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.06), radius: 8, x: 0, y: 3)
    }

    private func arrivalCard(_ arrival: VehicleArrival) -> some View {
        Card {
            HStack(spacing: 12) {
                Image(systemName: "truck.box.fill")
                    .foregroundStyle(.white)
                    .frame(width: 42, height: 42)
                    .background(Theme.headerGradient, in: RoundedRectangle(cornerRadius: 12))
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 8) {
                        Text(arrival.plateNumber)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(.primary)
                        if arrival.stockedIn {
                            Text("已入库")
                                .font(.caption2.weight(.semibold))
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2)
                                .foregroundStyle(Theme.leafGreen)
                                .background(Theme.leafGreen.opacity(0.14), in: Capsule())
                        }
                    }
                    Text("\(Fmt.day(arrival.date))\(arrival.origin.isEmpty ? "" : " · \(arrival.origin)")")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    if !arrival.productName.isEmpty {
                        Text("\(arrival.productName) \(Fmt.jin(arrival.jin))")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(Fmt.jin(arrival.jin))
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.primary)
                    if arrival.freight > 0 {
                        Text("运费 \(Fmt.money(arrival.freight))")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }
}

// MARK: - 到货详情（一键入库）

struct VehicleArrivalDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var arrival: VehicleArrival

    @State private var showStockIn = false

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Card {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text(arrival.plateNumber)
                                .font(.title3.bold())
                            Spacer()
                            if arrival.stockedIn {
                                Text("已入库")
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 4)
                                    .foregroundStyle(Theme.leafGreen)
                                    .background(Theme.leafGreen.opacity(0.14), in: Capsule())
                            }
                        }
                        row("到货日期", Fmt.day(arrival.date))
                        if !arrival.driverName.isEmpty { row("司机", arrival.driverName) }
                        if !arrival.driverPhone.isEmpty { row("司机电话", arrival.driverPhone) }
                        if !arrival.origin.isEmpty { row("来源地/供应商", arrival.origin) }
                        if !arrival.productName.isEmpty { row("装载商品", arrival.productName) }
                        row("装载数量", Fmt.jin(arrival.jin))
                        row("运费", Fmt.money(arrival.freight))
                        if !arrival.note.isEmpty { row("备注", arrival.note) }
                    }
                }

                if !arrival.stockedIn {
                    Button {
                        showStockIn = true
                    } label: {
                        Label("一键生成进货入库", systemImage: "arrow.down.circle.fill")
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
        .navigationTitle("到货详情")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showStockIn) {
            StockInView(arrival: arrival)
        }
    }

    private func row(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label).foregroundStyle(.secondary)
            Spacer()
            Text(value)
        }
        .font(.subheadline)
    }
}

/// 一键入库：选商品 + 填进价，生成进货记录并加库存
struct StockInView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @Query(sort: \Product.name) private var products: [Product]
    let arrival: VehicleArrival

    @State private var productID: UUID?
    @State private var priceText = ""
    @State private var isPaid = true
    @State private var errorMessage: String?

    private var selectedProduct: Product? {
        products.first { $0.id == productID }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("入库信息") {
                    Picker("商品", selection: $productID) {
                        Text("请选择商品").tag(UUID?.none)
                        ForEach(products) { product in
                            Text(product.name).tag(Optional(product.id))
                        }
                    }
                    HStack {
                        Text("入库数量")
                        Spacer()
                        Text(Fmt.jin(arrival.jin))
                            .foregroundStyle(.secondary)
                    }
                    NumberFieldRow(label: "进价", unit: "元/斤", text: $priceText)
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
            .navigationTitle("生成进货入库")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("入库") { save() }
                        .fontWeight(.bold)
                }
            }
            .onAppear {
                // 按到货记录的商品名自动匹配
                if productID == nil {
                    productID = products.first { $0.name == arrival.productName }?.id
                }
            }
        }
    }

    private func save() {
        guard let product = selectedProduct else {
            errorMessage = "请选择商品"
            return
        }
        guard let price = priceText.asDouble, price > 0 else {
            errorMessage = "请输入进价"
            return
        }

        let purchase = Purchase(date: arrival.date, productName: product.name, jin: arrival.jin,
                                unitPrice: price, supplier: arrival.origin,
                                note: "车辆 \(arrival.plateNumber) 到货入库")
        purchase.product = product
        product.stockJin += arrival.jin
        arrival.stockedIn = true
        arrival.product = product
        modelContext.insert(purchase)
        if isPaid {
            modelContext.insert(LedgerEntry(
                date: arrival.date, category: .purchasePayment,
                amount: arrival.jin * price,
                note: "\(product.name) \(Fmt.jin(arrival.jin)) 进货款",
                relatedName: arrival.origin, isAuto: true))
        }
        try? modelContext.save()
        dismiss()
    }
}

// MARK: - 登记到货

struct NewVehicleArrivalView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @Query(sort: \Vehicle.plateNumber) private var vehicles: [Vehicle]
    @Query(sort: \Product.name) private var products: [Product]

    @State private var vehicleID: UUID?
    @State private var plateNumber = ""
    @State private var driverName = ""
    @State private var driverPhone = ""
    @State private var origin = ""
    @State private var productID: UUID?
    @State private var jinText = ""
    @State private var freightText = ""
    @State private var date = Date()
    @State private var note = ""
    @State private var saveAsCommon = true
    @State private var errorMessage: String?

    private var selectedProduct: Product? {
        products.first { $0.id == productID }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("车辆") {
                    if !vehicles.isEmpty {
                        Picker("常用车辆", selection: $vehicleID) {
                            Text("手动填写").tag(UUID?.none)
                            ForEach(vehicles) { vehicle in
                                Text("\(vehicle.plateNumber) \(vehicle.driverName)")
                                    .tag(Optional(vehicle.id))
                            }
                        }
                    }
                    TextField("车牌号", text: $plateNumber)
                    TextField("司机姓名", text: $driverName)
                    TextField("司机电话", text: $driverPhone)
                        .keyboardType(.phonePad)
                    Toggle("保存为常用车辆", isOn: $saveAsCommon)
                }

                Section("到货") {
                    TextField("来源地 / 供应商", text: $origin)
                    Picker("装载商品", selection: $productID) {
                        Text("请选择商品").tag(UUID?.none)
                        ForEach(products) { product in
                            Text(product.name).tag(Optional(product.id))
                        }
                    }
                    NumberFieldRow(label: "装载数量", unit: "斤", text: $jinText)
                    NumberFieldRow(label: "运费", unit: "元", text: $freightText)
                    DatePicker("到货日期", selection: $date, displayedComponents: .date)
                    TextField("备注（选填）", text: $note)
                }

                Section {
                    Text("保存后可在到货详情里「一键生成进货入库」；运费会自动记入收支支出。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .foregroundStyle(Theme.danger)
                            .font(.footnote)
                    }
                }
            }
            .navigationTitle("登记到货车辆")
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
            .onChange(of: vehicleID) { _, newValue in
                if let vehicle = vehicles.first(where: { $0.id == newValue }) {
                    plateNumber = vehicle.plateNumber
                    driverName = vehicle.driverName
                    driverPhone = vehicle.driverPhone
                }
            }
        }
    }

    private func save() {
        let plate = plateNumber.trimmingCharacters(in: .whitespaces)
        guard !plate.isEmpty else {
            errorMessage = "请输入车牌号"
            return
        }
        let jin = jinText.asDouble ?? 0
        let freight = freightText.asDouble ?? 0

        let arrival = VehicleArrival(
            date: date, plateNumber: plate, driverName: driverName,
            driverPhone: driverPhone, origin: origin,
            productName: selectedProduct?.name ?? "", jin: jin,
            freight: freight, note: note)
        arrival.product = selectedProduct

        if let vehicle = vehicles.first(where: { $0.id == vehicleID }) {
            arrival.vehicle = vehicle
        } else if saveAsCommon {
            let vehicle = Vehicle(plateNumber: plate, driverName: driverName,
                                  driverPhone: driverPhone)
            modelContext.insert(vehicle)
            arrival.vehicle = vehicle
        }

        modelContext.insert(arrival)
        if freight > 0 {
            modelContext.insert(LedgerEntry(
                date: date, category: .freight, amount: freight,
                note: "\(plate) 运费", relatedName: plate, isAuto: true))
        }
        try? modelContext.save()
        dismiss()
    }
}

// MARK: - 常用车辆

struct CommonVehiclesView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Vehicle.plateNumber) private var vehicles: [Vehicle]

    @State private var plateNumber = ""
    @State private var driverName = ""
    @State private var driverPhone = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("添加常用车辆") {
                    TextField("车牌号", text: $plateNumber)
                    TextField("司机姓名", text: $driverName)
                    TextField("司机电话", text: $driverPhone)
                        .keyboardType(.phonePad)
                    Button("添加") {
                        let plate = plateNumber.trimmingCharacters(in: .whitespaces)
                        guard !plate.isEmpty else { return }
                        modelContext.insert(Vehicle(plateNumber: plate,
                                                    driverName: driverName,
                                                    driverPhone: driverPhone))
                        try? modelContext.save()
                        plateNumber = ""
                        driverName = ""
                        driverPhone = ""
                    }
                    .disabled(plateNumber.trimmingCharacters(in: .whitespaces).isEmpty)
                }

                Section("常用车辆") {
                    if vehicles.isEmpty {
                        Text("暂无常用车辆")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(vehicles) { vehicle in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(vehicle.plateNumber)
                                    .font(.subheadline.weight(.semibold))
                                if !vehicle.driverName.isEmpty {
                                    Text("\(vehicle.driverName) \(vehicle.driverPhone)")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                        .onDelete { offsets in
                            for index in offsets {
                                modelContext.delete(vehicles[index])
                            }
                            try? modelContext.save()
                        }
                    }
                }
            }
            .navigationTitle("常用车辆")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }
}
