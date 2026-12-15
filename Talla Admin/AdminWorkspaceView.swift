import SwiftUI
import UniformTypeIdentifiers

struct AdminWorkspaceView: View {
    @EnvironmentObject private var session: AdminSession
    @State private var search = ""
    private func includes(_ text: String) -> Bool { search.isEmpty || text.localizedCaseInsensitiveContains(search) }
    var body: some View {
        NavigationStack {
            List {
                if search.isEmpty {
                    Section {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Admin workspace").font(.title2.bold()).foregroundStyle(TallaAdminStyle.espresso)
                            Text("Keep the day-to-day work in the tabs below. Use this space for configuration, content, and reporting.")
                                .font(.subheadline).foregroundStyle(.secondary)
                            HStack {
                                metric("Active", session.orders.filter(\.isActive).count)
                                metric("Completed", session.orders.filter(\.isCompleted).count)
                                metric("Cancelled", session.orders.filter(\.isCancelled).count)
                            }
                        }.padding(.vertical, 8)
                    }
                    Section("Overview") {
                        NavigationLink { AdminCustomerPreviewView() } label: {
                            row("Customer Preview", "Review the live customer home, content, offers, and availability", "eye.fill")
                        }
                        NavigationLink { AdminControlCenterView() } label: {
                            row("Control Center", "Check every live admin area and see what is editable", "checkmark.shield.fill")
                        }
                        NavigationLink { AdminDashboardView() } label: { row("Dashboard", "Pending orders, new customers, stock alerts, and recent admin actions", "rectangle.grid.2x2.fill") }
                    }
                }
                Section("Customer app content") {
                    if includes("CRMB by Talla bakery desserts products pairings pickup loyalty") {
                        NavigationLink { AdminCRMBView() } label: {
                            row("CRMB by Talla", "Manage CRMB products, pairings, home placement, pickup, and rewards", "birthday.cake.fill")
                        }
                    }
                    ForEach(AdminContentArea.allCases.filter { $0 != .espresso && includes($0.rawValue) }) { area in
                        NavigationLink { AdminContentView(area: area) } label: { row(area.rawValue, subtitle(area), area.icon) }
                    }
                }
                Section("Equipment") {
                    if includes("Varia AKU ORBI VS4 VS6 scale brewer grinder compatibility") {
                        NavigationLink { AdminVariaEquipmentView() } label: {
                            row("Varia equipment", "Compatibility, featured equipment, and customer app guidance", "shippingbox.and.arrow.backward.fill")
                        }
                    }
                }
                Section("Campaigns") {
                    if includes("Bean bundle promotion coffee beans buy 2 plus 1 discount campaign") {
                        NavigationLink { AdminBeanBundlePromotionView() } label: {
                            row("Bean bundle offer", "Manage coffee-bean tiers, preview the offer, and review conversion", "shippingbox.fill")
                        }
                    }
                    if includes("Eid campaign offer seasonal campaign") {
                        NavigationLink { AdminEidCampaignView() } label: {
                            row("Eid campaign", "Enable the legacy Eid mode and configure its offer end date", "moon.stars.fill")
                        }
                    }
                    if includes("Promo codes discounts percentage fixed BHD") {
                        NavigationLink { AdminPromoCodesView() } label: {
                            row("Promo codes", "Create percentage or fixed BHD discounts for customers", "ticket.fill")
                        }
                    }
                    if includes("Automatic promotion no code percentage fixed BHD discount") {
                        NavigationLink { AdminContentView(area: .controls) } label: {
                            row("Automatic promotion", "Turn a no-code percentage or fixed BHD offer on or off", "tag.fill")
                        }
                    }
                }
                Section("Customer engagement") {
                    if includes("Coffee memory beans lots sync recommendations") { NavigationLink { AdminCoffeeMemoryView() } label: { row("Coffee Memory", "Lots, imports, sync health, and customer support", "cup.and.saucer.fill") } }
                    if includes("Community recipes moderation edit approve reject") { NavigationLink { AdminCommunityRecipesView() } label: { row("Community Recipes", "Edit and moderate customer-submitted recipes", "book.and.wrench.fill") } }
                    if includes("Espresso community moderation videos profiles roaster recipes") { NavigationLink { AdminEspressoCommunityView() } label: { row("Espresso Community", "Moderate profiles, roaster recipes, and video assessments", "waveform.path.ecg") } }
                    if includes("Notifications push messages") { NavigationLink { AdminNotificationComposer() } label: { row("Notifications", "Compose a customer push notification", "bell.badge.fill") } }
                    if includes("Notification delivery history") { NavigationLink { AdminNotificationHistoryView() } label: { row("Notification history", "Review recently sent customer notifications", "bell.and.waves.left.and.right.fill") } }
                    if includes("Social Coffee moderation groups profiles safety") { NavigationLink { AdminSocialCoffeeModerationView() } label: { row("Social Coffee moderation", "Hide, restrict, or close public community content", "person.2.badge.gearshape") } }
                    if includes("Gulf Coffee Map ratings reviews moderation") { NavigationLink { AdminGulfCoffeeRatingsView() } label: { row("Gulf Coffee Map reviews", "Moderate public ratings and customer notes", "star.bubble.fill") } }
                }
                Section("Insights") {
                    ForEach(AdminReport.allCases.filter { includes($0.rawValue) }) { report in
                        NavigationLink { AdminReportView(report: report) } label: { row(report.rawValue, report.subtitle, report.icon) }
                    }
                }
                Section("System") {
                    if includes("Espresso machine grinder burr basket portafilter dial in") { NavigationLink { AdminContentView(area: .espresso) } label: { row("Espresso setup", "Targets, machines, grinders, baskets, and portafilters", "dial.medium") } }
                    if includes("Admin security users roles sessions access") { NavigationLink { AdminSecurityView() } label: { row("Admin security", "Manage admin users, roles, access, and sessions", "lock.shield.fill") } }
                }
            }.adminBackground().navigationTitle("Admin").searchable(text: $search, prompt: "Find an admin section")
        }
    }
    private func row(_ title: String, _ subtitle: String, _ icon: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon).font(.title3).foregroundStyle(TallaAdminStyle.caramel).frame(width: 32)
            VStack(alignment: .leading, spacing: 4) { Text(title).font(.headline); Text(subtitle).font(.caption).foregroundStyle(.secondary) }
        }.padding(.vertical, 8)
    }
    private func metric(_ title: String, _ value: Int) -> some View {
        VStack(alignment: .leading, spacing: 5) { Text("\(value)").font(.title2.bold()); Text(title).font(.caption).foregroundStyle(.secondary) }
            .frame(maxWidth: .infinity, alignment: .leading).padding(10).background(TallaAdminStyle.cream, in: RoundedRectangle(cornerRadius: 12))
    }
    private func subtitle(_ area: AdminContentArea) -> String {
        switch area { case .home: "Hero content and featured products"; case .controls: "Payments, delivery, maintenance, and loyalty"; case .events: "Collections, bilingual content, and schedules"; case .passport: "Origins, brew guides, and completion rewards"; case .espresso: "Targets, equipment profiles, and dial-in guidance"; case .education: "Lessons, flavour knowledge, and quiz questions"; case .gulfCoffeeMap: "Talla location, partner sellers, map links, and offerings" }
    }
}

