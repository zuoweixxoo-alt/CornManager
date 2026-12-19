import SwiftUI
import SwiftData
import Charts

// MARK: - 收支账本

struct LedgerView: View {
    @Query(sort: \LedgerEntry.date, order: .reverse) private var entries: [LedgerEntry]
    @State private var showNew = false
    @State private var monthOffset = 0

    private var selectedMonth: Date {
        Calendar.current.date(byAdding: .month, value: monthOffset, to: Date()) ?? Date()
    }

    private func entries(inMonthOf date: Date) -> [LedgerEntry] {
        let cal = Calendar.current
        return entries.filter { cal.isDate($0.date, equalTo: date, toGranularity: .month) }
    }

    private var monthEntries: [LedgerEntry] { entries(inMonthOf: selectedMonth) }
    private var monthIncome: Double {
        monthEntries.filter { $0.kind == .income }.reduce(0) { $0 + $1.amount }
    }
    private var monthExpense: Double {
        monthEntries.filter { $0.kind == .expense }.reduce(0) { $0 + $1.amount }
    }

    private var todayEntries: [LedgerEntry] {
        entries.filter { Calendar.current.isDateInToday($0.date) }
    }
    private var todayIncome: Double {
        todayEntries.filter { $0.kind == .income }.reduce(0) { $0 + $1.amount }
    }
    private var todayExpense: Double {
        todayEntries.filter { $0.kind == .expense }.reduce(0) { $0 + $1.amount }
    }

    private struct CategorySum: Identifiable {
        let id = UUID()
        let category: String
        let amount: Double
    }

    private var expenseByCategory: [CategorySum] {
        let grouped = Dictionary(grouping: monthEntries.filter { $0.kind == .expense },
                                 by: { $0.categoryRaw })
        return grouped
            .map { CategorySum(category: $0.key, amount: $0.value.reduce(0) { $0 + $1.amount }) }
            .sorted { $0.amount > $1.amount }
    }

    private var monthTitle: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "yyyy年M月"
        return f.string(from: selectedMonth)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                monthPicker
                summaryCard
                if !expenseByCategory.isEmpty {
                    categoryChart
                }
                entriesList
            }
            .padding(16)
        }
        .background(Theme.creamBackground)
        .navigationTitle("收支账本")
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
        .sheet(isPresented: $showNew) { NewLedgerEntryView() }
    }

    private var monthPicker: some View {
        HStack {
            Button {
                monthOffset -= 1
            } label: {
                Image(systemName: "chevron.left.circle.fill")
                    .font(.title3)
            }
            Spacer()
            Text(monthTitle)
                .font(.headline)
            Spacer()
            Button {
                monthOffset += 1
            } label: {
                Image(systemName: "chevron.right.circle.fill")
                    .font(.title3)
            }
            .disabled(monthOffset >= 0)
        }
        .foregroundStyle(Theme.deepGreen)
    }

    private var summaryCard: some View {
        Card {
            VStack(spacing: 14) {
                HStack {
                    summaryItem("本月收入", monthIncome, Theme.leafGreen)
                    summaryItem("本月支出", monthExpense, Theme.danger)
                    summaryItem("本月净额", monthIncome - monthExpense,
                                monthIncome - monthExpense >= 0 ? Theme.cornOrange : Theme.danger)
                }
                Divider()
                HStack {
                    Text("今日：收入 \(Fmt.money(todayIncome)) · 支出 \(Fmt.money(todayExpense)) · 净额 \(Fmt.money(todayIncome - todayExpense))")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    Spacer()
                }
            }
        }
    }

    private func summaryItem(_ title: String, _ amount: Double, _ color: Color) -> some View {
        VStack(spacing: 4) {
            Text(Fmt.money(amount))
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    private var categoryChart: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                Label("本月支出分类", systemImage: "chart.pie.fill")
                    .font(.headline)
                    .foregroundStyle(Theme.deepGreen)
                Chart(expenseByCategory) { item in
                    BarMark(
                        x: .value("金额", item.amount),
                        y: .value("类别", item.category)
                    )
                    .foregroundStyle(Theme.cornGradient)
                    .cornerRadius(6)
                    .annotation(position: .trailing) {
                        Text(Fmt.money(item.amount))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(height: CGFloat(max(expenseByCategory.count, 1)) * 42 + 20)
                .chartXAxis(.hidden)
            }
        }
    }

    private var entriesList: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                Label("流水明细", systemImage: "list.bullet.rectangle.fill")
                    .font(.headline)
                    .foregroundStyle(Theme.deepGreen)
                if monthEntries.isEmpty {
                    Text("本月暂无收支记录")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(monthEntries) { entry in
                        HStack(spacing: 12) {
                            Image(systemName: entry.kind == .income
                                  ? "arrow.down.circle.fill" : "arrow.up.circle.fill")
                                .foregroundStyle(entry.kind == .income ? Theme.leafGreen : Theme.danger)
                                .font(.title3)
                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 6) {
                                    Text(entry.categoryRaw)
                                        .font(.subheadline.weight(.semibold))
                                    if entry.isAuto {
                                        Text("自动")
                                            .font(.caption2)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 1)
                                            .foregroundStyle(.secondary)
                                            .background(Color.gray.opacity(0.12), in: Capsule())
                                    }
                                }
                                Text(detailText(entry))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text("\(entry.kind == .income ? "+" : "-")\(Fmt.money(entry.amount))")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(entry.kind == .income ? Theme.leafGreen : Theme.danger)
                        }
                        .padding(.vertical, 3)
                    }
                }
            }
        }
    }

    private func detailText(_ entry: LedgerEntry) -> String {
        var parts = [Fmt.day(entry.date)]
        if !entry.relatedName.isEmpty { parts.append(entry.relatedName) }
        if !entry.note.isEmpty { parts.append(entry.note) }
        return parts.joined(separator: " · ")
    }
}

// MARK: - 手动登记收支

struct NewLedgerEntryView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var kind: LedgerKind = .expense
    @State private var category: LedgerCategory = .labor
    @State private var amountText = ""
    @State private var date = Date()
    @State private var relatedName = ""
    @State private var note = ""
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("收支信息") {
                    Picker("类型", selection: $kind) {
                        ForEach(LedgerKind.allCases) { k in
                            Text(k.rawValue).tag(k)
                        }
                    }
                    .pickerStyle(.segmented)

                    Picker("类别", selection: $category) {
                        ForEach(LedgerCategory.categories(for: kind)) { c in
                            Text(c.rawValue).tag(c)
                        }
                    }

                    NumberFieldRow(label: "金额", unit: "元", text: $amountText)
                    DatePicker("日期", selection: $date, displayedComponents: .date)
                    TextField("关联对象（客户/供应商/车牌，选填）", text: $relatedName)
                    TextField("备注（选填）", text: $note)
                }

                Section {
                    Text("开单收款、客户还款、进货付款、车辆运费会自动记账，这里只需登记人工、摊位费等其他收支，避免重复。")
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
            .navigationTitle("登记收支")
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
            .onChange(of: kind) { _, newKind in
                category = LedgerCategory.categories(for: newKind).first ?? .otherExpense
            }
        }
    }

    private func save() {
        guard let amount = amountText.asDouble, amount > 0 else {
            errorMessage = "请输入金额"
            return
        }
        modelContext.insert(LedgerEntry(date: date, category: category, amount: amount,
                                        note: note, relatedName: relatedName))
        try? modelContext.save()
        dismiss()
    }
}
