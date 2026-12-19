import SwiftUI
import SwiftData

struct MoreView: View {
    var body: some View {
        NavigationStack {
            List {
                Section("业务") {
                    NavigationLink {
                        ProductsView()
                    } label: {
                        Label("商品管理", systemImage: "shippingbox.fill")
                    }
                    NavigationLink {
                        PurchasesView()
                    } label: {
                        Label("进货记录", systemImage: "arrow.down.circle.fill")
                    }
                    NavigationLink {
                        VehiclesView()
                    } label: {
                        Label("车辆到货", systemImage: "truck.box.fill")
                    }
                    NavigationLink {
                        LossesView()
                    } label: {
                        Label("损耗记录", systemImage: "trash.fill")
                    }
                }

                Section("财务") {
                    NavigationLink {
                        LedgerView()
                    } label: {
                        Label("收支账本", systemImage: "banknote.fill")
                    }
                    NavigationLink {
                        RepaymentsView()
                    } label: {
                        Label("收款记录", systemImage: "arrow.uturn.backward.circle.fill")
                    }
                }

                Section("系统") {
                    NavigationLink {
                        SettingsView()
                    } label: {
                        Label("设置", systemImage: "gearshape.fill")
                    }
                }
            }
            .navigationTitle("更多")
        }
    }
}

// MARK: - 设置

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @AppStorage("companyName") private var companyName = "鲜食玉米批发"

    @State private var showClearConfirm = false
    @State private var cleared = false

    var body: some View {
        Form {
            Section("公司信息") {
                TextField("公司名称（显示在首页）", text: $companyName)
            }

            Section("数据") {
                Button(role: .destructive) {
                    showClearConfirm = true
                } label: {
                    Label("清空示例数据", systemImage: "trash")
                }
                if cleared {
                    Text("示例数据已清空")
                        .font(.footnote)
                        .foregroundStyle(Theme.leafGreen)
                }
                Text("只删除首次启动预置的示例商品、客户和订单，你自己录入的数据不受影响。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Section("关于") {
                HStack {
                    Text("应用")
                    Spacer()
                    Text("玉米管家 CornManager")
                        .foregroundStyle(.secondary)
                }
                HStack {
                    Text("版本")
                    Spacer()
                    Text("1.0")
                        .foregroundStyle(.secondary)
                }
                Text("鲜食玉米批发自用版：开单、赊账、进货、车辆、收支，数据只存在本机。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("设置")
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("确定清空全部示例数据吗？", isPresented: $showClearConfirm,
                            titleVisibility: .visible) {
            Button("清空示例数据", role: .destructive) {
                SeedData.clearSampleData(context: modelContext)
                cleared = true
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("示例商品、客户、订单、车辆和收支记录将被删除，自己录入的数据保留。")
        }
    }
}