struct AdminBeanBundlePromotionView: View {
    @EnvironmentObject private var session: AdminSession
    @State private var settings: AdminValue?
    @State private var analytics: AdminValue?
    @State private var loading = false
    @State private var error: String?
    @State private var refreshed: Date?

    private var beanBundle: AdminValue { settings?["beanBundle"] ?? .object([:]) }
    private var tiers: [(String, String, String)] {
        [
            ("Buy 2 + 1", "discount2Plus1", "added bag"),
            ("Buy 3 + 1", "discount3Plus1", "added bag"),
            ("Buy 4 + 1", "discount4Plus1", "added bag"),
            ("Buy 5 + 1", "discount5Plus1", "added bag")
        ]
    }

    var body: some View {
        List {
            if settings != nil {
                Section("Offer status") {
                    Label(beanBundle["enabled"].flag ? "Live in the customer app" : "Hidden from the customer app",
                          systemImage: beanBundle["enabled"].flag ? "checkmark.circle.fill" : "eye.slash.fill")
                        .foregroundStyle(beanBundle["enabled"].flag ? TallaAdminStyle.success : TallaAdminStyle.espresso.opacity(0.55))
                    Text("Eligible coffee-bean bags are discounted automatically at checkout. Capsules, equipment, vouchers, and Coffee Club orders are excluded.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    NavigationLink("Edit offer settings") {
                        AdminContentView(area: .controls)
                    }
                }

                Section("Customer-facing tiers") {
                    ForEach(tiers, id: \.1) { title, key, detail in
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(title).font(.headline)
                                Text("Discount on the \(detail)").font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text("\(Int(beanBundle[key].number))%")
                                .font(.title3.bold())
                                .foregroundStyle(TallaAdminStyle.espresso)
                        }
                    }
                }
            } else if loading {
                ProgressView("Loading bean bundle offer…")
            } else {
                Button("Load bean bundle offer") { Task { await load() } }
            }

            if let analytics {
                Section("Performance · 30 days") {
                    AdminRecordRows(record: analytics, fields: [
                        .init("totals.beanBundlePromotionTaps", "Offer taps"),
                        .init("totals.beanBundleCheckoutStarts", "Bundle checkouts"),
                        .init("totals.beanBundlePurchases", "Bundle purchases"),
                        .init("totals.beanBundleConversionPercent", "Conversion rate")
                    ])
                }
            }

            Section("How it works") {
                Label("The cheapest eligible bean bag receives the reached tier discount.", systemImage: "tag.fill")
                Label("No promo code is required.", systemImage: "checkmark.seal.fill")
                Label("The offer appears as a compact, clickable customer-app banner and in the cart.", systemImage: "rectangle.on.rectangle")
            }

            if let refreshed {
                Section { Text("Refreshed \(refreshed.formatted(date: .abbreviated, time: .shortened))").font(.caption).foregroundStyle(.secondary) }
            }
        }
        .adminBackground()
        .navigationTitle("Bean bundle offer")
        .toolbar {
            Button { Task { await load() } } label: { Image(systemName: "arrow.clockwise") }
                .disabled(loading)
                .accessibilityLabel("Refresh bean bundle offer")
        }
        .task { if settings == nil { await load() } }
        .refreshable { await load() }
        .safeAreaInset(edge: .bottom) { AdminFeedback(error: error, message: nil) }
    }

    @MainActor private func load() async {
        guard !loading else { return }
        loading = true; error = nil
        defer { loading = false }
        do {
            async let settingsTask = session.api.document("/admin/api/app-settings")
            async let analyticsTask = session.api.document("/admin/api/analytics/summary?days=30")
            let (loadedSettings, loadedAnalytics) = try await (settingsTask, analyticsTask)
            settings = loadedSettings
            analytics = loadedAnalytics
            refreshed = .now
        } catch {
            self.error = error.localizedDescription
            if case AdminAPIError.unauthorized = error { session.handle(error) }
        }
    }
}

struct AdminEidCampaignView: View {
    @EnvironmentObject private var session: AdminSession
    @State private var enabled = false
    @State private var hasEndDate = false
    @State private var endDate = Date().addingTimeInterval(7 * 24 * 60 * 60)
    @State private var loading = false
    @State private var saving = false
    @State private var error: String?
    @State private var message: String?

    var body: some View {
        Form {
            Section("Eid campaign") {
                Toggle("Eid mode enabled", isOn: $enabled)
                Toggle("Set offer end date", isOn: $hasEndDate)
                if hasEndDate {
                    DatePicker("Offer ends", selection: $endDate, displayedComponents: [.date, .hourAndMinute])
                }
                Text("Saving this setting also updates the legacy Eid event feed used by older customer app builds.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section {
                Button {
                    Task { await save() }
                } label: {
                    HStack {
                        Text("Save campaign settings")
                        Spacer()
                        if saving { ProgressView() }
                    }
                }
                .disabled(saving || loading)
            }
            if let message {
                Section { Label(message, systemImage: "checkmark.circle.fill").foregroundStyle(TallaAdminStyle.success) }
            }
            if let error {
                Section { Label(error, systemImage: "exclamationmark.triangle.fill").foregroundStyle(TallaAdminStyle.destructive) }
            }
        }
        .adminBackground()
        .navigationTitle("Eid campaign")
        .task { await load() }
        .refreshable { await load() }
    }

    @MainActor private func load() async {
        guard !loading else { return }
        loading = true
        error = nil
        do {
            let document = try await session.api.document("/admin/api/campaigns/eid")
            enabled = document["eidModeEnabled"].flag
            if let date = adminDate(document["eidOfferEndsAt"].text) {
                endDate = date
                hasEndDate = true
            } else {
                hasEndDate = false
            }
        } catch {
            self.error = error.localizedDescription
            if case AdminAPIError.unauthorized = error { session.handle(error) }
        }
        loading = false
    }

    @MainActor private func save() async {
        saving = true
        error = nil
        message = nil
        defer { saving = false }
        do {
            var body: [String: AdminValue] = ["eidModeEnabled": .bool(enabled)]
            body["eidOfferEndsAt"] = hasEndDate ? .string(ISO8601DateFormatter().string(from: endDate)) : .null
            _ = try await session.api.document("/admin/api/campaigns/eid", body: .object(body))
            message = "Eid campaign settings saved."
        } catch {
            self.error = error.localizedDescription
            if case AdminAPIError.unauthorized = error { session.handle(error) }
        }
    }
}

struct AdminDashboardView: View {
    @EnvironmentObject private var session: AdminSession
    @State private var analytics: AdminValue?
    @State private var actions: [AdminValue] = []
    @State private var lowStock: [AdminValue] = []
    @State private var inventoryAvailable: Bool?
    @State private var error: String?
    @State private var loading = false

