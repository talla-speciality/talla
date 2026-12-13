import SwiftUI

private struct AdminHealthCheck: Identifiable {
    let id: String
    let name: String
    let detail: String
    let endpoint: String
    var state: State = .checking
    var latency: Int?

    enum State {
        case checking, healthy, failed(String)
    }
}

/// A single native view for checking the live surfaces managed by Talla Admin.
/// It intentionally uses the same authenticated endpoints as the editor screens,
/// so a green result means the control is reachable from the native app.
struct AdminControlCenterView: View {
    @EnvironmentObject private var session: AdminSession
    @State private var checks: [AdminHealthCheck] = Self.defaultChecks
    @State private var loading = false
    @State private var lastRun: Date?
    @State private var error: String?

    private static let defaultChecks: [AdminHealthCheck] = [
        .init(id: "settings", name: "Live controls", detail: "Payments, delivery, loyalty, subscriptions", endpoint: "/admin/api/app-settings"),
        .init(id: "home", name: "Home experience", detail: "Hero content and featured products", endpoint: "/admin/api/home/signature-roasts"),
        .init(id: "catalog", name: "Product catalog", detail: "Products, pricing, and inventory", endpoint: "/admin/api/products?limit=1"),
        .init(id: "orders", name: "Orders", detail: "Fulfilment queue and order actions", endpoint: "/admin/api/orders"),
        .init(id: "customers", name: "Customers", detail: "Profiles, loyalty, vouchers, and support", endpoint: "/admin/api/customers"),
        .init(id: "passport", name: "Coffee Passport", detail: "Origins, guides, and completion rewards", endpoint: "/admin/api/passport-settings"),
        .init(id: "education", name: "Coffee Education", detail: "Lessons and quiz content", endpoint: "/admin/api/education-content"),
        .init(id: "community", name: "Community moderation", detail: "Recipes, social coffee, and reviews", endpoint: "/admin/api/community-recipes"),
        .init(id: "analytics", name: "Analytics", detail: "Sales, loyalty, and customer signals", endpoint: "/admin/api/analytics/summary?days=30"),
        .init(id: "operations", name: "Operations", detail: "Errors, rate limits, and service health", endpoint: "/admin/api/ops/summary"),
        .init(id: "security", name: "Admin security", detail: "Admin users, roles, and sessions", endpoint: "/admin/api/security")
    ]

