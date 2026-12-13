import SwiftUI

struct AdminRootView: View {
    enum Tab: Hashable { case orders, products, customers, admin, settings }

    @EnvironmentObject private var session: AdminSession
    @State private var selection: Tab = .orders

    init() {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-admin-preview-settings") {
            _selection = State(initialValue: .settings)
        } else if ProcessInfo.processInfo.arguments.contains("-admin-preview-workspace") {
            _selection = State(initialValue: .admin)
        } else if ProcessInfo.processInfo.arguments.contains("-admin-preview-education") {
            _selection = State(initialValue: .admin)
        }
        #endif
    }

    var body: some View {
        TabView(selection: $selection) {
            OrderQueueView()
                .tabItem { Label("Orders", systemImage: "shippingbox.fill") }
                .badge(session.orders.filter(\.isActive).count)
                .tag(Tab.orders)

            NavigationStack { AdminProductsView() }
                .tabItem { Label("Products", systemImage: "bag.fill") }
                .tag(Tab.products)

            NavigationStack { AdminCustomersView() }
                .tabItem { Label("Customers", systemImage: "person.2.fill") }
                .tag(Tab.customers)

            AdminWorkspaceView()
                .tabItem { Label("Admin", systemImage: "rectangle.3.group.fill") }
                .tag(Tab.admin)

            AdminSettingsView()
                .tabItem { Label("Settings", systemImage: "gearshape.fill") }
                .tag(Tab.settings)
        }
        .onReceive(NotificationCenter.default.publisher(for: AdminPush.tokenDidChange)) { notification in
            guard let token = notification.object as? String else { return }
            Task { await session.registerPushToken(token) }
        }
        .onReceive(NotificationCenter.default.publisher(for: AdminPush.orderDidArrive)) { _ in
            Task { await session.refreshOrders() }
        }
        .onReceive(NotificationCenter.default.publisher(for: AdminPush.openOrders)) { _ in
            selection = .orders
            Task { await session.refreshOrders() }
        }
        .onOpenURL { url in
            if url.host == "orders" { selection = .orders }
        }
    }
}

private struct AdminSettingsView: View {
    @EnvironmentObject private var session: AdminSession
    @State private var isSigningOut = false

    private var appVersion: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "–"
        return "\(version) (\(build))"
    }

    var body: some View {
        NavigationStack {
            List {
                Section("Account") {
                    LabeledContent("Signed in as", value: session.username)
                    LabeledContent("Role", value: session.role.capitalized)
                    LabeledContent("Permissions", value: session.permissions.sorted().joined(separator: ", "))
                    LabeledContent("Backend", value: session.api.baseURL.host ?? session.api.baseURL.absoluteString)
                }

                Section("Order overview") {
                    LabeledContent("Active", value: "\(session.orders.filter(\.isActive).count)")
                    LabeledContent("Completed", value: "\(session.orders.filter(\.isCompleted).count)")
                    LabeledContent("Cancelled", value: "\(session.orders.filter(\.isCancelled).count)")
                    if let refreshed = session.lastRefreshAt {
                        LabeledContent("Last refreshed", value: refreshed.formatted(date: .omitted, time: .shortened))
                    }
                }

                Section("Order notifications") {
                    HStack {
                        Label(session.notificationsEnabled ? "Notifications enabled" : "Notifications off",
                              systemImage: session.notificationsEnabled ? "bell.badge.fill" : "bell.slash.fill")
                        Spacer()
                        Circle()
                            .fill(session.notificationsEnabled ? TallaAdminStyle.success : .secondary)
                            .frame(width: 9, height: 9)
                    }
                    if session.notificationAuthorizationStatus == .denied {
                        Button("Open Notification Settings") {
                            session.openNotificationSettings()
                        }
                    } else if !session.notificationsEnabled {
                        Button("Enable New-Order Alerts") {
                            Task { await session.enableNotifications() }
                        }
                    }
                    LabeledContent("Backend APNs", value: session.pushServerConfigured ? "Configured" : "Not confirmed")
                    LabeledContent("Web Push service", value: session.webPushConfigured ? "Configured" : "Not configured")
                    Text("Each admin iPhone registers separately. New orders use the Talla Admin bundle and do not affect customer notifications.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("Live order updates") {
                    Label(session.liveOrderUpdatesEnabled ? "Connected to live order events" : "Live events reconnecting",
                          systemImage: session.liveOrderUpdatesEnabled ? "bolt.horizontal.circle.fill" : "arrow.clockwise.circle")
                        .foregroundStyle(session.liveOrderUpdatesEnabled ? TallaAdminStyle.success : TallaAdminStyle.warning)
                    Text("The Orders tab listens for new orders over the authenticated live stream and keeps refresh as a fallback.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("Web Push subscriptions") {
                    if session.webPushSubscriptions.isEmpty {
                        Text("No browser subscriptions are registered.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(session.webPushSubscriptions) { subscription in
                            HStack {
                                Label(subscription.host, systemImage: "globe")
                                Spacer()
                                Button("Remove", role: .destructive) {
                                    Task { await session.removeWebPushSubscription(subscription) }
                                }
                                .font(.caption.weight(.semibold))
                            }
                        }
                    }
                    Text("Native iPhones use APNs. Browser subscriptions are created by the web admin console; this screen can remove stale subscriptions.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("About") {
                    LabeledContent("Talla Admin", value: appVersion)
                    Text("Native tools for orders, products, customers, app content, and reporting.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                if let message = session.message {
                    Section { Label(message, systemImage: "checkmark.circle.fill").foregroundStyle(TallaAdminStyle.success) }
                }
                if let error = session.errorMessage {
                    Section { Label(error, systemImage: "exclamationmark.triangle.fill").foregroundStyle(TallaAdminStyle.destructive) }
                }

                Section {
                    Button(role: .destructive) {
                        isSigningOut = true
                        Task {
                            await session.logout()
                            isSigningOut = false
                        }
                    } label: {
                        HStack {
                            Text("Sign Out")
                            Spacer()
                            if isSigningOut { ProgressView() }
                        }
                    }
                    .disabled(isSigningOut)
                }
            }
            .scrollContentBackground(.hidden)
            .background(TallaAdminStyle.background)
            .navigationTitle("Admin Settings")
        }
    }
}