    var body: some View {
        List {
            if let analytics {
                Section("At a glance") {
                    AdminRecordRows(record: analytics, fields: [
                        .init("totals.pendingOrders", "Pending orders"), .init("totals.newCustomersLast7Days", "New customers · 7 days"),
                        .init("totals.activeVouchers", "Active vouchers"), .init("totals.customers", "Total customers"),
                        .init("totals.customersWithOrders", "Customers with orders"), .init("totals.tasteMemory", "Taste Memory records"),
                        .init("totals.customersWithTasteMemory", "Customers with feedback")
                    ])
                }
                if analytics["totals.pendingOrders"].number > 0 || !lowStock.isEmpty {
                    Section("Needs attention") {
                        if analytics["totals.pendingOrders"].number > 0 {
                            Label("\(analytics["totals.pendingOrders"].text) orders need fulfilment", systemImage: "shippingbox.fill")
                                .foregroundStyle(TallaAdminStyle.espresso)
                        }
                        if !lowStock.isEmpty {
                            Label("\(lowStock.count) product\(lowStock.count == 1 ? "" : "s") at or below 5 units", systemImage: "exclamationmark.triangle.fill")
                                .foregroundStyle(TallaAdminStyle.warning)
                        }
                    }
                }
                Section("Sales signals · 30 days") {
                    AdminRecordRows(record: analytics, fields: [
                        .init("totals.totalOrders", "Orders recorded"),
                        .init("totals.repeatPurchaseRatePercent", "Repeat purchase rate"),
                        .init("totals.checkoutConversionPercent", "Checkout conversion"),
                        .init("totals.paymentFailuresLast30Days", "Payment failures")
                    ])
                }
                Section("Low stock · 5 or fewer") {
                    if inventoryAvailable == false { Text("Connect Shopify Admin to track inventory here.").foregroundStyle(.secondary) }
                    else if lowStock.isEmpty { Text("No products at or under 5 units.").foregroundStyle(.secondary) }
                    ForEach(Array(lowStock.enumerated()), id: \.offset) { _, product in
                        NavigationLink {
                            AdminProductDetailView(product: product) { Task { await load() } }
                        } label: {
                            HStack { Text(product["title"].text); Spacer(); Text("\(product["availableQuantity"].text) left").font(.caption).foregroundStyle(.secondary) }
                        }
                    }
                }
                Section("Recent admin actions") {
                    if actions.isEmpty { Text("No admin actions recorded yet.").foregroundStyle(.secondary) }
                    ForEach(Array(actions.enumerated()), id: \.offset) { _, action in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(action["detail"].text.isEmpty ? action["action"].text : action["detail"].text).font(.headline)
                            Text("\(action["adminUsername"].text) · \(action["targetEmail"].text) · \(action["createdAt"].text)").font(.caption).foregroundStyle(.secondary)
                        }.padding(.vertical, 4)
                    }
                }
            } else if loading { ProgressView("Loading dashboard…") }
            else { Button("Load dashboard") { Task { await load() } } }
        }
        .adminBackground().navigationTitle("Dashboard")
        .task { if analytics == nil { await load() } }.refreshable { await load() }
        .toolbar { Button { Task { await load() } } label: { Image(systemName: "arrow.clockwise") }.disabled(loading).accessibilityLabel("Refresh dashboard") }
        .safeAreaInset(edge: .bottom) { AdminFeedback(error: error, message: nil) }
    }

    @MainActor private func load() async {
        guard !loading else { return }; loading = true; error = nil; defer { loading = false }
        do {
            async let analyticsTask = session.api.document("/admin/api/analytics/summary?days=30")
            async let actionsTask = session.api.document("/admin/api/audit/recent?limit=8")
            async let productsTask: AdminValue? = try? await session.api.document("/admin/api/products?limit=250")
            let (summary, audit, catalog) = try await (analyticsTask, actionsTask, productsTask)
            analytics = summary; actions = audit["auditLogs"].array
            inventoryAvailable = catalog != nil
            lowStock = (catalog?["products"].array ?? []).filter { $0["availableQuantity"] != .null && !$0["availableQuantity"].text.isEmpty && $0["availableQuantity"].number <= 5 }.sorted { $0["availableQuantity"].number < $1["availableQuantity"].number }
        } catch { self.error = error.localizedDescription; if case AdminAPIError.unauthorized = error { session.handle(error) } }
    }
}

extension AdminAPI {
    func moderateSocialCoffee(entityType: String, entityID: String, status: String) async throws -> AdminValue {
        try await document("/admin/api/social-coffee/moderate", body: .object(["entityType": .string(entityType), "entityID": .string(entityID), "status": .string(status)]))
    }

    func moderateGulfCoffeeRating(id: String, status: String) async throws -> AdminValue {
        try await document("/admin/api/gulf-coffee-map/ratings/moderate", body: .object(["ratingID": .string(id), "status": .string(status)]))
    }
}

struct AdminSocialCoffeeModerationView: View {
    @EnvironmentObject private var session: AdminSession
    @State private var items: [AdminValue] = []
    @State private var loading = false
    @State private var error: String?

    var body: some View {
        List {
            if loading { ProgressView("Loading Social Coffee…") }
            ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                VStack(alignment: .leading, spacing: 6) {
                    Text(item["title"].text.isEmpty ? item["email"].text : item["title"].text).font(.headline)
                    Text("\(item["entityType"].text.capitalized) • \(item["status"].text)").font(.caption).foregroundStyle(.secondary)
                    HStack { ForEach(["visible", "hidden", "restricted", "closed"], id: \.self) { status in Button(status.capitalized) { Task { await moderate(item, status: status) } }.font(.caption).buttonStyle(.bordered) } }
                }.padding(.vertical, 5)
            }
            if !loading && items.isEmpty { ContentUnavailableView("No Social Coffee content", systemImage: "person.2", description: Text("Public profiles and groups will appear here.")) }
        }
        .navigationTitle("Social Coffee moderation")
        .task { await load() }
        .refreshable { await load() }
        .safeAreaInset(edge: .bottom) { AdminFeedback(error: error, message: nil) }
    }

    @MainActor private func load() async {
        loading = true; defer { loading = false }
        do {
            let root = try await session.api.document("/admin/api/social-coffee")
            items = root["profiles"].array.map { .object(["entityType": .string("profile"), "email": .string($0["email"].text), "title": .string($0["displayName"].text), "status": .string($0["moderationStatus"].text.isEmpty ? "visible" : $0["moderationStatus"].text)]) } + root["groups"].array.map { .object(["entityType": .string("group"), "email": .string($0["id"].text), "title": .string($0["name"].text), "status": .string($0["moderationStatus"].text.isEmpty ? "visible" : $0["moderationStatus"].text)]) }
        } catch let caughtError { error = caughtError.localizedDescription }
    }

    @MainActor private func moderate(_ item: AdminValue, status: String) async {
        do { _ = try await session.api.moderateSocialCoffee(entityType: item["entityType"].text, entityID: item["email"].text, status: status); await load() } catch let caughtError { error = caughtError.localizedDescription }
    }
}