    private var healthyCount: Int { checks.filter { if case .healthy = $0.state { return true }; return false }.count }
    private var failedChecks: [AdminHealthCheck] { checks.filter { if case .failed = $0.state { return true }; return false } }

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 10) {
                    Label("Native control center", systemImage: "checkmark.shield.fill")
                        .font(.title3.bold())
                        .foregroundStyle(TallaAdminStyle.espresso)
                    Text("Run one check across every live area managed by this app. Use the Admin workspace to edit any area.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    HStack(spacing: 8) {
                        statusPill("\(healthyCount)/\(checks.count) online", color: failedChecks.isEmpty ? TallaAdminStyle.success : TallaAdminStyle.warning)
                        if let lastRun { Text(lastRun, style: .time).font(.caption).foregroundStyle(.secondary) }
                    }
                }
                .padding(.vertical, 6)
            }

            if !failedChecks.isEmpty {
                Section("Needs attention") {
                    ForEach(failedChecks) { check in
                        Label(check.name, systemImage: "exclamationmark.triangle.fill")
                            .foregroundStyle(TallaAdminStyle.destructive)
                        if case .failed(let reason) = check.state {
                            Text(reason).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
            }

            Section("Managed areas") {
                ForEach(checks) { check in
                    NavigationLink {
                        destination(for: check.id)
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: icon(for: check.id))
                                .foregroundStyle(color(for: check.state))
                                .frame(width: 26)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(check.name).font(.headline)
                                Text(check.detail).font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            statusIcon(check.state)
                        }
                        .padding(.vertical, 4)
                    }
                }
            }

            Section("What is editable") {
                Text("Products and inventory")
                Text("Orders, fulfilment, refunds, Coffee Club, and café passes")
                Text("Customers, addresses, loyalty Beans, vouchers, and sessions")
                Text("Home, controls, seasonal events, Passport, education, espresso, and map content")
                Text("Community moderation, notifications, campaigns, analytics, and admin security")
            }
            .font(.subheadline)
        }
        .adminBackground()
        .navigationTitle("Control Center")
        .toolbar {
            Button { Task { await runChecks() } } label: { Image(systemName: "arrow.clockwise") }
                .disabled(loading)
                .accessibilityLabel("Run control center checks")
        }
        .task { if lastRun == nil { await runChecks() } }
        .refreshable { await runChecks() }
        .safeAreaInset(edge: .bottom) { AdminFeedback(error: error, message: nil) }
    }

    @ViewBuilder private func statusIcon(_ state: AdminHealthCheck.State) -> some View {
        switch state {
        case .checking: ProgressView().controlSize(.small)
        case .healthy: Image(systemName: "checkmark.circle.fill").foregroundStyle(TallaAdminStyle.success)
        case .failed: Image(systemName: "xmark.circle.fill").foregroundStyle(TallaAdminStyle.destructive)
        }
    }

    private func statusPill(_ title: String, color: Color) -> some View {
        Text(title).font(.caption.bold()).foregroundStyle(color).padding(.horizontal, 9).padding(.vertical, 5)
            .background(color.opacity(0.12), in: Capsule())
    }

    private func color(for state: AdminHealthCheck.State) -> Color {
        switch state { case .checking: return .secondary; case .healthy: return TallaAdminStyle.success; case .failed: return TallaAdminStyle.destructive }
    }

    private func icon(for id: String) -> String {
        switch id {
        case "settings": "slider.horizontal.3"; case "home": "house.fill"; case "catalog": "bag.fill"; case "orders": "shippingbox.fill"; case "customers": "person.2.fill"; case "passport": "globe.europe.africa.fill"; case "education": "book.closed.fill"; case "community": "person.2.badge.gearshape"; case "analytics": "chart.bar.fill"; case "operations": "waveform.path.ecg"; default: "lock.shield.fill"
        }
    }

    @ViewBuilder private func destination(for id: String) -> some View {
        switch id {
        case "settings": AdminContentView(area: .controls)
        case "home": AdminContentView(area: .home)
        case "catalog": AdminProductsView()
        case "orders": OrderQueueView()
        case "customers": AdminCustomersView()
        case "passport": AdminContentView(area: .passport)
        case "education": AdminContentView(area: .education)
        case "community": AdminCommunityRecipesView()
        case "analytics": AdminReportView(report: .analytics)
        case "operations": AdminReportView(report: .operations)
        default: AdminSecurityView()
        }
    }

    @MainActor private func runChecks() async {
        guard !loading else { return }
        loading = true; error = nil
        checks = Self.defaultChecks.map { var copy = $0; copy.state = .checking; return copy }
        defer { loading = false; lastRun = .now }

        await withTaskGroup(of: (String, AdminHealthCheck.State, Int).self) { group in
            for check in checks {
                group.addTask {
                    let start = Date()
                    do {
                        _ = try await session.api.document(check.endpoint)
                        return (check.id, .healthy, Int(Date().timeIntervalSince(start) * 1000))
                    } catch {
                        return (check.id, .failed(error.localizedDescription), Int(Date().timeIntervalSince(start) * 1000))
                    }
                }
            }
            for await result in group {
                if let index = checks.firstIndex(where: { $0.id == result.0 }) {
                    checks[index].state = result.1
                    checks[index].latency = result.2
                }
            }
        }
        if checks.contains(where: { if case .failed = $0.state { return true }; return false }) {
            error = "Some admin areas need attention. Open the affected section or retry the checks."
        }
    }
}
