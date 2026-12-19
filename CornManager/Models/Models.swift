import Foundation
import SwiftData

// MARK: - 商品（玉米规格）

@Model
final class Product {
    @Attribute(.unique) var id: UUID
    var name: String
    /// 默认售价（元/斤）
    var defaultPrice: Double
    /// 当前库存（斤）
    var stockJin: Double
    var note: String
    var createdAt: Date
    /// 是否为首次启动的示例数据（方便一键清空）
    var isSample: Bool

    @Relationship(deleteRule: .nullify, inverse: \SalesOrder.product)
    var orders: [SalesOrder] = []

    @Relationship(deleteRule: .nullify, inverse: \Purchase.product)
    var purchases: [Purchase] = []

    @Relationship(deleteRule: .nullify, inverse: \LossRecord.product)
    var losses: [LossRecord] = []

    @Relationship(deleteRule: .nullify, inverse: \VehicleArrival.product)
    var arrivals: [VehicleArrival] = []

    init(name: String, defaultPrice: Double, stockJin: Double = 0, note: String = "", isSample: Bool = false) {
        self.id = UUID()
        self.name = name
        self.defaultPrice = defaultPrice
        self.stockJin = stockJin
        self.note = note
        self.createdAt = Date()
        self.isSample = isSample
    }
}

// MARK: - 客户（批发档口）

@Model
final class Customer {
    @Attribute(.unique) var id: UUID
    var name: String
    var contact: String
    var phone: String
    /// 地址 / 档口号
    var stall: String
    var note: String
    var createdAt: Date
    var isSample: Bool

    @Relationship(deleteRule: .nullify, inverse: \SalesOrder.customer)
    var orders: [SalesOrder] = []

    @Relationship(deleteRule: .nullify, inverse: \Repayment.customer)
    var repayments: [Repayment] = []

    init(name: String, contact: String = "", phone: String = "", stall: String = "", note: String = "", isSample: Bool = false) {
        self.id = UUID()
        self.name = name
        self.contact = contact
        self.phone = phone
        self.stall = stall
        self.note = note
        self.createdAt = Date()
        self.isSample = isSample
    }

    /// 欠款余额：未结清订单金额 - 未冲抵的预付款。负数表示客户有预存。
    var debt: Double {
        let unpaid = orders.reduce(0) { $0 + max($1.totalAmount - $1.paidAmount, 0) }
        let prepaid = repayments.reduce(0) { $0 + $1.unallocatedAmount }
        return unpaid - prepaid
    }
}

// MARK: - 销售订单

enum PaymentType: String, CaseIterable, Identifiable {
    case cash = "现结"
    case credit = "赊账"
    case partial = "部分付款"
    var id: String { rawValue }
}

@Model
final class SalesOrder {
    @Attribute(.unique) var id: UUID
    var date: Date
    /// 商品名快照（商品改名/删除后订单仍可读）
    var productName: String
    var jin: Double
    var unitPrice: Double
    var totalAmount: Double
    /// 已付金额（含后续还款冲抵）
    var paidAmount: Double
    var paymentTypeRaw: String
    var note: String
    var isSample: Bool

    var customer: Customer?
    var product: Product?

    init(date: Date = Date(), productName: String, jin: Double, unitPrice: Double,
         paidAmount: Double, paymentType: PaymentType, note: String = "", isSample: Bool = false) {
        self.id = UUID()
        self.date = date
        self.productName = productName
        self.jin = jin
        self.unitPrice = unitPrice
        self.totalAmount = jin * unitPrice
        self.paidAmount = paidAmount
        self.paymentTypeRaw = paymentType.rawValue
        self.note = note
        self.isSample = isSample
    }

    var paymentType: PaymentType { PaymentType(rawValue: paymentTypeRaw) ?? .cash }
    var unpaidAmount: Double { max(totalAmount - paidAmount, 0) }
    var isSettled: Bool { unpaidAmount < 0.005 }
    var statusText: String { isSettled ? "已结清" : "未结清" }
}

// MARK: - 进货

@Model
final class Purchase {
    @Attribute(.unique) var id: UUID
    var date: Date
    var productName: String
    var jin: Double
    /// 进价（元/斤）
    var unitPrice: Double
    var supplier: String
    var note: String
    var isSample: Bool

    var product: Product?

    init(date: Date = Date(), productName: String, jin: Double, unitPrice: Double,
         supplier: String = "", note: String = "", isSample: Bool = false) {
        self.id = UUID()
        self.date = date
        self.productName = productName
        self.jin = jin
        self.unitPrice = unitPrice
        self.supplier = supplier
        self.note = note
        self.isSample = isSample
    }

    var totalAmount: Double { jin * unitPrice }
}

// MARK: - 收款 / 还款