struct AdminGulfCoffeeRatingsView: View {
    @EnvironmentObject private var session: AdminSession
    @State private var ratings: [AdminValue] = []
    @State private var error: String?

    var body: some View {
        List {
            ForEach(Array(ratings.enumerated()), id: \.offset) { _, rating in
                VStack(alignment: .leading, spacing: 6) {
                    Text(rating["spotID"].text).font(.headline)
                    Text("\(rating["email"].text) • \(rating["rating"].text)/5 • \(rating["moderationStatus"].text)").font(.caption).foregroundStyle(.secondary)
                    Text(rating["note"].text).font(.subheadline)
                    Button(rating["moderationStatus"].text == "hidden" ? "Show review" : "Hide review") { Task { await moderate(rating) } }.buttonStyle(.bordered)
                }.padding(.vertical, 5)
            }
            if ratings.isEmpty { ContentUnavailableView("No ratings", systemImage: "star", description: Text("Gulf Coffee Map reviews will appear here.")) }
        }
        .navigationTitle("Gulf Coffee Map reviews")
        .task { await load() }
        .refreshable { await load() }
        .safeAreaInset(edge: .bottom) { AdminFeedback(error: error, message: nil) }
    }

    @MainActor private func load() async {
        do { let root = try await session.api.document("/admin/api/gulf-coffee-map/ratings"); ratings = root["reviews"].array } catch let caughtError { error = caughtError.localizedDescription }
    }
    @MainActor private func moderate(_ rating: AdminValue) async {
        do { _ = try await session.api.moderateGulfCoffeeRating(id: rating["id"].text, status: rating["moderationStatus"].text == "hidden" ? "visible" : "hidden"); await load() } catch let caughtError { error = caughtError.localizedDescription }
    }
}

extension AdminAPI {
    func moderateEspressoCommunity(collection: String, id: String, status: String) async throws -> AdminValue {
        try await self.document("/admin/api/espresso-community/moderate", body: .object([
            "collection": .string(collection), "id": .string(id), "status": .string(status)
        ]))
    }
}

private struct AdminEspressoCommunityItem: Identifiable {
    let id: String
    let collection: String
    let document: AdminValue
    var title: String {
        document["title"].text.isEmpty ? (document["note"].text.isEmpty ? document["id"].text : document["note"].text) : document["title"].text
    }
}

struct AdminEspressoCommunityView: View {
    @EnvironmentObject private var session: AdminSession
    @State private var items: [AdminEspressoCommunityItem] = []
    @State private var filter = "All"
    @State private var loading = false
    @State private var error: String?
    @State private var message: String?

    var body: some View {
        List {
            Picker("Status", selection: $filter) {
                ForEach(["All", "pending", "approved", "rejected", "private"], id: \.self) { Text($0.capitalized) }
            }.pickerStyle(.segmented)
            if loading { ProgressView("Loading espresso community…") }
            if !loading && filteredItems.isEmpty {
                ContentUnavailableView("No espresso community submissions", systemImage: "waveform.path.ecg", description: Text("Profiles, recipes, and video assessments will appear here."))
            }
            ForEach(filteredItems) { item in
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(item.title).font(.headline)
                        Spacer()
                        Text(item.document["status"].text.capitalized).font(.caption.weight(.semibold)).foregroundStyle(TallaAdminStyle.caramel)
                    }
                    Text(item.collection.replacingOccurrences(of: "roasterRecipes", with: "Roaster recipe").replacingOccurrences(of: "videoAssessments", with: "Video assessment").replacingOccurrences(of: "profiles", with: "Profile"))
                        .font(.caption).foregroundStyle(.secondary)
                    HStack {
                        ForEach(["approved", "rejected", "private"], id: \.self) { status in
                            Button(status.capitalized) { Task { await moderate(item, status: status) } }
                                .font(.caption).buttonStyle(.bordered)
                        }
                    }
                }.padding(.vertical, 5)
            }
        }
        .adminBackground().navigationTitle("Espresso Community")
        .task { await load() }.refreshable { await load() }
        .toolbar {
            ToolbarItemGroup {
                Menu {
                    NavigationLink("Publish roaster recipe") {
                        AdminActionForm(
                            title: "Roaster Recipe",
                            endpoint: "/admin/api/espresso-community/roaster-recipes",
                            groups: [.init("Recipe", [
                                .init("title", "Title", required: true), .init("roaster", "Roaster", required: true), .init("coffeeName", "Coffee name", required: true),
                                .init("doseGrams", "Dose (g)", .number), .init("yieldGrams", "Yield (g)", .number), .init("temperatureC", "Temperature (°C)", .number),
                                .init("grindSetting", "Grind setting"), .init("sourceURL", "Source URL"), .init("status", "Status", .choice(["approved", "rejected"]))
                            ])],
                            confirmation: "Publish this roaster recipe to equipment-specific espresso starting points.",
                            document: .object(["doseGrams": .number(18), "yieldGrams": .number(36), "temperatureC": .number(93), "status": .string("approved")])
                        )
                    }
                    NavigationLink("Publish equipment starting point") {
                        AdminActionForm(
                            title: "Equipment Starting Point",
                            endpoint: "/admin/api/espresso-community/starting-points",
                            groups: [.init("Starting point", [
                                .init("title", "Title", required: true), .init("equipment", "Equipment", required: true),
                                .init("profile.title", "Profile title", required: true), .init("profile.machine", "Machine", required: true),
                                .init("profile.doseGrams", "Dose (g)", .number), .init("profile.yieldGrams", "Yield (g)", .number), .init("profile.temperatureC", "Temperature (°C)", .number),
                                .init("profile.grindSetting", "Grind setting"), .init("profile.notes", "Notes", .multiline)
                            ])],
                            confirmation: "Publish this equipment-specific starting point to customers.",
                            document: .object(["profile": .object(["doseGrams": .number(18), "yieldGrams": .number(36), "temperatureC": .number(93)])])
                        )
                    }
                } label: { Image(systemName: "plus") }.accessibilityLabel("Add espresso community content")
                Button { Task { await load() } } label: { Image(systemName: "arrow.clockwise") }.disabled(loading).accessibilityLabel("Refresh espresso community content")
            }
        }
        .safeAreaInset(edge: .bottom) { AdminFeedback(error: error, message: message) }
    }

    private var filteredItems: [AdminEspressoCommunityItem] {
        filter == "All" ? items : items.filter { $0.document["status"].text.caseInsensitiveCompare(filter) == .orderedSame }
    }

    @MainActor private func load() async {
        guard !loading else { return }; loading = true; error = nil
        defer { loading = false }
        do {
            let root = try await session.api.document("/admin/api/espresso-community")
            items = ["profiles", "roasterRecipes", "videoAssessments"].flatMap { collection in
                root[collection].array.compactMap { document in
                    let id = document["id"].text
                    return id.isEmpty ? nil : AdminEspressoCommunityItem(id: "\(collection):\(id)", collection: collection, document: document)
                }
            }
        } catch let caughtError {
            error = caughtError.localizedDescription
            if case AdminAPIError.unauthorized = caughtError { session.handle(caughtError) }
        }
    }

    @MainActor private func moderate(_ item: AdminEspressoCommunityItem, status: String) async {
        do {
            _ = try await session.api.moderateEspressoCommunity(collection: item.collection, id: item.document["id"].text, status: status)
            message = "Submission marked \(status)."
            await load()
        } catch let caughtError {
            error = caughtError.localizedDescription
            if case AdminAPIError.unauthorized = caughtError { session.handle(caughtError) }
        }
    }
}

