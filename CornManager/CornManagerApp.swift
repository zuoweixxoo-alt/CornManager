import SwiftUI
import SwiftData

@main
struct CornManagerApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: [
            Product.self,
            Customer.self,
            SalesOrder.self,
            Purchase.self,
            Repayment.self,
            LossRecord.self,
            Vehicle.self,
            VehicleArrival.self,
            LedgerEntry.self
        ])
    }
}

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext

    var body: some View {
        TabView {
            DashboardView()
                .tabItem { Label("首页", systemImage: "house.fill") }

            OrdersView()
                .tabItem { Label("订单", systemImage: "doc.text.fill") }

            CustomersView()
                .tabItem { Label("客户", systemImage: "person.2.fill") }

            ReportsView()
                .tabItem { Label("报表", systemImage: "chart.bar.fill") }

            MoreView()
                .tabItem { Label("更多", systemImage: "square.grid.2x2.fill") }
        }
        .tint(Theme.deepGreen)
        .task {
            SeedData.seedIfNeeded(context: modelContext)
        }
    }
}
