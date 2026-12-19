import Foundation
import SwiftData

/// 首次启动预置示例数据，方便看效果。可在「设置」里一键清空。
enum SeedData {
    private static let seededKey = "hasSeededSampleData"

    static func seedIfNeeded(context: ModelContext) {
        let defaults = UserDefaults.standard
        guard !defaults.bool(forKey: seededKey) else { return }
        defaults.set(true, forKey: seededKey)

        // 已有真实数据则不预置
        let existing = (try? context.fetchCount(FetchDescriptor<Product>())) ?? 0
        guard existing == 0 else { return }

        let premium = Product(name: "精品甜玉米", defaultPrice: 2.8, stockJin: 3200, note: "示例", isSample: true)
        let regular = Product(name: "普通鲜玉米", defaultPrice: 1.9, stockJin: 5600, note: "示例", isSample: true)
        let nuo = Product(name: "糯玉米", defaultPrice: 2.4, stockJin: 1500, note: "示例", isSample: true)
        context.insert(premium)
        context.insert(regular)
        context.insert(nuo)

        let c1 = Customer(name: "老王蔬菜批发", contact: "王老板", stall: "批发市场 A区 12号档口", note: "示例客户", isSample: true)
        let c2 = Customer(name: "兴隆农产品行", contact: "李姐", stall: "批发市场 B区 5号档口", note: "示例客户", isSample: true)
        let c3 = Customer(name: "惠民生鲜配送", contact: "张经理", stall: "批发市场 C区 21号档口", note: "示例客户", isSample: true)
        context.insert(c1)
        context.insert(c2)
        context.insert(c3)

        let cal = Calendar.current
        func daysAgo(_ n: Int, hour: Int = 6) -> Date {
            let d = cal.date(byAdding: .day, value: -n, to: Date()) ?? Date()
            return cal.date(bySettingHour: hour, minute: 30, second: 0, of: d) ?? d
        }

        func addOrder(_ customer: Customer, _ product: Product, jin: Double, price: Double,
                      paidRatio: Double, type: PaymentType, daysAgo n: Int) {
            let order = SalesOrder(date: daysAgo(n), productName: product.name, jin: jin,
                                   unitPrice: price, paidAmount: jin * price * paidRatio,
                                   paymentType: type, isSample: true)
            order.customer = customer
            order.product = product
            context.insert(order)
        }

        addOrder(c1, premium, jin: 800, price: 2.8, paidRatio: 0, type: .credit, daysAgo: 2)
        addOrder(c2, regular, jin: 1200, price: 1.9, paidRatio: 1, type: .cash, daysAgo: 1)
        addOrder(c3, nuo, jin: 500, price: 2.4, paidRatio: 0.5, type: .partial, daysAgo: 1)
        addOrder(c1, regular, jin: 600, price: 1.9, paidRatio: 1, type: .cash, daysAgo: 0)
        addOrder(c2, premium, jin: 450, price: 2.8, paidRatio: 0, type: .credit, daysAgo: 0)

        let purchase = Purchase(date: daysAgo(3), productName: regular.name, jin: 8000,
                                unitPrice: 1.1, supplier: "示例种植基地", isSample: true)
        purchase.product = regular
        context.insert(purchase)

        // 示例车辆与到货
        let vehicle = Vehicle(plateNumber: "云A·88888", driverName: "示例司机", isSample: true)
        context.insert(vehicle)
        let arrival = VehicleArrival(date: daysAgo(0, hour: 5), plateNumber: vehicle.plateNumber,
                                     driverName: vehicle.driverName, origin: "示例种植基地",
                                     productName: regular.name, jin: 8000, freight: 600,
                                     stockedIn: true, isSample: true)
        arrival.vehicle = vehicle
        arrival.product = regular
        context.insert(arrival)

        // 示例收支（与示例订单的现结/部分付款、进货、运费对应）
        context.insert(LedgerEntry(date: daysAgo(1), category: .salesReceipt,
                                   amount: 1200 * 1.9, note: "普通鲜玉米开单收款",
                                   relatedName: c2.name, isAuto: true, isSample: true))
        context.insert(LedgerEntry(date: daysAgo(1), category: .salesReceipt,
                                   amount: 500 * 2.4 * 0.5, note: "糯玉米开单收款",
                                   relatedName: c3.name, isAuto: true, isSample: true))
        context.insert(LedgerEntry(date: daysAgo(0), category: .salesReceipt,
                                   amount: 600 * 1.9, note: "普通鲜玉米开单收款",
                                   relatedName: c1.name, isAuto: true, isSample: true))
        context.insert(LedgerEntry(date: daysAgo(3), category: .purchasePayment,
                                   amount: 8000 * 1.1, note: "普通鲜玉米进货款",
                                   relatedName: "示例种植基地", isAuto: true, isSample: true))
        context.insert(LedgerEntry(date: daysAgo(0, hour: 5), category: .freight,
                                   amount: 600, note: "云A·88888 运费",
                                   relatedName: "云A·88888", isAuto: true, isSample: true))
        context.insert(LedgerEntry(date: daysAgo(0, hour: 8), category: .labor,
                                   amount: 300, note: "示例：装卸人工", isSample: true))

        try? context.save()
    }

    /// 清空全部示例数据（真实数据不受影响）
    static func clearSampleData(context: ModelContext) {
        if let orders = try? context.fetch(FetchDescriptor<SalesOrder>()) {
            orders.filter(\.isSample).forEach { context.delete($0) }
        }
        if let repayments = try? context.fetch(FetchDescriptor<Repayment>()) {
            repayments.filter(\.isSample).forEach { context.delete($0) }
        }
        if let purchases = try? context.fetch(FetchDescriptor<Purchase>()) {
            purchases.filter(\.isSample).forEach { context.delete($0) }
        }
        if let losses = try? context.fetch(FetchDescriptor<LossRecord>()) {
            losses.filter(\.isSample).forEach { context.delete($0) }
        }
        if let customers = try? context.fetch(FetchDescriptor<Customer>()) {
            customers.filter(\.isSample).forEach { context.delete($0) }
        }
        if let entries = try? context.fetch(FetchDescriptor<LedgerEntry>()) {
            entries.filter(\.isSample).forEach { context.delete($0) }
        }
        if let arrivals = try? context.fetch(FetchDescriptor<VehicleArrival>()) {
            arrivals.filter(\.isSample).forEach { context.delete($0) }
        }
        if let vehicles = try? context.fetch(FetchDescriptor<Vehicle>()) {
            vehicles.filter(\.isSample).forEach { context.delete($0) }
        }
        if let products = try? context.fetch(FetchDescriptor<Product>()) {
            products.filter(\.isSample).forEach { context.delete($0) }
        }
        try? context.save()
    }
}