extension AdminAPI {
    func updateCommunityRecipe(_ document: AdminValue) async throws -> AdminValue {
        try await self.document("/admin/api/community-recipes/update", body: document.selecting(["id", "title", "method", "detail"]))
    }

    func moderateCommunityRecipe(id: String, status: String) async throws -> AdminValue {
        try await self.document("/admin/api/community-recipes/moderate", body: .object(["id": .string(id), "status": .string(status)]))
    }
}

struct AdminCommunityRecipesView: View {
    @EnvironmentObject private var session: AdminSession
    @State private var recipes: [AdminValue] = []
    @State private var search = ""
    @State private var filter = "All"
    @State private var loading = false
    @State private var error: String?

    private var visibleRecipes: [(Int, AdminValue)] {
        recipes.enumerated().filter { _, recipe in
            let matchesSearch = search.isEmpty || [recipe["title"].text, recipe["method"].text, recipe["detail"].text, recipe["author"].text].joined(separator: " ").localizedCaseInsensitiveContains(search)
            let matchesFilter = filter == "All" || recipe["status"].text.caseInsensitiveCompare(filter) == .orderedSame
            return matchesSearch && matchesFilter
        }.map { ($0.offset, $0.element) }
    }

    var body: some View {
        List {
            Picker("Status", selection: $filter) {
                ForEach(["All", "Pending", "Approved", "Rejected"], id: \.self) { Text($0) }
            }.pickerStyle(.segmented)
            if loading { ProgressView("Loading recipes…") }
            if !loading && recipes.isEmpty { ContentUnavailableView("No community recipes", systemImage: "book.closed", description: Text("Customer-submitted recipes will appear here.")) }
            ForEach(visibleRecipes, id: \.0) { index, recipe in
                NavigationLink {
                    AdminCommunityRecipeEditor(document: recipe) { updated in recipes[index] = updated }
                } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(recipe["title"].text.isEmpty ? "Untitled recipe" : recipe["title"].text).font(.headline)
                        Text("\(recipe["method"].text.isEmpty ? "Method not specified" : recipe["method"].text) · \(recipe["author"].text.isEmpty ? recipe["authorEmail"].text : recipe["author"].text)").font(.caption).foregroundStyle(.secondary)
                        Text(recipe["status"].text.capitalized).font(.caption.weight(.semibold)).foregroundStyle(TallaAdminStyle.caramel)
                    }.padding(.vertical, 5)
                }
            }
        }.adminBackground().navigationTitle("Community Recipes").searchable(text: $search, prompt: "Find a recipe")
        .task { await load() }.refreshable { await load() }
        .toolbar { Button { Task { await load() } } label: { Image(systemName: "arrow.clockwise") }.disabled(loading).accessibilityLabel("Refresh recipes") }
        .safeAreaInset(edge: .bottom) { AdminFeedback(error: error, message: nil) }
    }

    @MainActor private func load() async {
        guard !loading else { return }; loading = true; error = nil; defer { loading = false }
        do { recipes = try await session.api.document("/admin/api/community-recipes")["recipes"].array }
        catch let caughtError {
            error = caughtError.localizedDescription
            if case AdminAPIError.unauthorized = caughtError {
                session.handle(caughtError)
            }
        }
    }
}

struct AdminCommunityRecipeEditor: View {
    @EnvironmentObject private var session: AdminSession
    @Environment(\.dismiss) private var dismiss
    @State private var document: AdminValue
    @State private var busy = false
    @State private var error: String?
    @State private var message: String?
    let onSaved: (AdminValue) -> Void
    private let fields: [AdminField] = [
        .init("title", "Title", required: true),
        .init("method", "Method"),
        .init("detail", "Recipe and notes", .multiline, required: true)
    ]

    init(document: AdminValue, onSaved: @escaping (AdminValue) -> Void) {
        _document = State(initialValue: document)
        self.onSaved = onSaved
    }

    var body: some View {
        Form {
            Section("Recipe") { ForEach(fields) { AdminFieldRow(field: $0, document: $document) } }
            Section("Moderation") {
                Picker("Status", selection: Binding(get: { document["status"].text }, set: { document["status"] = .string($0) })) {
                    ForEach(["pending", "approved", "rejected"], id: \.self) { Text($0.capitalized).tag($0) }
                }
                if !document["authorEmail"].text.isEmpty { LabeledContent("Author", value: document["authorEmail"].text) }
            }
            Section { Button(busy ? "Saving…" : "Save Recipe") { Task { await save() } }.disabled(busy) }
        }.adminBackground().navigationTitle("Edit Recipe").navigationBarTitleDisplayMode(.inline).disabled(busy)
        .safeAreaInset(edge: .bottom) { AdminFeedback(error: error, message: message) }
    }