@Model
final class Repayment {
    @Attribute(.unique) var id: UUID
    var date: Date
    var amount: Double
    /// 还款中未能冲抵任何订单的部分（客户预存）
    var unallocatedAmount: Double
    var note: String
    var isSample: Bool

    var customer: Customer?

    init(date: Date = Date(), amount: Double, unallocatedAmount: Double = 0, note: String = "", isSample: Bool = false) {
        self.id = UUID()
        self.date = date
        self.amount = amount
        self.unallocatedAmount = unallocatedAmount
        self.note = note
        self.isSample = isSample
    }
}

// MARK: - 损耗

@Model
final class LossRecord {
    @Attribute(.unique) var id: UUID
    var date: Date
    var productName: String
    var jin: Double
    var reason: String
    var isSample: Bool

    var product: Product?

    init(date: Date = Date(), productName: String, jin: Double, reason: String = "", isSample: Bool = false) {
        self.id = UUID()
        self.date = date
        self.productName = productName
        self.jin = jin
        self.reason = reason
        self.isSample = isSample
    }
}

// MARK: - 常用车辆

@Model
final class Vehicle {
    @Attribute(.unique) var id: UUID
    var plateNumber: String
    var driverName: String
    var driverPhone: String
    var note: String
    var isSample: Bool

    @Relationship(deleteRule: .nullify, inverse: \VehicleArrival.vehicle)
    var arrivals: [VehicleArrival] = []

    init(plateNumber: String, driverName: String = "", driverPhone: String = "",
         note: String = "", isSample: Bool = false) {
        self.id = UUID()
        self.plateNumber = plateNumber
        self.driverName = driverName
        self.driverPhone = driverPhone
        self.note = note
        self.isSample = isSample
    }
}

// MARK: - 车辆到货记录

@Model
final class VehicleArrival {
    @Attribute(.unique) var id: UUID
    var date: Date
    var plateNumber: String
    var driverName: String
    var driverPhone: String
    /// 来源地 / 供应商
    var origin: String
    var productName: String
    var jin: Double
    /// 运费（元）
    var freight: Double
    var note: String
    /// 是否已一键生成进货入库
    var stockedIn: Bool
    var isSample: Bool

    var vehicle: Vehicle?
    var product: Product?

    init(date: Date = Date(), plateNumber: String, driverName: String = "", driverPhone: String = "",
         origin: String = "", productName: String = "", jin: Double = 0, freight: Double = 0,
         note: String = "", stockedIn: Bool = false, isSample: Bool = false) {
        self.id = UUID()
        self.date = date
        self.plateNumber = plateNumber
        self.driverName = driverName
        self.driverPhone = driverPhone
        self.origin = origin
        self.productName = productName
        self.jin = jin
        self.freight = freight
        self.note = note
        self.stockedIn = stockedIn
        self.isSample = isSample
    }
}

// MARK: - 收支账本

enum LedgerKind: String, CaseIterable, Identifiable {
    case income = "收入"
    case expense = "支出"
    var id: String { rawValue }
}

enum LedgerCategory: String, CaseIterable, Identifiable {
    case salesReceipt = "销售收款"
    case otherIncome = "其他收入"
    case purchasePayment = "进货款"
    case freight = "运费"
    case labor = "人工"
    case stallFee = "摊位费"
    case utilities = "水电"
    case packaging = "包装"
    case otherExpense = "其他支出"

    var id: String { rawValue }

    var kind: LedgerKind {
        switch self {
        case .salesReceipt, .otherIncome: return .income
        default: return .expense
        }
    }

    static func categories(for kind: LedgerKind) -> [LedgerCategory] {
        allCases.filter { $0.kind == kind }
    }
}

@Model
final class LedgerEntry {
    @Attribute(.unique) var id: UUID
    var date: Date
    var kindRaw: String
    var categoryRaw: String
    var amount: Double
    var note: String
    /// 关联对象（客户 / 供应商 / 车牌等，文本记录）
    var relatedName: String
    /// 是否由开单/还款/进货等动作自动生成
    var isAuto: Bool
    var isSample: Bool

    init(date: Date = Date(), category: LedgerCategory, amount: Double,
         note: String = "", relatedName: String = "", isAuto: Bool = false, isSample: Bool = false) {
        self.id = UUID()
        self.date = date
        self.kindRaw = category.kind.rawValue
        self.categoryRaw = category.rawValue
        self.amount = amount
        self.note = note
        self.relatedName = relatedName
        self.isAuto = isAuto
        self.isSample = isSample
    }

    var kind: LedgerKind { LedgerKind(rawValue: kindRaw) ?? .income }
    var category: LedgerCategory { LedgerCategory(rawValue: categoryRaw) ?? .otherIncome }
    /// 带符号金额：收入为正、支出为负
    var signedAmount: Double { kind == .income ? amount : -amount }
}
