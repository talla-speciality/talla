import SwiftUI

struct AdminCustomerPreviewView: View {
    @EnvironmentObject private var session: AdminSession
    @State private var home: AdminValue?
    @State private var settings: AdminValue?
    @State private var events: AdminValue?
    @State private var loading = false
    @State private var error: String?
    @State private var previewTab = "Home"
    @State private var cartCount = 0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                if loading && home == nil {
                    ProgressView("Loading customer preview…")
                        .frame(maxWidth: .infinity, minHeight: 240)
                } else if let home, let settings {
                    phoneFrame {
                        previewHeader(home: home)
                        previewControls
                        announcement(settings: settings)
                        sectionPreview(settings: settings)
                        featured(home: home)
                        if let events, !events["events"].array.isEmpty {
                            eventPreview(events["events"].array)
                        }
                        previewFooter(settings: settings)
                    }
                    Text("Preview uses live configuration and catalog references. It does not create carts, sign in customers, or submit orders.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                } else {
                    ContentUnavailableView("Preview unavailable", systemImage: "eye.slash", description: Text(error ?? "Try refreshing the preview."))
                }
            }
            .padding(20)
        }
        .adminBackground()
        .navigationTitle("Customer Preview")
        .toolbar {
            Button { Task { await load() } } label: { Image(systemName: "arrow.clockwise") }
                .disabled(loading)
                .accessibilityLabel("Refresh customer preview")
        }
        .task { await load() }
        .refreshable { await load() }
        .safeAreaInset(edge: .bottom) { AdminFeedback(error: error, message: nil) }
    }

    private var previewControls: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Local preview interactions").font(.headline)
            Picker("Preview tab", selection: $previewTab) {
                ForEach(["Home", "Shop", "Brew", "Discover", "Account"], id: \.self) { Text($0).tag($0) }
            }
            .pickerStyle(.segmented)
            HStack {
                Label("Tab: \(previewTab)", systemImage: "rectangle.3.group")
                Spacer()
                Button {
                    cartCount += 1
                } label: {
                    Label("Add sample item (\(cartCount))", systemImage: "bag.badge.plus")
                }
                .buttonStyle(.borderedProminent)
                .tint(TallaAdminStyle.action)
            }
            Text("These actions stay inside the preview and never touch a customer account, cart, or order.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(12)
        .background(TallaAdminStyle.cream, in: RoundedRectangle(cornerRadius: 16))
    }

    @ViewBuilder private func phoneFrame<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 0, content: content)
            .padding(18)
            .background(TallaAdminStyle.background)
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).stroke(TallaAdminStyle.border, lineWidth: 1))
            .shadow(color: .black.opacity(0.12), radius: 18, y: 8)
    }

    private func previewHeader(home: AdminValue) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(home["heroEyebrow"].text.isEmpty ? "TALLA SPECIALITY" : home["heroEyebrow"].text)
                .font(.caption.weight(.bold)).tracking(2).foregroundStyle(TallaAdminStyle.caramel)
            Text(home["heroTitle"].text.isEmpty ? "Coffee, made personal." : home["heroTitle"].text)
                .font(.system(.largeTitle, design: .serif).weight(.bold))
            Text(home["heroSubtitle"].text).font(.subheadline).foregroundStyle(.secondary)
            if !home["heroBadge"].text.isEmpty { Text(home["heroBadge"].text).font(.caption.weight(.semibold)).padding(.horizontal, 10).padding(.vertical, 6).background(TallaAdminStyle.cream, in: Capsule()) }
            HStack {
                Text(home["primaryButtonTitle"].text.isEmpty ? "Shop now" : home["primaryButtonTitle"].text)
                    .font(.caption.weight(.bold)).foregroundStyle(.white).padding(.horizontal, 14).padding(.vertical, 10).background(TallaAdminStyle.action, in: Capsule())
                Text(home["secondaryButtonTitle"].text.isEmpty ? "Explore" : home["secondaryButtonTitle"].text)
                    .font(.caption.weight(.bold)).foregroundStyle(TallaAdminStyle.espresso).padding(.horizontal, 14).padding(.vertical, 10).background(TallaAdminStyle.cream, in: Capsule())
            }
        }
        .padding(.bottom, 8)
    }

    @ViewBuilder private func announcement(settings: AdminValue) -> some View {
        if settings.at("announcement.enabled").flag {
            VStack(alignment: .leading, spacing: 4) {
                Text(settings.at("announcement.title").text).font(.headline)
                Text(settings.at("announcement.message").text).font(.caption).foregroundStyle(.secondary)
            }.padding(14).frame(maxWidth: .infinity, alignment: .leading).background(TallaAdminStyle.cream, in: RoundedRectangle(cornerRadius: 16))
        }
    }

    private func sectionPreview(settings: AdminValue) -> some View {
        let sections = [
            ("Coffee Shelf", !settings.at("ui.hiddenHomeSections").array.contains { $0.text == "coffeeShelf" }),
            ("Quick drinks", settings.at("homeSections.showQuickDrinks").flag),
            ("Signature roasts", settings.at("homeSections.showSignatureRoasts").flag),
            ("Coffee Passport", settings.at("homeSections.showPassport").flag),
            ("CRMB by Talla", settings.at("homeSections.showCRMB").flag)
        ]
        return VStack(alignment: .leading, spacing: 10) {
            Text("Customer home sections").font(.headline)
            ForEach(sections, id: \.0) { title, enabled in
                HStack { Image(systemName: enabled ? "checkmark.circle.fill" : "eye.slash").foregroundStyle(enabled ? TallaAdminStyle.success : .secondary); Text(title); Spacer(); Text(enabled ? "Visible" : "Hidden").font(.caption).foregroundStyle(.secondary) }
            }
        }
    }

    private func featured(home: AdminValue) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Featured products").font(.headline)
            let ids = home["signatureRoastProductIDs"].array.map(\.text) + home["quickDrinkProductIDs"].array.map(\.text)
            if ids.isEmpty { Text("No products selected").font(.caption).foregroundStyle(.secondary) }
            else { Text(ids.prefix(10).joined(separator: " · ")).font(.caption).foregroundStyle(.secondary) }
        }
    }

    private func eventPreview(_ events: [AdminValue]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Seasonal events").font(.headline)
            ForEach(events.filter { $0["enabled"].flag }.prefix(3), id: \.objectID) { event in
                HStack { Image(systemName: event["symbol"].text.isEmpty ? "sparkles" : event["symbol"].text); Text(event["titleEN"].text); Spacer(); Text(event["badgeEN"].text).font(.caption).foregroundStyle(.secondary) }
            }
        }
    }

    private func previewFooter(settings: AdminValue) -> some View {
        HStack {
            Label(settings.at("fulfillment.pickupEnabled").flag ? "Pickup available" : "Pickup off", systemImage: "bag")
            Spacer()
            Label(settings.at("payments.cardEnabled").flag ? "Card enabled" : "Card off", systemImage: "creditcard")
        }.font(.caption).foregroundStyle(.secondary)
    }

    @MainActor private func load() async {
        guard !loading else { return }
        loading = true; error = nil
        defer { loading = false }
        do {
            async let homeTask = session.api.document("/admin/api/home/signature-roasts")
            async let settingsTask = session.api.document("/admin/api/app-settings")
            async let eventsTask = session.api.document("/admin/api/events")
            (home, settings, events) = try await (homeTask, settingsTask, eventsTask)
        } catch {
            self.error = error.localizedDescription
            if case AdminAPIError.unauthorized = error { session.handle(error) }
        }
    }
}