    @MainActor private func save() async {
        do {
            document = try adminValidated(document, fields: fields)
            guard !document["id"].text.isEmpty else { throw AdminAPIError.server("Recipe id is missing.") }
            busy = true; error = nil; message = nil
            let updated = try await session.api.updateCommunityRecipe(document)
            if document["status"].text != updated["status"].text {
                _ = try await session.api.moderateCommunityRecipe(id: updated["id"].text, status: document["status"].text)
            }
            let refreshed = try await session.api.document("/admin/api/community-recipes")["recipes"].array.first { $0["id"].text == updated["id"].text } ?? updated
            document = refreshed; onSaved(refreshed); message = "Recipe saved."
        } catch let caughtError {
            error = caughtError.localizedDescription
            if case AdminAPIError.unauthorized = caughtError {
                session.handle(caughtError)
            }
        }
        busy = false
    }
}

enum AdminReport: String, CaseIterable, Identifiable {
    case analytics = "Analytics", operations = "Operations", taste = "Taste Memory", audit = "Recent Admin Actions"
    var id: Self { self }
    var endpoint: String {
        switch self { case .analytics: "/admin/api/analytics/summary"; case .operations: "/admin/api/ops/summary"; case .taste: "/admin/api/taste-memory"; case .audit: "/admin/api/audit/recent?limit=100" }
    }
    var icon: String {
        switch self { case .analytics: "chart.bar.fill"; case .operations: "waveform.path.ecg"; case .taste: "cup.and.saucer.fill"; case .audit: "clock.arrow.circlepath" }
    }
    var subtitle: String {
        switch self { case .analytics: "Customers, orders, and loyalty performance"; case .operations: "Service health and recent errors"; case .taste: "Customer reactions and coffee preferences"; case .audit: "A history of admin changes" }
    }
    var metrics: [AdminField] {
        switch self {
        case .analytics: [
            .init("totals.customers", "Customers"), .init("totals.totalOrders", "Total orders"),
            .init("totals.customersWithOrders", "Customers with orders"), .init("totals.repeatCustomers", "Repeat customers"),
            .init("totals.repeatPurchaseRatePercent", "Repeat purchase rate %"),
            .init("totals.activeCoffeeClubPlans", "Active Coffee Club plans"),
            .init("totals.checkoutStartedLast30Days", "Checkout starts · 30 days"),
            .init("totals.purchasesCompletedLast30Days", "Purchases · 30 days"),
            .init("totals.checkoutConversionPercent", "Checkout conversion %"),
            .init("totals.beanBundlePromotionTaps", "Bean offer taps · period"),
            .init("totals.beanBundleCheckoutStarts", "Bean bundle checkouts · period"),
            .init("totals.beanBundlePurchases", "Bean bundle purchases · period"),
            .init("totals.beanBundleConversionPercent", "Bean bundle conversion %"),
            .init("totals.paymentFailuresLast30Days", "Payment failures · 30 days"),
            .init("totals.recommendationToProductConversionsLast30Days", "Recommendation → product · 30 days"),
            .init("totals.recommendationToBrewStartsLast30Days", "Recommendation → brew · 30 days"),
            .init("totals.purchaseToFirstBrewLast30Days", "Purchase → first brew · 30 days"),
            .init("totals.ratedBrewsLast30Days", "Rated brews · 30 days"),
            .init("totals.repeatBrewsLast30Days", "Repeat brews · 30 days"),
            .init("totals.pendingOrders", "Pending orders"), .init("totals.activeVouchers", "Active vouchers"),
            .init("totals.usedVouchers", "Used vouchers"), .init("totals.averagePoints", "Average Beans"),
            .init("totals.verifiedCafeVisits", "Verified café visits"), .init("totals.averageBrewStreakDays", "Average brew streak"),
            .init("totals.averageVisitStreakDays", "Average visit streak"), .init("totals.birthdayRewardsAvailable", "Birthday rewards ready")
        ]
        case .operations: [.init("totals.requestsLastHour", "Requests / hour"), .init("totals.errorsLastHour", "Server errors / hour"), .init("totals.rateLimitedLastHour", "Rate limits / hour"), .init("totals.avgDurationMs", "Average duration (ms)")]
        default: []
        }
    }
    var groups: [AdminHistoryGroup] {
        let customer: [AdminField] = [.init("firstName", "First name"), .init("lastName", "Last name"), .init("email", "Email"), .init("pointsBalance", "Beans"), .init("loyaltyTier", "Tier"), .init("createdAt", "Created")]
        switch self {
        case .analytics: return [.init(path: "topCustomers", title: "Top customers by Beans", fields: customer), .init(path: "newestCustomers", title: "Newest accounts", fields: customer)]
        case .operations: return ["recentErrors", "recentRateLimits"].map { .init(path: $0, title: $0 == "recentErrors" ? "Recent server errors" : "Recent rate limits", fields: [.init("method", "Method"), .init("path", "Path"), .init("statusCode", "Status"), .init("durationMs", "Duration (ms)"), .init("ipAddress", "IP address"), .init("createdAt", "Date")]) }
        case .taste: return [.init(path: "tasteMemory", title: "Customer feedback", fields: [.init("productName", "Product"), .init("email", "Customer"), .init("reaction", "Reaction"), .init("updatedAt", "Updated"), .init("createdAt", "Created")])]
        case .audit: return [.init(path: "auditLogs", title: "Recent actions", fields: [.init("detail", "Detail"), .init("action", "Action"), .init("adminUsername", "Admin"), .init("targetEmail", "Customer"), .init("createdAt", "Date")])]
        }
    }
}

