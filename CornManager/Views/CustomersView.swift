import SwiftUI
import SwiftData

// MARK: - 客户列表

struct CustomersView: View {
    @Query(sort: \Customer.name) private var customers: [Customer]
    @State private var showNewCustomer = false

    var body: some View {
        NavigationStack {
            Group {
                if customers.isEmpty {
                    ContentUnavailableView("暂无客户", systemImage: "person.2",
                                           description: Text("点右上角 + 添加批发档口客户"))
                } else {
                    List(customers) { customer in
                        NavigationLink {
                            CustomerDetailView(customer: customer)
                        } label: {
                            customerRow(customer)
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .background(Theme.creamBackground)
            .navigationTitle("客户")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showNewCustomer = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                    }
                }
            }
            .sheet(isPresented: $showNewCustomer) { CustomerFormView() }
        }
    }

    private func customerRow(_ customer: Customer) -> some View {
        HStack(spacing: 12) {
            Text(String(customer.name.prefix(1)))
                .font(.headline)
                .foregroundStyle(.white)
                .frame(width: 42, height: 42)
                .background(Theme.headerGradient, in: Circle())
            VStack(alignment: .leading, spacing: 3) {
                Text(customer.name)
                    .font(.subheadline.weight(.semibold))
                if !customer.stall.isEmpty {
                    Text(customer.stall)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                if customer.debt > 0.005 {
                    Text(Fmt.money(customer.debt))
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Theme.danger)
                    Text("欠款")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                } else if customer.debt < -0.005 {
                    Text(Fmt.money(-customer.debt))
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Theme.leafGreen)
                    Text("预存")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                } else {
                    Text("无欠款")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - 客户详情（往来记录）

struct CustomerDetailView: View {
    @Bindable var customer: Customer
    @State private var showEdit = false
    @State private var showRepayment = false

    private var sortedOrders: [SalesOrder] {
        customer.orders.sorted { $0.date > $1.date }
    }
    private var sortedRepayments: [Repayment] {
        customer.repayments.sorted { $0.date > $1.date }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Card {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text(customer.name)
                                .font(.title3.bold())
                            Spacer()
                            Button("编辑") { showEdit = true }
                                .font(.subheadline)
                        }
                        if !customer.contact.isEmpty {
                            infoRow("联系人", customer.contact)
                        }
                        if !customer.phone.isEmpty {
                            infoRow("电话", customer.phone)
                        }
                        if !customer.stall.isEmpty {
                            infoRow("档口", customer.stall)
                        }
                        if !customer.note.isEmpty {
                            infoRow("备注", customer.note)
                        }
                        Divider()
                        HStack {
                            Text(customer.debt < -0.005 ? "预存余额" : "欠款余额")
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text(Fmt.money(abs(customer.debt)))
                                .font(.title3.bold())
                                .foregroundStyle(customer.debt > 0.005 ? Theme.danger : Theme.leafGreen)
                        }
                    }
                }

                Button {
                    showRepayment = true
                } label: {
                    Label("登记收款", systemImage: "banknote.fill")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
                        .background(Theme.cornGradient, in: RoundedRectangle(cornerRadius: 16))
                }
                .buttonStyle(.plain)

                Card {
                    VStack(alignment: .leading, spacing: 12) {
                        Label("订单记录", systemImage: "doc.text.fill")
                            .font(.headline)
                            .foregroundStyle(Theme.deepGreen)
                        if sortedOrders.isEmpty {
                            Text("暂无订单")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        } else {
                            ForEach(sortedOrders) { order in
                                NavigationLink {
                                    OrderDetailView(order: order)
                                } label: {
                                    OrderRow(order: order)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                Card {
                    VStack(alignment: .leading, spacing: 12) {
                        Label("还款记录", systemImage: "arrow.uturn.backward.circle.fill")
                            .font(.headline)
                            .foregroundStyle(Theme.deepGreen)
                        if sortedRepayments.isEmpty {
                            Text("暂无还款记录")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        } else {
                            ForEach(sortedRepayments) { repayment in
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(Fmt.day(repayment.date))
                                            .font(.subheadline)
                                        if !repayment.note.isEmpty {
                                            Text(repayment.note)
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                    }
                                    Spacer()
                                    Text("+\(Fmt.money(repayment.amount))")
                                        .font(.subheadline.weight(.bold))
                                        .foregroundStyle(Theme.leafGreen)
                                }
                                .padding(.vertical, 2)
                            }
                        }
                    }
                }
            }
            .padding(16)
        }
        .background(Theme.creamBackground)
        .navigationTitle("客户详情")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showEdit) { CustomerFormView(customer: customer) }
        .sheet(isPresented: $showRepayment) { NewRepaymentView(preselectedCustomer: customer) }
    }

    private func infoRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label).foregroundStyle(.secondary)
            Spacer()
            Text(value)
        }
        .font(.subheadline)
    }
}

// MARK: - 新增 / 编辑客户

struct CustomerFormView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    var customer: Customer?