struct AdminReportView: View {
    @EnvironmentObject private var session: AdminSession
    let report: AdminReport
    @State private var document: AdminValue?
    @State private var loading = false
    @State private var error: String?
    @State private var search = ""
    @State private var reaction = "All"
    @State private var refreshed: Date?
    @State private var analyticsPeriod = 30
    @State private var analyticsCSV: AdminCSVDocument?
    @State private var exportingAnalytics = false
    var body: some View {
        List {
            if let document {
                if report == .operations && !document["enabled"].flag {
                    ContentUnavailableView("Operations unavailable", systemImage: report.icon, description: Text("Request logging must be enabled on the server to show service health."))
                } else {
                    if !report.metrics.isEmpty {
                        Section("Overview") { AdminRecordRows(record: document, fields: report.metrics) }
                    }
                    if report == .analytics {
                        Section("Reporting period") {
                            Picker("Period", selection: $analyticsPeriod) { ForEach([7, 30, 90, 365], id: \.self) { Text($0 == 365 ? "12 months" : "\($0) days").tag($0) } }
                                .onChange(of: analyticsPeriod) { Task { await load() } }
                            Button("Export analytics CSV") { Task { await exportAnalytics() } }.disabled(loading)
                        }
                        Section("Loyalty tiers") {
                            ForEach(document["tierCounts"].object.keys.sorted(), id: \.self) { tier in LabeledContent(tier, value: document["tierCounts"][tier].text) }
                        }
                    }
                    if report == .taste { Picker("Reaction", selection: $reaction) { ForEach(["All", "Loved", "Not for me"], id: \.self) { Text($0) } }.pickerStyle(.segmented) }
                    ForEach(report.groups) { group in
                        let records = document[group.path].array.filter { row in
                            (search.isEmpty || group.fields.contains { row.at($0.path).text.localizedCaseInsensitiveContains(search) }) && (report != .taste || reaction == "All" || (reaction == "Loved") == (row["reaction"].text == "loved"))
                        }
                        Section(group.title) {
                            if records.isEmpty { Text("No matching records").foregroundStyle(.secondary) }
                            ForEach(Array(records.enumerated()), id: \.offset) { _, row in
                                DisclosureGroup(row.title) {
                                    AdminRecordRows(record: row, fields: group.fields)
                                    if !row["tags"].array.isEmpty { Text(row["tags"].array.map(\.text).joined(separator: " · ")).font(.caption) }
                                    if !row["email"].text.isEmpty { NavigationLink("Open customer") { AdminCustomerDetailView(email: row["email"].text, onChanged: {}) } }
                                }
                            }
                        }
                    }
                }
                if let refreshed { Section { Text("Refreshed \(refreshed.formatted(date: .abbreviated, time: .shortened))").font(.caption).foregroundStyle(.secondary) } }
            } else if loading { ProgressView("Loading \(report.rawValue.lowercased())…") }
            else { Button("Try Again") { Task { await load() } } }
        }.adminBackground().navigationTitle(report.rawValue).navigationBarTitleDisplayMode(.inline).searchable(text: $search)
        .task { if document == nil { await load() } }.refreshable { await load() }
        .toolbar { Button { Task { await load() } } label: { Image(systemName: "arrow.clockwise") }.disabled(loading).accessibilityLabel("Refresh report") }
        .safeAreaInset(edge: .bottom) { AdminFeedback(error: error, message: nil) }
        .fileExporter(isPresented: $exportingAnalytics, document: analyticsCSV, contentType: .commaSeparatedText, defaultFilename: "talla-analytics-\(analyticsPeriod)-days") { result in
            if case .failure(let failure) = result { error = failure.localizedDescription }
        }
    }
    @MainActor private func load() async {
        guard !loading else { return }; loading = true; error = nil; defer { loading = false }
        do {
            let endpoint = report == .analytics ? "/admin/api/analytics/summary?days=\(analyticsPeriod)" : report.endpoint
            document = try await session.api.document(endpoint); refreshed = .now
        }
        catch { self.error = error.localizedDescription; if case AdminAPIError.unauthorized = error { session.handle(error) } }
    }
    @MainActor private func exportAnalytics() async {
        do {
            let data = try await session.api.request("/admin/api/analytics/export?days=\(analyticsPeriod)")
            analyticsCSV = AdminCSVDocument(data: data); exportingAnalytics = true
        } catch { self.error = error.localizedDescription; if case AdminAPIError.unauthorized = error { session.handle(error) } }
    }
}

struct AdminNotificationComposer: View {
    @EnvironmentObject private var session: AdminSession
    @State private var document: AdminValue = .object([:])
    @State private var confirm = false
    @State private var sending = false
    @State private var error: String?
    @State private var message: String?
    @State private var audience = "All devices"
    @State private var email = ""
    @State private var confirmEid = false
    private let fields: [AdminField] = [.init("title", "Title", required: true), .init("body", "Message", .multiline, required: true), .init("url", "Optional destination link")]
    var body: some View {
        Form {
            Section("Audience") {
                Picker("Send to", selection: $audience) { Text("All devices").tag("All devices"); Text("One customer").tag("One customer") }
                if audience == "One customer" { TextField("Customer email", text: $email).textInputAutocapitalization(.never).keyboardType(.emailAddress).autocorrectionDisabled() }
            }
            Section("Seasonal campaigns") {
                Button("Review Eid Mubarak notification") { confirmEid = true }
            }
            Section("Bean bundle campaign") {
                Button("Load bean-bundle notification") {
                    document = .object([
                        "title": .string("Add one more bag and save"),
                        "body": .string("Buy coffee beans in a bundle and save up to 25% on the added bag. No code needed."),
                        "url": .string("talla://shop?category=coffee-beans")
                    ])
                }
                Text("Loads a ready-to-review message. Sending is still confirmed before delivery.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("Compose") { ForEach(fields) { AdminFieldRow(field: $0, document: $document) } }
            Section("Preview") {
                VStack(alignment: .leading, spacing: 8) {
                    Label("Talla Speciality", systemImage: "cup.and.saucer.fill").font(.caption).foregroundStyle(TallaAdminStyle.caramel)
                    Text(document["title"].text.isEmpty ? "Notification title" : document["title"].text).font(.headline)
                    Text(document["body"].text.isEmpty ? "Your message will appear here." : document["body"].text)
                }.padding(.vertical, 8)
            }
            Section {
                Text(audience == "All devices" ? "Audience: all eligible customer devices." : "Audience: devices registered to one customer.").font(.footnote).foregroundStyle(.secondary)
                Button(sending ? "Sending…" : "Review and Send") {
                    do {
                        document = try adminValidated(document, fields: fields)
                        if audience == "One customer" && !email.contains("@") { throw AdminAPIError.server("Enter a valid customer email address.") }
                        confirm = true
                    }
                    catch { self.error = error.localizedDescription }
                }
            }
        }.adminBackground().navigationTitle("Notifications").disabled(sending)
        .safeAreaInset(edge: .bottom) { AdminFeedback(error: error, message: message) }
        .confirmationDialog(audience == "All devices" ? "Send to all customer devices?" : "Send to this customer?", isPresented: $confirm, titleVisibility: .visible) {
            Button("Send Notification") { Task { await send() } }
        } message: { Text("\(document["title"].text)\n\n\(document["body"].text)\n\n\(audience == "One customer" ? email : "All eligible customer devices")\nThis sends immediately.") }
        .confirmationDialog("Send Eid push to all eligible customer devices?", isPresented: $confirmEid, titleVisibility: .visible) {
            Button("Send Eid Push") { Task { await sendEidCampaign() } }
        } message: { Text("Eid Mubarak from Talla\n\nEid Gifts and limited rewards are now available in the app.\n\nThis sends immediately to all eligible customer devices.") }
    }
    @MainActor private func send() async {
        sending = true; error = nil; message = nil; defer { sending = false }
        do {
            var payload = document
            let endpoint: String
            if audience == "One customer" { payload["email"] = .string(email.trimmingCharacters(in: .whitespacesAndNewlines)); endpoint = "/admin/api/notifications/push/send-to-customer" }
            else { endpoint = "/admin/api/notifications/push/send-all" }
            let response = try await session.api.document(endpoint, body: payload)
            guard response["configured"].flag else { throw AdminAPIError.server("Customer push is not configured. No notifications were sent.") }
            message = "Sent to \(response["sentCount"].text) of \(response["targetCount"].text) devices."
        } catch { self.error = error.localizedDescription; if case AdminAPIError.unauthorized = error { session.handle(error) } }
    }
    @MainActor private func sendEidCampaign() async {
        sending = true; error = nil; message = nil; defer { sending = false }
        do {
            let response = try await session.api.document("/admin/api/notifications/eid", body: .object([
                "title": .string("Eid Mubarak from Talla"),
                "body": .string("Eid Gifts and limited rewards are now available in the app.")
            ]))
            message = response["configured"].flag
                ? "Eid push sent to \(response["sentCount"].text) of \(response["targetCount"].text) devices."
                : "Push delivery is not configured. No notifications were sent."
        } catch { self.error = error.localizedDescription; if case AdminAPIError.unauthorized = error { session.handle(error) } }
    }
}

struct AdminSecurityView: View {
    @EnvironmentObject private var session: AdminSession
    @State private var users: [AdminValue] = []
    @State private var username = ""
    @State private var password = ""
    @State private var role = "support"
    @State private var error: String?
    @State private var message: String?
    @State private var busy = false
    @State private var passwordByUser: [String: String] = [:]
    private let roles = ["viewer", "support", "operations", "manager", "owner"]

    var body: some View {
        List {
            Section("Create admin user") {
                TextField("Username", text: $username).textInputAutocapitalization(.never).autocorrectionDisabled()
                SecureField("Password", text: $password)
                Picker("Role", selection: $role) { ForEach(roles, id: \.self) { Text($0.capitalized).tag($0) } }
                Button(busy ? "Working…" : "Create User") { Task { await createUser() } }.disabled(busy || username.trimmingCharacters(in: .whitespaces).isEmpty || password.isEmpty)
            }
            Section("Configured admins") {
                ForEach(Array(users.enumerated()), id: \.offset) { _, user in userEditor(user) }
                if users.isEmpty && !busy { ContentUnavailableView("No admin users", systemImage: "person.crop.circle.badge.questionmark") }
            }
        }
        .adminBackground().navigationTitle("Admin Security")
        .task { await load() }.refreshable { await load() }
        .safeAreaInset(edge: .bottom) { AdminFeedback(error: error, message: message) }
    }

    @ViewBuilder private func userEditor(_ user: AdminValue) -> some View {
        let name = user["username"].text
        VStack(alignment: .leading, spacing: 10) {
            Text(name).font(.headline)
            Text("\(user["activeSessions"].text) active session(s)" + (user["latestSessionExpiry"].text.isEmpty ? "" : " · latest expires \(user["latestSessionExpiry"].text)")).font(.caption).foregroundStyle(.secondary)
            Picker("Role", selection: Binding(get: { user["role"].text }, set: { value in Task { await updateUser(name, role: value, active: user["active"].flag, password: "") } })) {
                ForEach(roles, id: \.self) { Text($0.capitalized).tag($0) }
            }
            Toggle("Active", isOn: Binding(get: { user["active"] != .bool(false) }, set: { value in Task { await updateUser(name, role: user["role"].text, active: value, password: "") } }))
            SecureField("New password (12+ characters)", text: Binding(get: { passwordByUser[name, default: ""] }, set: { passwordByUser[name] = $0 }))
            Button("Save password") { Task { await updateUser(name, role: user["role"].text, active: user["active"] != .bool(false), password: passwordByUser[name, default: ""]) } }.disabled((passwordByUser[name] ?? "").isEmpty)
            Button("Revoke all sessions", role: .destructive) { Task { await revokeSessions(name) } }
        }.padding(.vertical, 5)
    }

    @MainActor private func load() async {
        busy = true; defer { busy = false }
        do { users = try await session.api.document("/admin/api/security")["users"].array }
        catch { self.error = error.localizedDescription; if case AdminAPIError.unauthorized = error { session.handle(error) } }
    }
    @MainActor private func createUser() async {
        busy = true; defer { busy = false }; error = nil; message = nil
        do {
            let payload: AdminValue = .object(["username": .string(username.trimmingCharacters(in: .whitespaces)), "password": .string(password), "role": .string(role), "action": .string("create")])
            _ = try await session.api.document("/admin/api/security/users", body: payload)
            username = ""; password = ""; message = "Admin user created."; await load()
        } catch { self.error = error.localizedDescription; if case AdminAPIError.unauthorized = error { session.handle(error) } }
    }
    @MainActor private func updateUser(_ name: String, role: String, active: Bool, password: String) async {
        do {
            _ = try await session.api.document("/admin/api/security/users", body: .object(["username": .string(name), "newRole": .string(role), "active": .bool(active), "password": .string(password), "action": .string("update")]))
            passwordByUser[name] = ""; message = "Updated \(name)."; await load()
        } catch { self.error = error.localizedDescription; if case AdminAPIError.unauthorized = error { session.handle(error) } }
    }
    @MainActor private func revokeSessions(_ name: String) async {
        do { let result = try await session.api.document("/admin/api/security/revoke-sessions", body: .object(["username": .string(name)])); message = "Revoked \(result["revoked"].text) session(s)."; await load() }
        catch { self.error = error.localizedDescription; if case AdminAPIError.unauthorized = error { session.handle(error) } }
    }
}

struct AdminNotificationHistoryView: View {
    @EnvironmentObject private var session: AdminSession
    @State private var items: [AdminValue] = []
    @State private var error: String?
    var body: some View {
        List {
            ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                VStack(alignment: .leading, spacing: 5) {
                    Text(item["detail"].text.isEmpty ? item["action"].text : item["detail"].text).font(.headline)
                    AdminRecordRows(record: item, fields: [.init("adminUsername", "Admin"), .init("targetEmail", "Customer"), .init("createdAt", "Date")])
                }.padding(.vertical, 5)
            }
            if items.isEmpty { ContentUnavailableView("No notification history", systemImage: "bell", description: Text("Sent customer notifications will appear here.")) }
        }
        .adminBackground().navigationTitle("Notification History")
        .task { await load() }.refreshable { await load() }
        .safeAreaInset(edge: .bottom) { AdminFeedback(error: error, message: nil) }
    }
    @MainActor private func load() async {
        do { let root = try await session.api.document("/admin/api/notifications/history"); items = root["notifications"].array }
        catch { self.error = error.localizedDescription; if case AdminAPIError.unauthorized = error { session.handle(error) } }
    }
}