    @State private var name = ""
    @State private var contact = ""
    @State private var phone = ""
    @State private var stall = ""
    @State private var note = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("客户信息") {
                    TextField("客户名称（如：老王蔬菜批发）", text: $name)
                    TextField("联系人", text: $contact)
                    TextField("电话", text: $phone)
                        .keyboardType(.phonePad)
                    TextField("地址 / 档口号", text: $stall)
                    TextField("备注", text: $note)
                }
            }
            .navigationTitle(customer == nil ? "新增客户" : "编辑客户")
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
                if let customer {
                    name = customer.name
                    contact = customer.contact
                    phone = customer.phone
                    stall = customer.stall
                    note = customer.note
                }
            }
        }
    }

    private func save() {
        if let customer {
            customer.name = name
            customer.contact = contact
            customer.phone = phone
            customer.stall = stall
            customer.note = note
        } else {
            modelContext.insert(Customer(name: name, contact: contact, phone: phone,
                                         stall: stall, note: note))
        }
        try? modelContext.save()
        dismiss()
    }
}

// MARK: - 登记收款 / 还款

struct NewRepaymentView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @Query(sort: \Customer.name) private var customers: [Customer]

    var preselectedCustomer: Customer?

    @State private var customerID: UUID?
    @State private var amountText = ""
    @State private var date = Date()
    @State private var note = ""
    @State private var errorMessage: String?

    private var selectedCustomer: Customer? {
        customers.first { $0.id == customerID }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("收款信息") {
                    Picker("客户", selection: $customerID) {
                        Text("请选择客户").tag(UUID?.none)
                        ForEach(customers) { customer in
                            Text(customer.name).tag(Optional(customer.id))
                        }
                    }
                    if let customer = selectedCustomer {
                        HStack {
                            Text("当前欠款")
                            Spacer()
                            Text(Fmt.money(max(customer.debt, 0)))
                                .foregroundStyle(customer.debt > 0.005 ? Theme.danger : .secondary)
                                .fontWeight(.semibold)
                        }
                    }
                    NumberFieldRow(label: "收款金额", unit: "元", text: $amountText)
                    DatePicker("日期", selection: $date, displayedComponents: .date)
                    TextField("备注（选填，如：微信转账）", text: $note)
                }

                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .foregroundStyle(Theme.danger)
                            .font(.footnote)
                    }
                }
            }
            .navigationTitle("登记收款")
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
            .onAppear {
                if customerID == nil {
                    customerID = preselectedCustomer?.id
                }
            }
        }
    }

    private func save() {
        guard let customer = selectedCustomer else {
            errorMessage = "请选择客户"
            return
        }
        guard let amount = amountText.asDouble, amount > 0 else {
            errorMessage = "请输入收款金额"
            return
        }

        // 按订单日期从早到晚冲抵未结清订单，剩余部分记为预存
        var remaining = amount
        let unsettled = customer.orders
            .filter { !$0.isSettled }
            .sorted { $0.date < $1.date }
        for order in unsettled {
            if remaining <= 0 { break }
            let pay = min(remaining, order.unpaidAmount)
            order.paidAmount += pay
            remaining -= pay
        }

        let repayment = Repayment(date: date, amount: amount,
                                  unallocatedAmount: remaining, note: note)
        repayment.customer = customer
        modelContext.insert(repayment)
        // 还款自动记入收支收入
        modelContext.insert(LedgerEntry(
            date: date, category: .salesReceipt, amount: amount,
            note: note.isEmpty ? "客户还款" : note,
            relatedName: customer.name, isAuto: true))
        try? modelContext.save()
        dismiss()
    }
}

// MARK: - 全部还款记录

struct RepaymentsView: View {
    @Query(sort: \Repayment.date, order: .reverse) private var repayments: [Repayment]
    @State private var showNew = false

    var body: some View {
        Group {
            if repayments.isEmpty {
                ContentUnavailableView("暂无收款记录", systemImage: "banknote",
                                       description: Text("点右上角 + 登记收款"))
            } else {
                List(repayments) { repayment in
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(repayment.customer?.name ?? "已删除客户")
                                .font(.subheadline.weight(.semibold))
                            Text("\(Fmt.day(repayment.date))\(repayment.note.isEmpty ? "" : " · \(repayment.note)")")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text("+\(Fmt.money(repayment.amount))")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(Theme.leafGreen)
                    }
                    .padding(.vertical, 4)
                }
                .listStyle(.plain)
            }
        }
        .background(Theme.creamBackground)
        .navigationTitle("收款记录")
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
        .sheet(isPresented: $showNew) { NewRepaymentView() }
    }
}
