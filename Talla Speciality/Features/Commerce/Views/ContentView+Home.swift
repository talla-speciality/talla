import Foundation
import SwiftUI
import StoreKit
#if canImport(Security)
import Security
#endif
#if canImport(UIKit)
import UIKit
#endif
#if canImport(AuthenticationServices)
import AuthenticationServices
#endif
#if canImport(CryptoKit)
import CryptoKit
#endif
#if canImport(UserNotifications)
import UserNotifications
#endif
#if canImport(WidgetKit)
import WidgetKit
#endif
#if canImport(PassKit)
import PassKit
#endif
#if canImport(PhotosUI)
import PhotosUI
#endif
#if canImport(SafariServices) && canImport(UIKit)
import SafariServices
import UIKit
#endif

extension ContentView {

    var homeView: some View {
        legacyHomeView
    }

    // The home screen is the customer's coffee control centre. These small,
    // data-backed shelves make the existing taste, brew, loyalty, and order
    // history useful before the customer starts browsing the catalogue.
    var savedTasteProfile: TasteProfileRecord {
        TasteProfileRecord(
            acidity: tasteProfileAcidity,
            sweetness: tasteProfileSweetness,
            body: tasteProfileBody,
            roast: tasteProfileRoast,
            temperature: tasteProfileTemperature,
            style: tasteProfileStyle
        )
    }

    var tasteProfileLabels: [String] {
        guard tasteProfileConfigured else { return [] }
        let profile = savedTasteProfile
        let labels: [(String, String)] = [
            (profile.acidity == "low" ? "taste_acidity_low" : profile.acidity == "high" ? "taste_acidity_high" : "taste_acidity_balanced", profile.acidity),
            (profile.sweetness == "subtle" ? "taste_sweetness_subtle" : "taste_sweetness_sweet", profile.sweetness),
            (profile.body == "light" ? "taste_body_light" : profile.body == "full" ? "taste_body_full" : "taste_body_balanced", profile.body),
            (profile.roast == "light" ? "taste_roast_light" : profile.roast == "dark" ? "taste_roast_dark" : "taste_roast_medium", profile.roast),
            (profile.temperature == "iced" ? "taste_temperature_iced" : "taste_temperature_hot", profile.temperature),
            (profile.style == "arabic" ? "taste_style_arabic" : "taste_style_modern", profile.style)
        ]
        return labels.map { AppLocalization.text($0.0, fallback: $0.1.capitalized) }
    }

    var homeTasteProfileTags: [String] {
        let memoryWords = tasteMemoryRecords
            .flatMap { [$0.reaction] + $0.tags }
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
            .filter { !$0.isEmpty }

        var tags: [String] = []
        let candidates: [(String, [String])] = [
            ("Bright", ["bright", "acid", "acidity", "fruity", "floral"]),
            ("Sweet", ["sweet", "caramel", "chocolate", "honey"]),
            ("Full body", ["body", "bold", "rich", "heavy"]),
            ("Light roast", ["light", "light roast"]),
            ("Iced", ["iced", "cold"]),
            ("Arabic coffee", ["arabic", "qahwa", "cardamom"])
        ]

        for (label, keywords) in candidates where keywords.contains(where: { keyword in
            memoryWords.contains(where: { $0.contains(keyword) })
        }) {
            tags.append(label)
        }

        tags.append(contentsOf: tasteProfileLabels)

        if tags.isEmpty, let firstRecommendation = recommendedProducts.first {
            let source = firstRecommendation.catalogClassificationText.lowercased()
            if source.contains("arabic") || source.contains("qahwa") {
                tags.append("Arabic coffee")
            } else if source.contains("fruit") || source.contains("floral") || source.contains("ethiopia") {
                tags.append("Bright")
            } else {
                tags.append("Balanced")
            }
        }

        return Array(tags.prefix(6))
    }

    var homeTasteProfileSummary: String {
        guard tasteProfileConfigured else {
            return AppLocalization.text("taste_profile_setup_detail", fallback: "Set your preferences so Talla can learn the cup you like.")
        }
        let tags = homeTasteProfileTags
        if tags.isEmpty {
            return AppLocalization.text("taste_profile_empty", fallback: "Tell us what you like and Talla will learn your cup.")
        }
        return tags.prefix(6).joined(separator: " · ")
    }

    var homeUsualProduct: Product? {
        reorderPrompt?.product ?? orderedProducts.first
    }

    var homeHasActiveOrder: Bool {
        orderHistory.contains { order in
            let status = order.status.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            return !["cancelled", "canceled", "refunded", "fulfilled", "delivered", "completed", "collected"].contains(status)
        }
    }

    var homeHasBrewHistory: Bool { !brewAgainHistoryItems.isEmpty }

    var homeDynamicSectionOrder: [String] {
        let fallback = ["coffeeShelf", "orderTracking", "brewAgain", "winter", "crmb", "quickDrinks", "signatureRoasts", "seasonalEvents", "announcement", "more"]
        let configured = remoteAppSettings?.ui?.homeSectionOrder ?? fallback
        let hidden = Set(remoteAppSettings?.ui?.hiddenHomeSections ?? [])
        let known = Set(fallback)
        let configuredOrder = configured.filter { known.contains($0) && !hidden.contains($0) }
        var prioritized: [String] = []
        if homeAnnouncementIsVisible && !hidden.contains("announcement") {
            prioritized.append("announcement")
        }
        if !hidden.contains("coffeeShelf") {
            prioritized.append("coffeeShelf")
        }
        if homeHasActiveOrder && !hidden.contains("orderTracking") { prioritized.append("orderTracking") }
        if homeHasBrewHistory && !hidden.contains("brewAgain") { prioritized.append("brewAgain") }
        if !hidden.contains("winter") && !homeWinterProducts.isEmpty { prioritized.append("winter") }
        if !hidden.contains("crmb"), remoteAppSettings?.homeSections.showCRMB != false, !homeCRMBProducts.isEmpty { prioritized.append("crmb") }
        if !hidden.contains("quickDrinks"), remoteAppSettings?.homeSections.showQuickDrinks != false, !homeNearYouProducts.isEmpty {
            prioritized.append("quickDrinks")
        }
        let remaining = configuredOrder + fallback.filter { !configuredOrder.contains($0) }
        return prioritized + remaining.filter { !prioritized.contains($0) && !hidden.contains($0) }
    }

    var homeAnnouncementIsVisible: Bool {
        guard let announcement = remoteAppSettings?.announcement else { return false }
        return announcement.enabled
            && !announcement.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !announcement.message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var homePurchasedCoffeeProducts: [Product] {
        cachedHomePurchasedCoffeeProducts
    }

    func homeAvailableBagCount(for product: Product) -> Int {
        cachedHomeBagCounts[product.id, default: 0]
    }

    @MainActor
    func refreshHomeShelfCache() {
        let inventory = coffeeData.inventory()
        let lotsByID = Dictionary(uniqueKeysWithValues: coffeeData.beanLots().map { ($0.id, $0) })
        let catalogCoffee = products.filter {
            ["coffee-beans", "arabic-coffee-beans"].contains($0.categoryKey.lowercased())
        }

        var bagCounts: [String: Int] = [:]
        var visibleProductIDs = Set<String>()
        for bag in inventory where bag.remainingQuantityGrams > 0 {
            let lot = bag.lotID.flatMap { lotsByID[$0] }
            let product = lot?.productID.flatMap { productID in
                catalogCoffee.first { $0.id == productID }
            } ?? catalogCoffee.first { product in
                product.name.localizedCaseInsensitiveCompare(bag.productName) == .orderedSame
            }
            guard let product else { continue }

            let variant = lot?.variantID.flatMap { variantID in
                product.variants.first {
                    $0.id == variantID || $0.id.hasSuffix("/\(variantID)") || variantID.hasSuffix("/\($0.id)")
                }
            }
            let unitGrams = max(variant?.weightGrams ?? product.defaultVariant?.weightGrams ?? bag.initialQuantityGrams, 1)
            bagCounts[product.id, default: 0] += max(1, Int(ceil(bag.remainingQuantityGrams / unitGrams)))
            visibleProductIDs.insert(product.id)
        }

        cachedHomeBagCounts = bagCounts
        cachedHomePurchasedCoffeeProducts = catalogCoffee.filter { visibleProductIDs.contains($0.id) }
    }

    var homeFreshRoastProducts: [Product] {
        let freshCutoff = Calendar.current.date(byAdding: .day, value: -7, to: .now) ?? .distantPast
        return products
            .filter { product in
                product.isAvailableForSale
                    && ["coffee-beans", "arabic-coffee-beans"].contains(product.categoryKey.lowercased())
                    && product.roastDate.map { $0 >= freshCutoff && $0 <= .now } == true
            }
            .sorted { ($0.roastDate ?? .distantPast) > ($1.roastDate ?? .distantPast) }
            .prefix(4)
            .map { $0 }
    }

    var homeNearYouProducts: [Product] {
        let availableDrinks = quickDrinkProducts
        if !availableDrinks.isEmpty { return Array(availableDrinks.prefix(4)) }
        return Array(products.filter { $0.isAvailableForSale && $0.categoryKey == "ready-made-drinks" }.prefix(4))
    }

    var homeNearYouTitle: String {
        guard let city = preferredAddress?.city.trimmingCharacters(in: .whitespacesAndNewlines), !city.isEmpty else {
            return AppLocalization.text("talla_express", fallback: "Talla Express")
        }
        return AppLocalization.text("near_you_now", fallback: "Near you now")
    }

    var homeNearYouDetail: String {
        guard let city = preferredAddress?.city.trimmingCharacters(in: .whitespacesAndNewlines), !city.isEmpty else {
            return AppLocalization.text("available_to_order", fallback: "Available to order")
        }
        return String(format: AppLocalization.text("order_in_city_format", fallback: "Order for %@"), city)
    }

    var homeWinterProducts: [Product] {
        let matching = products.filter { product in
            product.isAvailableForSale && ProductCatalogRules.matchesShopCategory(
                "winter", productCategory: product.categoryKey, name: product.name, handle: product.handle
            )
        }
        let chocolate = matching.filter { ProductCatalogRules.isHotChocolate(categoryKey: $0.categoryKey, name: $0.name, handle: $0.handle) }
        let otherWinterProducts = matching.filter { !ProductCatalogRules.isHotChocolate(categoryKey: $0.categoryKey, name: $0.name, handle: $0.handle) }
        return Array((chocolate + otherWinterProducts).prefix(4))
    }

    @ViewBuilder
    var homeUsualRow: some View {
        if let product = homeUsualProduct {
            Button {
                quickBuyDrink(product)
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "cup.and.saucer.fill")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(readableBrandGoldColor)
                    Text(AppLocalization.text("your_usual", fallback: "Your usual"))
                        .font(labelFont(size: 10, weight: .bold))
                        .foregroundColor(primaryTextColor)
                    Text(customerFacingProductName(for: product))
                        .font(bodyFont(size: 11))
                        .foregroundColor(secondaryTextColor)
                        .lineLimit(1)
                    Spacer(minLength: 4)
                    Image(systemName: "arrow.right")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(readableBrandGoldColor)
                }
                .padding(.vertical, 8)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 20)
            .padding(.bottom, 8)
        }
    }

    var homeCoffeeAICard: some View {
        Button {
            openCoffeeConcierge()
        } label: {
            HStack(spacing: 14) {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: "cup.and.saucer.fill")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 36, height: 36)
                        .background(TallaTheme.Colors.accent, in: Circle())
                    Image(systemName: "sparkle")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundColor(readableBrandGoldColor)
                        .padding(3)
                        .background(cardFillColor, in: Circle())
                        .offset(x: 3, y: -3)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(AppLocalization.text("coffee_ai_home_title", fallback: "Ask Talla AI"))
                        .font(labelFont(size: 11, weight: .bold))
                        .tracking(appLanguage.layoutDirection == .rightToLeft ? 0 : 1.3)
                        .textCase(.uppercase)
                        .foregroundColor(primaryTextColor)
                    Text(AppLocalization.text("coffee_ai_home_detail", fallback: "Get help with brewing, beans, recipes, and equipment."))
                        .font(bodyFont(size: 12))
                        .foregroundColor(secondaryTextColor)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(isRunningConcierge ? "Talla is thinking…" : "Ask anything about your next cup")
                        .font(labelFont(size: 9, weight: .semibold))
                        .foregroundColor(readableBrandGoldColor)
                }

                Spacer(minLength: 8)
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(readableBrandGoldColor)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(cardFillColor)
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(TallaTheme.Colors.accent.opacity(isLightAppearance ? 0.38 : 0.28), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 18)
        .padding(.bottom, 10)
        .accessibilityIdentifier("home.coffeeAI")
    }

    var homeTallaCompanionButton: some View {
        Button {
            openCoffeeConcierge()
        } label: {
            HStack(spacing: 10) {
                TallaCompanionView(isThinking: isRunningConcierge, size: 25)

                VStack(alignment: .leading, spacing: 1) {
                    Text("Ask Talla")
                        .font(labelFont(size: 10, weight: .bold))
                        .foregroundColor(primaryTextColor)
                    Text("Your coffee companion")
                        .font(bodyFont(size: 10))
                        .foregroundColor(secondaryTextColor)
                }

                Spacer(minLength: 4)

                Image(systemName: "arrow.up.right")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(readableBrandGoldColor)
            }
            .padding(.horizontal, 13)
            .padding(.vertical, 8)
            .background(cardFillColor)
            .overlay(
                Capsule(style: .continuous)
                    .stroke(TallaTheme.Colors.accent.opacity(isLightAppearance ? 0.24 : 0.18), lineWidth: 1)
            )
            .clipShape(Capsule(style: .continuous))
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 20)
        .padding(.vertical, 6)
        .accessibilityLabel("Open Talla coffee companion")
        .accessibilityIdentifier("home.tallaCompanion")
    }

    func openTasteProfileEditor() {
        openShop()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
            isCoffeeQuizExpanded = true
        }
    }

    var legacyHomeView: some View {
        VStack(spacing: 0) {
            ForEach(homeDynamicSectionOrder, id: \.self) { section in
                homeSectionView(section)
            }

        }
    }

    var homeSectionOrder: [String] {
        homeDynamicSectionOrder
    }

    @ViewBuilder
    func homeSectionView(_ section: String) -> some View {
        switch section {
        case "coffeeShelf": homePurchasedCoffeeShelf
        case "orderTracking": homeActiveOrderCard
        case "brewAgain": homeBrewAgainCard
        case "winter": winterCollection
        case "crmb":
            if remoteAppSettings?.homeSections.showCRMB != false { homeCRMBSection }
        case "quickDrinks":
            if remoteAppSettings?.homeSections.showQuickDrinks != false { homeQuickDrinks }
        case "signatureRoasts":
            if remoteAppSettings?.homeSections.showSignatureRoasts != false { featuredProducts }
        case "seasonalEvents": seasonalEventsSection
        case "announcement": appAnnouncementCard
        case "more":
            appMoreHomeSections
        default: EmptyView()
        }
    }

    var homeCRMBProducts: [Product] {
        products.filter { product in
            product.isPurchasable && ProductCatalogRules.matchesShopCategory("desserts", productCategory: product.categoryKey, name: product.name, handle: product.handle)
        }
        .sorted { left, right in
            if left.isAvailableForSale != right.isAvailableForSale { return left.isAvailableForSale }
            return left.name.localizedCaseInsensitiveCompare(right.name) == .orderedAscending
        }
    }

    @ViewBuilder
    var homeCRMBSection: some View {
        if !homeCRMBProducts.isEmpty {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .lastTextBaseline, spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        Label("CRMB by Talla", systemImage: "birthday.cake.fill")
                            .font(labelFont(size: 9, weight: .bold))
                            .tracking(appLanguage.layoutDirection == .rightToLeft ? 0 : 1.8)
                            .textCase(.uppercase)
                            .foregroundColor(readableBrandGoldColor)
                        Text(AppLocalization.text("crmb_home_title", fallback: "Sweet pairings for your coffee"))
                            .font(titleFont(size: isCompact ? 21 : 23))
                            .foregroundColor(primaryTextColor)
                    }
                    Spacer(minLength: 8)
                    Button { openShop(category: "desserts") } label: {
                        Text(AppLocalization.text("see_all", fallback: "See All"))
                            .font(labelFont(size: 9, weight: .bold))
                            .tracking(appLanguage.layoutDirection == .rightToLeft ? 0 : 1.2)
                            .textCase(.uppercase)
                            .foregroundColor(readableBrandGoldColor)
                    }
                    .buttonStyle(.plain)
                }
                Text(AppLocalization.text("crmb_home_detail", fallback: "Fresh bakery picks, desserts, and treats made to share with a Talla cup."))
                    .font(bodyFont(size: 13))
                    .foregroundColor(secondaryTextColor)
                    .fixedSize(horizontal: false, vertical: true)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: 12) {
                        ForEach(Array(homeCRMBProducts.prefix(6))) { product in
                            quickDrinkCard(product)
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 2)
                }
                .padding(.horizontal, -18)
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 14)
            .onAppear {
                TallaTelemetry.shared.track("crmb_home_section_viewed", properties: [
                    "product_count": String(homeCRMBProducts.count)
                ])
            }
        }
    }

    @ViewBuilder
    var homeActiveOrderCard: some View {
        if let order = orderHistory.first(where: { order in
            let status = order.status.lowercased()
            return !["cancelled", "canceled", "refunded", "fulfilled", "delivered", "completed", "collected"].contains(status)
        }) {
            Button { openAccountOrder(order.id) } label: {
                HStack(spacing: 12) {
                    Image(systemName: "shippingbox.fill")
                        .foregroundColor(readableBrandGoldColor)
                        .frame(width: 34, height: 34)
                        .background(TallaTheme.Colors.accent.opacity(0.14), in: Circle())
                    VStack(alignment: .leading, spacing: 3) {
                        Text(AppLocalization.text("track_order", fallback: "Track your order"))
                            .font(titleFont(size: 16))
                            .foregroundColor(primaryTextColor)
                        Text("#\(order.id.suffix(8)) · \(order.status.capitalized)")
                            .font(bodyFont(size: 12))
                            .foregroundColor(secondaryTextColor)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 8)
                    Image(systemName: appLanguage.layoutDirection == .rightToLeft ? "arrow.left" : "arrow.right")
                        .foregroundColor(readableBrandGoldColor)
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(cardFillColor, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(TallaTheme.Colors.ink.opacity(0.12), lineWidth: 1))
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("home.activeOrder.\(order.id)")
            .padding(.horizontal, 18)
            .padding(.bottom, 14)
        }
    }

    @ViewBuilder
    var homeBrewAgainCard: some View {
        if let recipe = brewAgainHistoryItems.first {
            Button { openBrewing() } label: {
                HStack(spacing: 12) {
                    Image(systemName: "drop.fill")
                        .foregroundColor(readableBrandGoldColor)
                        .frame(width: 34, height: 34)
                        .background(TallaTheme.Colors.accent.opacity(0.14), in: Circle())
                    VStack(alignment: .leading, spacing: 3) {
                        Text(AppLocalization.text("brew_again", fallback: "Brew Again"))
                            .font(titleFont(size: 16))
                            .foregroundColor(primaryTextColor)
                        Text(recipe.title)
                            .font(bodyFont(size: 12))
                            .foregroundColor(secondaryTextColor)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 8)
                    Image(systemName: "play.fill")
                        .foregroundColor(readableBrandGoldColor)
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(cardFillColor, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(TallaTheme.Colors.ink.opacity(0.12), lineWidth: 1))
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 18)
            .padding(.bottom, 14)
        }
    }

    @ViewBuilder
    var appMoreHomeSections: some View {
        homeMoreSectionsToggle
        if isHomeMoreExpanded {
            Group {
                if remoteAppSettings?.homeSections.showFunPick != false { homeSurprisePick }
                if remoteAppSettings?.homeSections.showPassport != false { tallaPassportSection }
                homeRecentlyViewedShelf
            }
            .transition(.opacity.combined(with: .move(edge: .top)))
        }
    }

    @ViewBuilder
    var winterCollection: some View {
        let winterProducts = homeWinterProducts
        if !winterProducts.isEmpty {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .lastTextBaseline, spacing: 12) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(AppLocalization.text("winter_collection_eyebrow", fallback: "Seasonal at Talla"))
                            .font(labelFont(size: 10, weight: .semibold))
                            .tracking(AppLocalization.letterSpacing(3))
                            .textCase(.uppercase)
                            .foregroundColor(readableBrandGoldColor)
                        Text(AppLocalization.text("winter_collection_title", fallback: "Winter favourites"))
                            .font(displayFont(size: 24))
                            .foregroundColor(primaryTextColor)
                    }
                    Spacer(minLength: 12)
                    Button {
                        openShop(category: "winter")
                    } label: {
                        Label(AppLocalization.text("browse_winter", fallback: "Browse winter"), systemImage: "arrow.forward")
                            .font(labelFont(size: 11, weight: .bold))
                            .textCase(.uppercase)
                            .foregroundColor(readableBrandGoldColor)
                    }
                    .buttonStyle(.plain)
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: 12) {
                        ForEach(winterProducts) { product in
                            shelfProductCard(product, width: isCompact ? 150 : 164)
                        }
                    }
                }
                .scrollClipDisabled()
            }
            .padding(.horizontal, 18)
            .padding(.top, 4)
            .padding(.bottom, 20)
        }
    }

    @ViewBuilder
    var homePurchasedCoffeeShelf: some View {
        if !homePurchasedCoffeeProducts.isEmpty {
            ZStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 0) {
                    HStack(alignment: .center, spacing: 12) {
                        Text("My coffee shelf")
                            .font(.system(size: isCompact ? 17 : 19, weight: .bold))
                            .foregroundColor(Color(hex: 0xFFF1DA))
                            .shadow(color: .black.opacity(0.48), radius: 3, x: 0, y: 1)

                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 7)
                    .background(walnutShelfSurface(tint: Color(hex: 0x6A3B1F), tintOpacity: 0.12))
                    .overlay(Rectangle().fill(Color.white.opacity(0.16)).frame(height: 1), alignment: .top)
                    .overlay(Rectangle().fill(Color(hex: 0x24140D).opacity(0.58)).frame(height: 2), alignment: .bottom)

                    ZStack(alignment: .bottom) {
                        walnutShelfSurface(tint: TallaTheme.Colors.ink, tintOpacity: 0.16)

                        LinearGradient(
                            colors: [Color(hex: 0x24140D).opacity(0.30), .clear],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                        .frame(height: 24)
                        .frame(maxHeight: .infinity, alignment: .top)
                        .allowsHitTesting(false)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(alignment: .bottom, spacing: isCompact ? 12 : 20) {
                                ForEach(homePurchasedCoffeeProducts) { product in
                                    homePurchasedCoffeeBagCard(product)
                                }
                            }
                            .padding(.horizontal, 14)
                            .frame(height: isCompact ? 118 : 134, alignment: .bottom)
                        }
                        .frame(height: isCompact ? 118 : 134, alignment: .bottom)
                        .scrollClipDisabled()
                    }
                    .frame(height: isCompact ? 118 : 134)

                    VStack(spacing: 0) {
                        Rectangle()
                            .fill(Color(hex: 0xD9B181))
                            .frame(height: 6)
                            .overlay(Rectangle().fill(Color.white.opacity(0.20)).frame(height: 1), alignment: .top)
                            .shadow(color: .black.opacity(0.38), radius: 5, y: -3)
                        walnutShelfSurface(tint: TallaTheme.Colors.ink, tintOpacity: 0.06)
                            .frame(height: isCompact ? 14 : 17)
                            .overlay(Rectangle().fill(Color.black.opacity(0.28)).frame(height: 2), alignment: .bottom)
                    }
                }
                .background(walnutShelfSurface(tint: TallaTheme.Colors.ink, tintOpacity: 0.10))
            }
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Color(hex: 0xD8AE7C).opacity(0.55), lineWidth: 0.8))
            .shadow(color: .black.opacity(isLightAppearance ? 0.16 : 0.32), radius: 10, y: 5)
            .padding(.horizontal, 18)
            .padding(.bottom, 14)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("home.purchasedCoffeeShelf")
        }
    }

    func walnutShelfSurface(tint: Color, tintOpacity: Double) -> some View {
        GeometryReader { geometry in
            Image("CoffeeShelfWalnut")
                .resizable()
                .scaledToFill()
                .frame(width: geometry.size.width, height: geometry.size.height)
                .clipped()
                .overlay(tint.opacity(tintOpacity))
        }
        .allowsHitTesting(false)
    }

    func shelfBagImage(for product: Product) -> some View {
        ZStack {
            if let imageURL = product.imageURL {
                AsyncImage(url: imageURL, transaction: Transaction(animation: nil)) { phase in
                    switch phase {
                    case .empty:
                        ProgressView().tint(TallaTheme.Colors.brand)
                    case .success(let image):
                        image
                            .resizable()
                            .interpolation(.high)
                            .scaledToFill()
                    case .failure:
                        Image(systemName: "bag.fill")
                            .font(.system(size: 28, weight: .light))
                            .foregroundColor(TallaTheme.Colors.brand.opacity(0.72))
                    @unknown default:
                        EmptyView()
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
            } else {
                Image(systemName: "bag.fill")
                    .font(.system(size: 28, weight: .light))
                    .foregroundColor(TallaTheme.Colors.brand.opacity(0.72))
            }
        }
        .contentShape(Rectangle())
    }

    func homePurchasedCoffeeBagCard(_ product: Product) -> some View {
        let availableBagCount = homeAvailableBagCount(for: product)

        return Button {
            if let coffee = coffeeData.inventory().first(where: { shelfProduct(for: $0)?.id == product.id && $0.remainingQuantityGrams > 0 }) {
                selectedCoffeeShelfID = coffee.id
            } else {
                recordRecentlyViewed(product)
                selectedProduct = product
            }
        } label: {
            ZStack(alignment: .topTrailing) {
                ZStack(alignment: .topTrailing) {
                    shelfBagImage(for: product)
                        .frame(width: isCompact ? 76 : 88, height: isCompact ? 92 : 106)
                        .scaleEffect(1.06, anchor: .bottom)
                        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                        .shadow(color: .black.opacity(0.30), radius: 6, x: 1, y: 4)
                        .offset(y: 10)

                    if availableBagCount > 1 {
                        Text(availableBagCount > 99 ? "99+" : "\(availableBagCount)")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .frame(minWidth: 23, minHeight: 23)
                            .padding(.horizontal, availableBagCount > 99 ? 3 : 0)
                            .background(Color(hex: 0xE53B36), in: Capsule())
                            .overlay(Capsule().stroke(Color.white.opacity(0.88), lineWidth: 1.5))
                            .shadow(color: .black.opacity(0.28), radius: 3, y: 2)
                            .offset(x: isCompact ? 3 : 5, y: -3)
                            .accessibilityLabel("\(availableBagCount) bags remaining")
                    }
                }
            }
        }
        .buttonStyle(CoffeeShelfButtonStyle())
        .accessibilityIdentifier("home.purchasedCoffeeShelf.bag.\(product.id)")
        .accessibilityLabel(
            availableBagCount > 1
                ? "\(customerFacingProductName(for: product)), \(availableBagCount) bags remaining"
                : customerFacingProductName(for: product)
        )
        .frame(width: isCompact ? 92 : 104, alignment: .bottom)
    }

    func shelfProduct(for coffee: CoffeeInventoryRecord) -> Product? {
        if let lotID = coffee.lotID,
           let productID = coffeeData.beanLots().first(where: { $0.id == lotID })?.productID,
           let product = products.first(where: { $0.id == productID }) {
            return product
        }
        return products.first {
            ["coffee-beans", "arabic-coffee-beans"].contains($0.categoryKey.lowercased())
                && $0.name.localizedCaseInsensitiveCompare(coffee.productName) == .orderedSame
        }
    }

    func shelfExactReorderVariant(for coffee: CoffeeInventoryRecord, product: Product) -> Product.Variant? {
        guard product.isAvailableForSale,
              let lotID = coffee.lotID,
              let lot = coffeeData.beanLots().first(where: { $0.id == lotID }),
              lot.productID == product.id,
              let variantID = lot.variantID else { return nil }
        return product.variants.first {
            ($0.id == variantID || $0.id.hasSuffix("/\(variantID)")) && $0.isAvailableForSale
        }
    }

    func shelfBestRecipe(for coffee: CoffeeInventoryRecord) -> BrewRecipeRecord? {
        brewAgainHistoryItems
            .filter { $0.coffeeID == coffee.id }
            .sorted { lhs, rhs in
                let lhsScore = lhs.title.localizedCaseInsensitiveContains("best") ? 1 : 0
                let rhsScore = rhs.title.localizedCaseInsensitiveContains("best") ? 1 : 0
                return lhsScore == rhsScore ? lhs.id.uuidString > rhs.id.uuidString : lhsScore > rhsScore
            }
            .first
    }

    func shelfFreshness(for coffee: CoffeeInventoryRecord) -> (title: String, color: Color, detail: String) {
        let guidance = CoffeeRoastAgeGuidance.evaluate(roastDate: coffee.roastDate, preferredDays: preferredRoastAgeDays)
        guard let days = guidance.daysSinceRoast else {
            return (
                AppLocalization.text("shelf_roast_date_unknown", fallback: "Roast date unknown"),
                TallaTheme.Colors.brand,
                AppLocalization.text("shelf_add_roast_date_age", fallback: "Add a roast date to track this bag's age.")
            )
        }
        let detail = String(format: AppLocalization.text("shelf_roast_age_detail", fallback: "%d days since roast · your reminder is %d days"), days, guidance.preferredDays)
        return guidance.status == .review
            ? (AppLocalization.text("shelf_review_roast_age", fallback: "Review this bag's roast age"), .orange, detail)
            : (AppLocalization.text("shelf_within_roast_preference", fallback: "Within your roast-age preference"), TallaTheme.Colors.brand, detail)
    }

    @ViewBuilder
    func coffeeShelfDetailSheet(coffeeID: UUID) -> some View {
        if let coffee = coffeeData.inventory().first(where: { $0.id == coffeeID }) {
            let product = shelfProduct(for: coffee)
            let displayedOpenedAt = coffee.openedAt ?? (coffeeShelfOpenedCoffeeID == coffeeID ? coffeeShelfOpenedAt : nil)
            let freshness = shelfFreshness(for: coffee)
            let recipe = shelfBestRecipe(for: coffee)
            let shelfTitle = product.map { customerFacingProductName(for: $0) } ?? coffee.productName
            let replacement = coffee.lotID.flatMap { lotID in
                coffeeData.beanLots().first(where: { $0.id == lotID }).flatMap { coffeeData.recommendation(for: $0, in: products) }
            }

            NavigationStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        HStack(alignment: .top, spacing: 14) {
                            if let product {
                                shelfBagImage(for: product)
                                    .frame(width: 92, height: 92)
                                    .background(cardFillColor, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                            } else {
                                ZStack {
                                    Image("Logo")
                                        .resizable()
                                        .renderingMode(.template)
                                        .scaledToFit()
                                        .padding(27)
                                        .foregroundColor(readableBrandGoldColor)
                                }
                                .frame(width: 92, height: 92)
                                .background(TallaTheme.Colors.brand.opacity(0.12), in: RoundedRectangle(cornerRadius: 18))
                            }
                            VStack(alignment: .leading, spacing: 6) {
                                Text(shelfTitle)
                                    .font(displayFont(size: 24))
                                    .foregroundColor(primaryTextColor)
                                Text(coffee.roaster.isEmpty ? coffee.origin : "\(coffee.roaster) · \(coffee.origin)")
                                    .font(bodyFont(size: 13))
                                    .foregroundColor(secondaryTextColor)
                                Label(freshness.title, systemImage: "circle.fill")
                                    .font(labelFont(size: 11, weight: .bold))
                                    .foregroundColor(freshness.color)
                            }
                        }

                        HStack(spacing: 10) {
                            shelfMetric(title: "Remaining", value: "\(coffee.estimatedBrews()) brews")
                            if let roastDate = coffee.roastDate {
                                shelfMetric(title: AppLocalization.text("shelf_roasted", fallback: "Roasted"), value: roastDate.formatted(date: .abbreviated, time: .omitted))
                            } else if let displayedOpenedAt {
                                shelfMetric(title: AppLocalization.text("shelf_opened", fallback: "Opened"), value: displayedOpenedAt.formatted(date: .abbreviated, time: .omitted))
                            }
                        }

                        Text("\(Int(coffee.remainingQuantityGrams.rounded())) g left · \(freshness.detail)")
                            .font(bodyFont(size: 13))
                            .foregroundColor(secondaryTextColor)
                        if let displayedOpenedAt, coffee.roastDate != nil {
                            Text(String(format: AppLocalization.text("shelf_opened_on", fallback: "Opened %@"), displayedOpenedAt.formatted(date: .abbreviated, time: .omitted)))
                                .font(bodyFont(size: 12))
                                .foregroundColor(secondaryTextColor)
                        }

                        let remainingFraction = min(max(coffee.remainingQuantityGrams / max(coffee.initialQuantityGrams, 1), 0), 1)
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(AppLocalization.text("coffee_remaining", fallback: "Coffee remaining"))
                                Spacer()
                                Text("\(Int((remainingFraction * 100).rounded()))%")
                            }
                            .font(labelFont(size: 10, weight: .semibold))
                            .foregroundColor(secondaryTextColor)
                            GeometryReader { proxy in
                                Capsule()
                                    .fill(TallaTheme.Colors.accent.opacity(0.14))
                                    .overlay(alignment: .leading) {
                                        Capsule()
                                            .fill(freshness.color)
                                            .frame(width: proxy.size.width * remainingFraction)
                                    }
                            }
                            .frame(height: 7)
                        }

                        if displayedOpenedAt == nil {
                            Button {
                                do {
                                    try coffeeData.markOpened(coffee.id, date: .now)
                                    coffeeShelfOpenedCoffeeID = coffee.id
                                    coffeeShelfOpenedAt = .now
                                    coffeeShelfRefreshToken &+= 1
                                    showToast(message: "Coffee bag marked as opened today")
                                } catch {
                                    showToast(message: "This coffee bag could not be updated. Please try again.")
                                }
                            } label: {
                                Label("Mark as opened today", systemImage: "calendar.badge.plus")
                            }
                            .buttonStyle(.tallaSecondary)
                        }

                        VStack(alignment: .leading, spacing: 10) {
                            Label("Best recipe", systemImage: "sparkles")
                                .font(titleFont(size: 17))
                                .foregroundColor(primaryTextColor)
                            if let recipe {
                                Text(recipe.title)
                                    .font(titleFont(size: 20))
                                    .foregroundColor(primaryTextColor)
                                Text(recipe.detail)
                                    .font(bodyFont(size: 13))
                                    .foregroundColor(secondaryTextColor)
                            } else {
                                Text("Start with a balanced 1:16 brew and Talla will save your best version here.")
                                    .font(bodyFont(size: 13))
                                    .foregroundColor(secondaryTextColor)
                            }
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(cardFillColor)
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                            if let product {
                                Button {
                                    selectedCoffeeShelfID = nil
                                    startBrewing(product: product, useRecommendedRecipe: true, shelfCoffeeID: coffee.id)
                                } label: {
                                    Label("Brew again", systemImage: "arrow.triangle.2.circlepath")
                                        .lineLimit(2)
                                        .multilineTextAlignment(.center)
                                        .frame(maxWidth: .infinity, minHeight: 48)
                                }
                                .buttonStyle(.tallaPrimary)

                                Button {
                                    selectedCoffeeShelfID = nil
                                    openCoffeeConcierge(requestOverride: coffeeCoachPrompt(for: product, coffee: coffee, recipe: recipe))
                                } label: {
                                    Label(AppLocalization.text("improve_this_brew", fallback: "Improve this brew"), systemImage: "wand.and.stars")
                                        .lineLimit(2)
                                        .multilineTextAlignment(.center)
                                        .frame(maxWidth: .infinity, minHeight: 48)
                                }
                                .buttonStyle(.tallaSecondary)
                            }
                        }

                        if let product, let variant = shelfExactReorderVariant(for: coffee, product: product) {
                            Button {
                                selectedVariantIDs[product.id] = variant.id
                                addToCart(product: product)
                                selectedCoffeeShelfID = nil
                            } label: {
                                Label("Reorder this coffee", systemImage: "cart.badge.plus")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.tallaPrimary)
                        }

                        if let replacement, replacement.product.id != product?.id {
                            Button {
                                addToCart(product: replacement.product)
                                selectedCoffeeShelfID = nil
                            } label: {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text("Closest replacement")
                                        .font(labelFont(size: 11, weight: .bold))
                                    Text(customerFacingProductName(for: replacement.product))
                                        .font(titleFont(size: 15))
                                    Text(replacement.reason)
                                        .font(bodyFont(size: 12))
                                        .foregroundColor(secondaryTextColor)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .buttonStyle(.tallaSecondary)
                        }

                        if coffee.estimatedBrews() <= 3 && coffee.remainingQuantityGrams > 0 {
                            Label("We’ll only remind you when this bag is down to about three brews.", systemImage: "bell.badge")
                                .font(bodyFont(size: 12))
                                .foregroundColor(secondaryTextColor)
                        }
                    }
                    .padding(20)
                }
                .navigationTitle("My coffee shelf")
                .navigationBarTitleDisplayMode(.inline)
            }
            .id("coffee-shelf-detail-\(coffeeID.uuidString)-\(coffeeShelfRefreshToken)")
            .presentationDetents([.medium, .large])
        } else {
            ProgressView()
        }
    }

    func coffeeCoachPrompt(for product: Product, coffee: CoffeeInventoryRecord, recipe: BrewRecipeRecord?) -> String {
        var context = [
            "Help me improve my brew for \(customerFacingProductName(for: product)).",
            "Coffee origin: \(coffee.origin.isEmpty ? "unknown" : coffee.origin)."
        ]
        if let recipe { context.append("Saved recipe: \(recipe.title) — \(recipe.detail).") }
        let history = coffeeData.brewCoachHistoryContext(limit: 4).trimmingCharacters(in: .whitespacesAndNewlines)
        if !history.isEmpty { context.append("Recent brew context: \(history)") }
        context.append("Suggest one practical change at a time.")
        return context.joined(separator: " ")
    }

    func shelfMetric(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased()).font(labelFont(size: 10, weight: .bold)).foregroundColor(tertiaryTextColor)
            Text(value).font(titleFont(size: 15)).foregroundColor(primaryTextColor).lineLimit(2).minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(elevatedSurfaceColor.opacity(0.72), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    var homeMoreSectionsToggle: some View {
        Button {
            withAnimation(.easeInOut(duration: 0.22)) {
                isHomeMoreExpanded.toggle()
            }
        } label: {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(AppLocalization.text("more_from_talla", fallback: "More from Talla"))
                        .font(titleFont(size: 17))
                        .foregroundColor(primaryTextColor)
                    Text(AppLocalization.text("more_from_talla_summary", fallback: "Surprise picks, passport, and recent discoveries"))
                        .font(bodyFont(size: 12))
                        .foregroundColor(secondaryTextColor)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 8)

                Image(systemName: isHomeMoreExpanded ? "chevron.up" : "chevron.down")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(readableBrandGoldColor)
            }
            .padding(15)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(cardFillColor)
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(TallaTheme.Colors.ink.opacity(isLightAppearance ? 0.18 : 0.12), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 18)
        .padding(.bottom, 18)
        .accessibilityIdentifier("home.more")
        .accessibilityValue(isHomeMoreExpanded
            ? AppLocalization.text("expanded", fallback: "Expanded")
            : AppLocalization.text("collapsed", fallback: "Collapsed"))
    }

    @ViewBuilder
    var appAnnouncementCard: some View {
        if let announcement = remoteAppSettings?.announcement,
           announcement.enabled,
           !announcement.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
           !announcement.message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Label(announcement.title, systemImage: "megaphone.fill")
                    .font(titleFont(size: 18))
                    .foregroundColor(primaryTextColor)

                Text(announcement.message)
                    .font(bodyFont(size: 13))
                    .foregroundColor(secondaryTextColor)
                    .fixedSize(horizontal: false, vertical: true)

                if !announcement.actionLabel.isEmpty,
                   let actionURL = URL(string: announcement.actionURL),
                   ["https", "talla"].contains(actionURL.scheme?.lowercased()) {
                    Button(announcement.actionLabel) {
                        openURL(actionURL)
                    }
                    .font(labelFont(size: 11, weight: .bold))
                    .buttonStyle(.tallaPrimary)
                    .tint(TallaTheme.Colors.ink)
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(cardFillColor)
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(TallaTheme.Colors.ink.opacity(isLightAppearance ? 0.24 : 0.16), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .padding(.horizontal, 18)
            .padding(.bottom, 14)
        }
    }

    @ViewBuilder
    var announcementPopupView: some View {
        if let announcement = remoteAppSettings?.announcement {
            ZStack {
                scrimColor
                    .ignoresSafeArea()
                    .onTapGesture {
                        withAnimation(.easeInOut(duration: 0.18)) {
                            isAnnouncementPopupPresented = false
                        }
                    }

                VStack(alignment: .leading, spacing: 16) {
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: "megaphone.fill")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(readableBrandGoldColor)
                            .frame(width: 42, height: 42)
                            .background(TallaTheme.Colors.accent.opacity(0.14), in: Circle())

                        Text(announcement.title)
                            .font(displayFont(size: isCompact ? 24 : 28))
                            .foregroundColor(primaryTextColor)
                            .fixedSize(horizontal: false, vertical: true)

                        Spacer(minLength: 8)

                        Button {
                            withAnimation(.easeInOut(duration: 0.18)) {
                                isAnnouncementPopupPresented = false
                            }
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(secondaryTextColor)
                                .frame(width: 30, height: 30)
                                .background(TallaTheme.Colors.ink.opacity(0.08), in: Circle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(AppLocalization.text("close", fallback: "Close"))
                    }

                    Text(announcement.message)
                        .font(bodyFont(size: 16))
                        .foregroundColor(secondaryTextColor)
                        .fixedSize(horizontal: false, vertical: true)

                    if !announcement.actionLabel.isEmpty,
                       let actionURL = URL(string: announcement.actionURL),
                       ["https", "talla"].contains(actionURL.scheme?.lowercased()) {
                        Button(announcement.actionLabel) {
                            isAnnouncementPopupPresented = false
                            openURL(actionURL)
                        }
                        .font(labelFont(size: 12, weight: .bold))
                        .buttonStyle(.tallaPrimary)
                        .tint(TallaTheme.Colors.ink)
                    }
                }
                .padding(22)
                .frame(maxWidth: isCompact ? 360 : 430)
                .background(elevatedSurfaceColor, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .stroke(TallaTheme.Colors.ink.opacity(0.14), lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.22), radius: 30, y: 14)
                .padding(24)
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("home.announcementPopup")
            }
        }
    }

    @ViewBuilder
    var optionalAppUpdateCard: some View {
        if hasOptionalAppUpdate, let release = remoteAppSettings?.release {
            HStack(spacing: 12) {
                Image(systemName: "arrow.down.app.fill")
                    .foregroundColor(readableBrandGoldColor)
                Text(isArabicInterface ? release.updateMessageAR : release.updateMessageEN)
                    .font(bodyFont(size: 13))
                    .foregroundColor(primaryTextColor)
                Spacer(minLength: 6)
                if let url = URL(string: release.appStoreURL), !release.appStoreURL.isEmpty {
                    Button(isArabicInterface ? "تحديث" : "Update") { openURL(url) }
                        .font(labelFont(size: 10, weight: .bold))
                        .buttonStyle(.tallaSecondary)
                        .tint(TallaTheme.Colors.ink)
                }
            }
            .padding(14)
            .background(cardFillColor, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .padding(.horizontal, 18)
            .padding(.bottom, 12)
        }
    }

    @ViewBuilder
    var seasonalEventsSection: some View {
        if !activeSeasonalEvents.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Text(eventText(english: "Seasonal at Talla", arabic: "المواسم في تله"))
                    .font(labelFont(size: 10, weight: .bold))
                    .tracking(appLanguage.layoutDirection == .rightToLeft ? 0 : 2.2)
                    .textCase(.uppercase)
                    .foregroundColor(readableBrandGoldColor)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(activeSeasonalEvents) { event in
                            seasonalEventCard(event)
                        }
                    }
                }
                .scrollClipDisabled()
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 18)
        }
    }

    func seasonalEventCard(_ event: EventSettings.SeasonalEvent) -> some View {
        let accent = eventColor(event.accentHex, fallback: 0x151515)
        let secondary = eventColor(event.secondaryHex, fallback: 0x2A1D14)
        let targetCategory: String
        if seasonalEventCategories.contains(where: { $0.key == eventCategoryKey(event) }) {
            targetCategory = eventCategoryKey(event)
        } else if (event.id == "winter" || event.id.hasPrefix("winter-") || event.presetID == "winter") && !homeWinterProducts.isEmpty {
            targetCategory = "winter"
        } else {
            targetCategory = "all"
        }

        return Button {
            openShop(category: targetCategory)
        } label: {
            ZStack(alignment: .leading) {
                LinearGradient(
                    colors: [secondary, secondary.opacity(0.88), accent.opacity(0.78)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                if let imageURL = URL(string: event.imageURL), !event.imageURL.isEmpty {
                    AsyncImage(url: imageURL, transaction: Transaction(animation: nil)) { phase in
                        if case let .success(image) = phase {
                            image
                                .resizable()
                                .scaledToFill()
                                .overlay(LinearGradient(colors: [secondary.opacity(0.92), secondary.opacity(0.30)], startPoint: .leading, endPoint: .trailing))
                        }
                    }
                } else {
                    HStack(spacing: 14) {
                        ForEach(Array(event.symbols.prefix(4).enumerated()), id: \.offset) { index, symbol in
                            Image(systemName: symbol.isEmpty ? "sparkles" : symbol)
                                .font(.system(size: index == 0 ? 58 : 30, weight: .semibold))
                                .foregroundColor(.white.opacity(index == 0 ? 0.28 : 0.18))
                                .rotationEffect(.degrees(index.isMultiple(of: 2) ? -8 : 8))
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .padding(.trailing, 22)
                }

                VStack(alignment: .leading, spacing: 8) {
                    let badge = eventText(english: event.badgeEN, arabic: event.badgeAR)
                    if !badge.isEmpty {
                        Text(badge)
                            .font(labelFont(size: 9, weight: .bold))
                            .tracking(appLanguage.layoutDirection == .rightToLeft ? 0 : 1.6)
                            .textCase(.uppercase)
                            .foregroundColor(secondary)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 5)
                            .background(accent)
                            .clipShape(Capsule())
                    }

                    Text(eventText(english: event.titleEN, arabic: event.titleAR, fallback: event.name))
                        .font(displayFont(size: 25))
                        .foregroundColor(.white)
                        .lineLimit(2)

                    let subtitle = eventText(english: event.subtitleEN, arabic: event.subtitleAR)
                    if !subtitle.isEmpty {
                        Text(subtitle)
                            .font(bodyFont(size: 13))
                            .foregroundColor(.white.opacity(0.82))
                            .lineLimit(3)
                    }

                    HStack(spacing: 8) {
                        Text(eventText(english: event.ctaEN, arabic: event.ctaAR, fallback: AppLocalization.text("explore", fallback: "Explore")))
                            .font(labelFont(size: 10, weight: .bold))
                            .textCase(.uppercase)
                        Image(systemName: appLanguage.layoutDirection == .rightToLeft ? "arrow.left" : "arrow.right")
                            .font(.system(size: 10, weight: .bold))

                        if let endAt = event.endAt.flatMap(eventDate) {
                            Spacer(minLength: 6)
                            Text(endAt, style: .timer)
                                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        }
                    }
                    .foregroundColor(.white)
                }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(width: isCompact ? 326 : 500, height: 220)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(accent.opacity(0.38), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(eventText(english: event.titleEN, arabic: event.titleAR, fallback: event.name))
    }

    func eventColor(_ value: String, fallback: UInt32) -> Color {
        let normalized = value.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        return Color(hex: UInt32(normalized, radix: 16) ?? fallback)
    }

    @ViewBuilder
    var homeQuickDrinks: some View {
        if isLoadingProducts && products.isEmpty {
            VStack(alignment: .leading, spacing: 14) {
                quickDrinksHeader
                productSkeletonGrid(count: isCompact ? 2 : 4)
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 14)
        } else if !quickDrinkProducts.isEmpty {
            VStack(alignment: .leading, spacing: 14) {
                quickDrinksHeader

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: 12) {
                        ForEach(Array(quickDrinkProducts.prefix(6))) { product in
                            quickDrinkCard(product)
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 2)
                }
                .padding(.horizontal, -18)
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 14)
        }
    }

    var quickDrinksHeader: some View {
        HStack(alignment: .lastTextBaseline, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Label(
                    homeNearYouTitle,
                    systemImage: "bolt.fill"
                )
                .font(labelFont(size: 9, weight: .bold))
                .tracking(appLanguage.layoutDirection == .rightToLeft ? 0 : 1.8)
                .textCase(.uppercase)
                .foregroundColor(readableBrandGoldColor)

                Text((preferredAddress?.city.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true)
                    ? AppLocalization.text("quick_drinks_title", fallback: "Drinks, one tap away")
                    : homeNearYouDetail)
                    .font(titleFont(size: isCompact ? 21 : 23))
                    .foregroundColor(primaryTextColor)
            }

            Spacer(minLength: 8)

            Button {
                openDrinksSection()
            } label: {
                Text(AppLocalization.text("see_all", fallback: "See All"))
                    .font(labelFont(size: 9, weight: .bold))
                    .tracking(appLanguage.layoutDirection == .rightToLeft ? 0 : 1.2)
                    .textCase(.uppercase)
                    .foregroundColor(readableBrandGoldColor)
            }
            .buttonStyle(.plain)
        }
    }

    func quickDrinkCard(_ product: Product) -> some View {
        let cardWidth: CGFloat = dynamicTypeSize.isAccessibilitySize ? 280 : (isCompact ? 154 : 170)

        return VStack(alignment: .leading, spacing: 8) {
            Button {
                recordRecentlyViewed(product)
                selectedProduct = product
            } label: {
                ProductThumbnail(imageURL: product.imageURL, size: nil, cornerRadius: 14)
                    .frame(width: cardWidth - 20, height: isCompact ? 106 : 118)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(String(format: AppLocalization.text("view_product_format", fallback: "View %@"), customerFacingProductName(for: product)))

            Text(customerFacingProductName(for: product))
                .font(titleFont(size: isCompact ? 15 : 16))
                .foregroundColor(primaryTextColor)
                .lineLimit(2)
                .minimumScaleFactor(0.78)
                .frame(minHeight: 38, alignment: .topLeading)

            Text(displayedProductPrice(product.price))
                .font(labelFont(size: 10, weight: .bold))
                .foregroundColor(readableBrandGoldColor)
                .lineLimit(1)

            Button {
                quickBuyDrink(product)
            } label: {
                Label(
                    product.hasVariantChoices
                        ? AppLocalization.text("choose", fallback: "Choose")
                        : AppLocalization.text("buy_now", fallback: "Buy Now"),
                    systemImage: product.hasVariantChoices ? "slider.horizontal.3" : "bolt.fill"
                )
                .font(labelFont(size: 9, weight: .bold))
                .tracking(appLanguage.layoutDirection == .rightToLeft ? 0 : 1)
                .textCase(.uppercase)
                .foregroundColor(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.72)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 9)
                .background(TallaTheme.Colors.accent)
                .clipShape(Capsule(style: .continuous))
            }
            .buttonStyle(.plain)
        }
        .padding(10)
        .frame(width: cardWidth, alignment: .topLeading)
        .background(cardFillColor)
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(TallaTheme.Colors.ink.opacity(isLightAppearance ? 0.16 : 0.09), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    func quickBuyDrink(_ product: Product) {
        if product.hasVariantChoices {
            recordRecentlyViewed(product)
            selectedProduct = product
            return
        }

        addToCart(product: product)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
            cartOpen = true
        }
    }

    var homeSurprisePick: some View {
        VStack(alignment: .leading, spacing: 12) {
            surprisePickHeader

            if isSurprisePickExpanded {
                surprisePickExpandedContent
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .padding(isSurprisePickExpanded ? 14 : 10)
        .background(
            LinearGradient(
                colors: isLightAppearance
                    ? [Color(hex: 0xF2F2F2), Color(hex: 0xF0DEC5)]
                    : (isOLEDAppearance
                        ? [.black, .black]
                        : [Color(hex: 0x21170F), Color(hex: 0x120D08)]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(TallaTheme.Colors.ink.opacity(isLightAppearance ? 0.2 : 0.1), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .padding(.horizontal, 18)
        .padding(.bottom, 12)
        .animation(reduceMotion ? nil : .spring(response: 0.34, dampingFraction: 0.82), value: isSurprisePickExpanded)
    }

    var surprisePickHeader: some View {
        Button {
            withAnimation(reduceMotion ? nil : .spring(response: 0.34, dampingFraction: 0.82)) {
                isSurprisePickExpanded.toggle()
            }
            delightFeedbackTrigger += 1
        } label: {
            HStack(alignment: .center, spacing: 12) {
                Image("Logo")
                    .resizable()
                    .renderingMode(.template)
                    .scaledToFit()
                    .foregroundStyle(.white)
                    .padding(isSurprisePickExpanded ? 10 : 8)
                    .frame(width: isSurprisePickExpanded ? 40 : 32, height: isSurprisePickExpanded ? 40 : 32)
                    .background(TallaTheme.Colors.accent)
                    .clipShape(Circle())

                VStack(alignment: .leading, spacing: 3) {
                    Text(AppLocalization.text("daily_surprise_title", fallback: "Today's Hot Pick"))
                        .font(labelFont(size: isSurprisePickExpanded ? 10 : 9, weight: .bold))
                        .tracking(appLanguage.layoutDirection == .rightToLeft ? 0 : 2)
                        .textCase(.uppercase)
                        .foregroundColor(readableBrandGoldColor)

                    if isSurprisePickExpanded {
                        Text(AppLocalization.text("daily_surprise_detail", fallback: "Not sure what to choose? Let Talla decide."))
                            .font(bodyFont(size: 12))
                            .foregroundColor(secondaryTextColor)
                            .lineLimit(1)
                    }
                }

                Spacer(minLength: 8)

                Image(systemName: isSurprisePickExpanded ? "chevron.up" : "chevron.down")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(primaryTextColor)
                    .frame(width: 30, height: 30)
                    .background(elevatedSurfaceColor.opacity(0.8))
                    .clipShape(Circle())
            }
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(AppLocalization.text("daily_surprise_title", fallback: "Today's Hot Pick"))
        .accessibilityValue(isSurprisePickExpanded ? "Expanded" : "Collapsed")
    }

    var surprisePickExpandedContent: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Spacer(minLength: 0)

                Button {
                    refreshSurprisePick()
                } label: {
                    Text(AppLocalization.text("surprise_me_refresh", fallback: "Surprise me ↻"))
                        .font(labelFont(size: 10, weight: .bold))
                        .tracking(appLanguage.layoutDirection == .rightToLeft ? 0 : 1)
                        .textCase(.uppercase)
                        .foregroundColor(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .padding(.horizontal, 12)
                        .frame(minHeight: 44)
                        .background(TallaTheme.Colors.accent)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(AppLocalization.text("surprise_me_refresh", fallback: "Surprise me ↻"))
            }

            if isLoadingProducts && products.isEmpty {
                homeSurprisePickSkeleton
            } else if let product = surprisePickProduct {
                if isSurprisePickRevealed {
                    revealedSurprisePick(product)
                        .transition(.scale(scale: 0.96).combined(with: .opacity))
                } else {
                    surpriseRevealCup
                        .transition(.scale(scale: 0.96).combined(with: .opacity))
                }
            } else {
                actionEmptyState(
                    message: AppLocalization.text("surprise_pick_empty", fallback: "Load the shop once and Talla will pick something fun for you."),
                    actionTitle: AppLocalization.text("browse_shop", fallback: "Browse Shop"),
                    systemImage: "sparkles"
                ) {
                    openShop()
                }
            }
        }
    }

    var surpriseRevealCup: some View {
        Button {
            revealSurprisePick()
        } label: {
            ZStack {
                CoffeeBeansBurstView(accentColor: TallaTheme.Colors.accent, id: surpriseRevealID)
                    .opacity(surpriseRevealID == 0 ? 0 : 1)
                    .offset(y: -12)

                VStack(spacing: 12) {
                    Image("Logo")
                        .resizable()
                        .renderingMode(.template)
                        .scaledToFit()
                        .foregroundColor(.white)
                        .padding(24)
                        .frame(width: 104, height: 104)
                        .background(TallaTheme.Colors.accent)
                        .clipShape(Circle())
                        .rotationEffect(.degrees(surpriseRevealID.isMultiple(of: 2) ? -4 : 4))
                        .animation(.spring(response: 0.22, dampingFraction: 0.42), value: surpriseRevealID)

                    Text(AppLocalization.text("tap_cup_reveal_pick", fallback: "Tap the cup to reveal today's pick"))
                        .font(labelFont(size: 11, weight: .bold))
                        .tracking(appLanguage.layoutDirection == .rightToLeft ? 0 : 1.4)
                        .textCase(.uppercase)
                        .foregroundColor(primaryTextColor)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)

                    Text(AppLocalization.text("limited_daily_reward", fallback: "Limited daily reward inside"))
                        .font(bodyFont(size: 13))
                        .foregroundColor(secondaryTextColor)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
            }
            .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(AppLocalization.text("tap_cup_reveal_pick", fallback: "Tap the cup to reveal today's pick"))
    }

    func revealedSurprisePick(_ product: Product) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 14) {
                ProductThumbnail(imageURL: product.imageURL, size: isCompact ? 92 : 108, cornerRadius: 18)
                    .scaleEffect(surpriseRevealID.isMultiple(of: 2) ? 1 : 1.045)
                    .rotationEffect(.degrees(surpriseRevealID.isMultiple(of: 2) ? -1.5 : 1.5))
                    .animation(.spring(response: 0.32, dampingFraction: 0.58), value: surpriseRevealID)

                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        Text(AppLocalization.text("surprise_revealed", fallback: "Revealed"))
                            .font(labelFont(size: 9, weight: .bold))
                            .tracking(appLanguage.layoutDirection == .rightToLeft ? 0 : 1.4)
                            .textCase(.uppercase)
                            .foregroundColor(readableBrandGoldColor)

                        Text(AppLocalization.text("limited_daily_reward", fallback: "Limited daily reward inside"))
                            .font(labelFont(size: 8, weight: .bold))
                            .tracking(appLanguage.layoutDirection == .rightToLeft ? 0 : 1)
                            .textCase(.uppercase)
                            .foregroundColor(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .background(TallaTheme.Colors.accent.opacity(0.9))
                            .clipShape(Capsule())
                    }

                    Text(product.name)
                        .font(titleFont(size: isCompact ? 18 : 21))
                        .foregroundColor(primaryTextColor)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)

                    Text(displayedProductPrice(product.price))
                        .font(labelFont(size: 12, weight: .bold))
                        .foregroundColor(secondaryTextColor)
                }
            }

            surprisePickInfoRow(
                title: AppLocalization.text("why_selected", fallback: "Why it was selected"),
                detail: surprisePickReason(for: product),
                systemImage: "sparkles"
            )

            surprisePickInfoRow(
                title: AppLocalization.text("best_brewing_method", fallback: "Best brewing method"),
                detail: surprisePickBrewMethod(for: product),
                systemImage: "drop.fill"
            )

            HStack(spacing: 8) {
                Button {
                    addToCart(product: product)
                } label: {
                    Label(AppLocalization.text("add_pick_to_bag", fallback: "Add"), systemImage: "bag.badge.plus")
                        .font(labelFont(size: 10, weight: .bold))
                        .foregroundColor(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .background(TallaTheme.Colors.accent)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                .disabled(!product.isAvailableForSale || selectedVariant(for: product) == nil)

                Button {
                    refreshSurprisePick()
                } label: {
                    Label(AppLocalization.text("surprise_me", fallback: "Surprise me"), systemImage: "shuffle")
                        .font(labelFont(size: 10, weight: .bold))
                        .foregroundColor(primaryTextColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.68)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .background(elevatedSurfaceColor)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(12)
        .background(elevatedSurfaceColor.opacity(isLightAppearance ? 0.78 : 0.62))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(alignment: .topTrailing) {
            CoffeeBeansBurstView(accentColor: TallaTheme.Colors.accent, id: surpriseRevealID)
                .offset(x: 18, y: -34)
                .allowsHitTesting(false)
        }
    }

    func surprisePickInfoRow(title: String, detail: String, systemImage: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: systemImage)
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(readableBrandGoldColor)
                .frame(width: 24, height: 24)
                .background(TallaTheme.Colors.accent.opacity(isLightAppearance ? 0.12 : 0.16))
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(labelFont(size: 9, weight: .bold))
                    .tracking(appLanguage.layoutDirection == .rightToLeft ? 0 : 1.2)
                    .textCase(.uppercase)
                    .foregroundColor(readableBrandGoldColor)

                Text(detail)
                    .font(bodyFont(size: 13))
                    .foregroundColor(secondaryTextColor)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    func refreshSurprisePick() {
        let availableProducts = surprisePickProducts
        guard !availableProducts.isEmpty else {
            openShop()
            showToast(message: AppLocalization.text("loading_shop", fallback: "Loading the shop"))
            return
        }

        if availableProducts.count == 1 {
            surprisePickProductID = availableProducts[0].id
        } else {
            let currentID = surprisePickProduct?.id
            let nextProduct = availableProducts.filter { $0.id != currentID }.randomElement() ?? availableProducts[0]
            surprisePickProductID = nextProduct.id
        }

        isSurprisePickRevealed = true
        surpriseRevealID += 1
        delightFeedbackTrigger += 1
        showToast(message: AppLocalization.text("surprise_pick_ready", fallback: "New pick ready"))
    }

    func revealSurprisePick() {
        guard surprisePickProduct != nil else {
            openShop()
            showToast(message: AppLocalization.text("loading_shop", fallback: "Loading the shop"))
            return
        }

        withAnimation(reduceMotion ? nil : .spring(response: 0.42, dampingFraction: 0.72)) {
            isSurprisePickRevealed = true
            surpriseRevealID += 1
        }
        delightFeedbackTrigger += 1
    }

    func surprisePickReason(for product: Product) -> String {
        let source = product.catalogClassificationText.lowercased()

        if source.contains("ethiopia") || source.contains("guji") || source.contains("floral") || source.contains("berry") {
            return AppLocalization.text("surprise_reason_floral", fallback: "It brings a bright, expressive cup with floral and berry-like energy.")
        }

        if source.contains("arabic") || source.contains("shamali") || source.contains("qahwa") || source.contains("cardamom") {
            return AppLocalization.text("surprise_reason_arabic", fallback: "It fits the Talla ritual: warm, aromatic and made for sharing.")
        }

        if source.contains("brazil") || source.contains("chocolate") || source.contains("caramel") {
            return AppLocalization.text("surprise_reason_comfort", fallback: "It is an easy crowd-pleaser with a sweet, comforting profile.")
        }

        if source.contains("gift") || source.contains("box") {
            return AppLocalization.text("surprise_reason_gift", fallback: "It is a ready-to-share pick for hosting, gifting or a small treat.")
        }

        return AppLocalization.text("surprise_reason_default", fallback: "It stood out as a useful daily pick from the Talla shelf.")
    }

    func surprisePickBrewMethod(for product: Product) -> String {
        let source = product.catalogClassificationText.lowercased()

        if source.contains("arabic") || source.contains("shamali") || source.contains("qahwa") || source.contains("cardamom") {
            return AppLocalization.text("brew_method_arabic", fallback: "Arabic coffee")
        }

        if source.contains("espresso") || source.contains("brazil") || source.contains("chocolate") {
            return AppLocalization.text("brew_method_espresso", fallback: "Espresso")
        }

        if source.contains("aeropress") || source.contains("balanced") {
            return "AeroPress"
        }

        if source.contains("coffee") || source.contains("bean") || source.contains("ethiopia") || source.contains("guji") || source.contains("colombia") {
            return "V60"
        }

        return AppLocalization.text("brew_method_any", fallback: "Enjoy as-is")
    }

    @ViewBuilder
    var homeFavoritesShelf: some View {
        if !favoriteProducts.isEmpty || !reorderPrompts.isEmpty || !coffeeLotRecommendations.isEmpty {
            let shelfItemCount = favoriteProducts.count + reorderPrompts.count + coffeeLotRecommendations.count

            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .center, spacing: 10) {
                    Button {
                        withAnimation(.spring(response: 0.34, dampingFraction: 0.82)) {
                            isHomeShelfExpanded.toggle()
                        }
                    } label: {
                        HStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(AppLocalization.text("favorites_shelf", fallback: "Your Shelf"))
                                    .font(labelFont(size: 10, weight: .bold))
                                    .tracking(AppLocalization.letterSpacing(2.2))
                                    .textCase(.uppercase)
                                    .foregroundColor(readableBrandGoldColor)

                                Text(String(format: AppLocalization.text("shelf_ready_count", fallback: "%d items ready"), shelfItemCount))
                                    .font(bodyFont(size: 12))
                                    .foregroundColor(secondaryTextColor)
                            }

                            Spacer(minLength: 8)

                            Image(systemName: isHomeShelfExpanded ? "chevron.up" : "chevron.down")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(primaryTextColor)
                                .frame(width: 30, height: 30)
                                .background(cardFillColor)
                                .clipShape(Circle())
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(AppLocalization.text("favorites_shelf", fallback: "Your Shelf"))
                    .accessibilityValue(isHomeShelfExpanded ? "Expanded" : "Collapsed")

                    Button {
                        isFavoriteShelfPresented = true
                    } label: {
                        Image(systemName: "books.vertical.fill")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 38, height: 38)
                            .background(TallaTheme.Colors.accent)
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(AppLocalization.text("open_favorites_shelf", fallback: "Open favorites shelf"))
                }

                if isHomeShelfExpanded {
                    Group {
                        if !reorderPrompts.isEmpty {
                            personalizedShelfSection(
                                title: AppLocalization.text("order_again_home", fallback: "Order Again"),
                                detail: AppLocalization.text("order_again_detail", fallback: "Products you previously purchased."),
                                systemImage: "clock.arrow.circlepath"
                            ) {
                                VStack(spacing: 10) {
                                    ForEach(reorderPrompts.prefix(3), id: \.product.id) { prompt in
                                        reorderPromptCard(prompt)
                                    }

                                    if let recommendation = orderBasedRecommendation {
                                        orderRecommendationCard(source: recommendation.source, recommended: recommendation.recommended)
                                    }
                                }
                            }
                        }

                        if !coffeeLotRecommendations.isEmpty {
                            personalizedShelfSection(
                                title: "From your coffee library",
                                detail: "Reorder the same lot when it is available, or use the closest current replacement.",
                                systemImage: "shippingbox.fill"
                            ) {
                                VStack(spacing: 10) {
                                    ForEach(coffeeLotRecommendations.prefix(3)) { recommendation in
                                        coffeeLotRecommendationCard(recommendation)
                                    }
                                }
                            }
                        }

                        if reorderPrompts.isEmpty && !favoriteProducts.isEmpty {
                            personalizedProductShelfSection(
                                title: AppLocalization.text("favorites_stand", fallback: "Favorites"),
                                detail: AppLocalization.text("favorites_shelf_stand_detail", fallback: "Products you saved for later."),
                                systemImage: "heart.fill",
                                products: Array(favoriteProducts.prefix(4)),
                                emptyMessage: ""
                            )
                        }
                    }
                    .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 14)
            .animation(.spring(response: 0.34, dampingFraction: 0.82), value: isHomeShelfExpanded)
        }
    }

    @ViewBuilder
    var homeRecentlyViewedShelf: some View {
        if !recentlyViewedUnboughtProducts.isEmpty {
            recentlyViewedShelfSection
                .padding(.horizontal, 18)
                .padding(.bottom, 14)
        }
    }

    @ViewBuilder
    var recentlyViewedShelfSection: some View {
        personalizedShelfSection(
            title: AppLocalization.text("recently_viewed", fallback: "Recently Viewed"),
            detail: AppLocalization.text("recently_viewed_home_detail", fallback: "Products you explored but did not buy."),
            systemImage: "eye.fill",
            trailingHeader: recentlyViewedSectionMenu
        ) {
            let products = Array(recentlyViewedUnboughtProducts.prefix(6))

            if !isCompact && products.count <= 3 {
                HStack(spacing: 12) {
                    ForEach(products) { product in
                        shelfProductCard(product, width: 150)
                    }
                }
                .padding(.vertical, 2)
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                GeometryReader { proxy in
                    let cardWidth = max(132, min(162, (proxy.size.width - 24) / 2.15))

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(products) { product in
                                shelfProductCard(product, width: cardWidth)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                }
                .frame(height: 172)
            }
        }
    }

    @ViewBuilder
    func personalizedProductShelfSection(title: String, detail: String, systemImage: String, products: [Product], emptyMessage: String) -> some View {
        personalizedShelfSection(title: title, detail: detail, systemImage: systemImage) {
            if products.isEmpty {
                Text(emptyMessage)
                    .font(bodyFont(size: 12))
                    .foregroundColor(tertiaryTextColor)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(elevatedSurfaceColor.opacity(isLightAppearance ? 0.72 : 0.54))
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(products) { product in
                            shelfProductCard(product)
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
        }
    }

    var recentlyViewedSectionMenu: AnyView {
        AnyView(
            Menu {
                Button(role: .destructive) {
                    savedRecentlyViewedProductIDs = ""
                    if customerProfile != nil {
                        Task { _ = try? await AccountService.clearRecentlyViewed() }
                    }
                } label: {
                    Label(AppLocalization.text("clear_history", fallback: "Clear history"), systemImage: "trash")
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(readableBrandGoldColor)
                    .frame(width: 30, height: 30)
                    .background(TallaTheme.Colors.accent.opacity(isLightAppearance ? 0.10 : 0.14))
                    .clipShape(Circle())
            }
            .menuStyle(.button)
            .disabled(recentlyViewedProductIDs.isEmpty)
        )
    }

    func personalizedShelfSection<Content: View>(title: String, detail: String, systemImage: String, trailingHeader: AnyView = AnyView(EmptyView()), @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 9) {
                Image(systemName: systemImage)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(readableBrandGoldColor)
                    .frame(width: 28, height: 28)
                    .background(TallaTheme.Colors.accent.opacity(isLightAppearance ? 0.10 : 0.14))
                    .clipShape(Circle())

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(labelFont(size: 10, weight: .bold))
                        .tracking(appLanguage.layoutDirection == .rightToLeft ? 0 : 1.4)
                        .textCase(.uppercase)
                        .foregroundColor(primaryTextColor)

                    Text(detail)
                        .font(bodyFont(size: 12))
                        .foregroundColor(secondaryTextColor)
                }

                Spacer(minLength: 8)

                trailingHeader
            }

            content()
        }
        .padding(12)
        .background(cardFillColor)
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(TallaTheme.Colors.ink.opacity(isLightAppearance ? 0.12 : 0.07), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    var shelfGreetingText: String {
        if customerProfile != nil {
            return AppLocalization.text("shelf_summary_signed_in", fallback: "Your favourites, previous orders, and recent discoveries.")
        }

        return AppLocalization.text("shelf_signed_out_prompt", fallback: "Sign in to save favourites and quickly reorder.")
    }

    func customerFirstName(for profile: ShopifyCustomerProfile) -> String {
        let candidates = [
            profile.firstName,
            profile.displayName.components(separatedBy: .whitespacesAndNewlines).first,
            profile.email.components(separatedBy: "@").first
        ]

        for candidate in candidates {
            let name = (candidate ?? "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            let normalized = name.lowercased()

            if !name.isEmpty && normalized != "talla" && normalized != "admin" && normalized != "customer" {
                return name
            }
        }

        return AppLocalization.text("customer_fallback_name", fallback: "there")
    }

    var signedOutShelfPrompt: some View {
        HStack(alignment: .center, spacing: 12) {
            Image(systemName: "person.crop.circle.badge.plus")
                .font(.system(size: 15, weight: .bold))
                .foregroundColor(readableBrandGoldColor)
                .frame(width: 34, height: 34)
                .background(TallaTheme.Colors.accent.opacity(isLightAppearance ? 0.10 : 0.14))
                .clipShape(Circle())

            Text(AppLocalization.text("shelf_sign_in_detail", fallback: "Sign in to save favourites and quickly reorder."))
                .font(bodyFont(size: 13))
                .foregroundColor(secondaryTextColor)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 8)

            Button {
                openAccountSection(AccountSectionView.ScrollTarget.customer, authMode: .signIn)
            } label: {
                Text(AppLocalization.text("sign_in", fallback: "Sign In"))
                    .font(labelFont(size: 10, weight: .bold))
                    .tracking(AppLocalization.letterSpacing(1.2))
                    .textCase(.uppercase)
                    .foregroundColor(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(TallaTheme.Colors.accent)
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)
        }
        .padding(12)
        .background(elevatedSurfaceColor.opacity(isLightAppearance ? 0.72 : 0.54))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    func shelfProductCard(_ product: Product, width: CGFloat = 140) -> some View {
        Button {
            recordRecentlyViewed(product)
            selectedProduct = product
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                ProductThumbnail(imageURL: product.imageURL, size: 76, cornerRadius: 16)

                Text(customerFacingProductName(for: product))
                    .font(titleFont(size: 15))
                    .foregroundColor(primaryTextColor)
                    .lineLimit(2)
                    .frame(width: width - 24, alignment: .leading)

                Text(displayedProductPrice(product.price))
                    .font(labelFont(size: 10, weight: .bold))
                    .foregroundColor(readableBrandGoldColor)
            }
            .padding(12)
            .frame(width: width, alignment: .topLeading)
            .frame(maxHeight: .infinity, alignment: .topLeading)
            .background(elevatedSurfaceColor.opacity(isLightAppearance ? 0.72 : 0.54))
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    func reorderPromptCard(_ prompt: ReorderPrompt) -> some View {
        HStack(alignment: .center, spacing: 14) {
            ProductThumbnail(imageURL: prompt.product.imageURL, size: isCompact ? 82 : 96, cornerRadius: 18)

            VStack(alignment: .leading, spacing: 6) {
                Text(String(format: AppLocalization.text("running_low_on_product", fallback: "Running low on %@?"), customerFacingProductName(for: prompt.product)))
                    .font(titleFont(size: isCompact ? 21 : 23))
                    .foregroundColor(primaryTextColor)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)

                Text(String(format: AppLocalization.text("last_ordered_days_ago", fallback: "Last ordered %d days ago"), prompt.daysAgo))
                    .font(bodyFont(size: 13))
                    .foregroundColor(secondaryTextColor)
            }

            Spacer(minLength: 0)

            Button {
                buyAgain(order: prompt.order)
            } label: {
                Text(AppLocalization.text("reorder", fallback: "Reorder"))
                    .font(labelFont(size: 11, weight: .bold))
                    .tracking(AppLocalization.letterSpacing(1.4))
                    .textCase(.uppercase)
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 11)
                    .tallaGlassCapsule(tint: TallaTheme.Colors.accent)
            }
            .buttonStyle(.plain)
        }
        .padding(14)
        .background(cardFillColor)
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(TallaTheme.Colors.ink.opacity(isLightAppearance ? 0.14 : 0.08), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    func coffeeLotRecommendationCard(_ recommendation: CoffeeLotRecommendation) -> some View {
        HStack(spacing: 14) {
            ProductThumbnail(imageURL: recommendation.product.imageURL, size: 72, cornerRadius: 16)
            VStack(alignment: .leading, spacing: 4) {
                Text(recommendation.exact ? "Reorder \(recommendation.lot.name)" : "Closest replacement for \(recommendation.lot.name)")
                    .font(titleFont(size: 16)).foregroundColor(primaryTextColor)
                Text("\(customerFacingProductName(for: recommendation.product)) · \(recommendation.reason)")
                    .font(bodyFont(size: 12)).foregroundColor(secondaryTextColor)
            }
            Spacer()
            Button {
                if recommendation.product.hasVariantChoices {
                    recordRecentlyViewed(recommendation.product)
                    selectedProduct = recommendation.product
                } else {
                    addToCart(product: recommendation.product)
                }
            } label: {
                Image(systemName: recommendation.product.hasVariantChoices ? "slider.horizontal.3" : "cart.badge.plus")
                    .frame(width: 38, height: 38).background(TallaTheme.Colors.accent).clipShape(Circle())
            }
            .buttonStyle(.plain)
        }
        .padding(14).background(cardFillColor).clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    func orderRecommendationCard(source: Product, recommended: Product) -> some View {
        HStack(alignment: .center, spacing: 12) {
            Image(systemName: "sparkles")
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(readableBrandGoldColor)
                .frame(width: 34, height: 34)
                .background(TallaTheme.Colors.accent.opacity(isLightAppearance ? 0.10 : 0.14))
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 4) {
                Text(String(format: AppLocalization.text("loved_product_prompt", fallback: "Loved %@?"), customerFacingProductName(for: source)))
                    .font(titleFont(size: 15))
                    .foregroundColor(primaryTextColor)
                    .lineLimit(2)
                    .minimumScaleFactor(0.82)
                    .fixedSize(horizontal: false, vertical: true)

                Text(String(format: AppLocalization.text("try_product_gathering", fallback: "Try %@ for your next gathering."), customerFacingProductName(for: recommended)))
                    .font(bodyFont(size: 12))
                    .foregroundColor(secondaryTextColor)
                    .lineLimit(3)
                    .minimumScaleFactor(0.86)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)

            Button {
                if recommended.hasVariantChoices {
                    recordRecentlyViewed(recommended)
                    selectedProduct = recommended
                } else {
                    addToCart(product: recommended)
                }
            } label: {
                Image(systemName: recommended.hasVariantChoices ? "slider.horizontal.3" : "plus")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.white)
                    .frame(width: 38, height: 38)
                    .background(TallaTheme.Colors.accent)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
            .disabled(!recommended.isAvailableForSale || selectedVariant(for: recommended) == nil)
            .accessibilityLabel(AppLocalization.text("add_recommended_product", fallback: "Add recommended product"))
        }
        .padding(12)
        .background(elevatedSurfaceColor)
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(TallaTheme.Colors.ink.opacity(0.12), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    var favoriteShelfSheet: some View {
        ZStack {
            LinearGradient(
                colors: backgroundGradientColors,
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    HStack(alignment: .top, spacing: 12) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(AppLocalization.text("favorites_shelf", fallback: "Your shelf"))
                                .font(displayFont(size: isCompact ? 30 : 34))
                                .tracking(AppLocalization.letterSpacing(1.4))
                                .foregroundColor(primaryTextColor)

                            Text(AppLocalization.text("favorites_shelf_stand_detail", fallback: "A stand for the coffees and goods you heart."))
                                .font(bodyFont(size: 14))
                                .foregroundColor(secondaryTextColor)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        Spacer(minLength: 12)

                        Button {
                            isFavoriteShelfPresented = false
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(primaryTextColor)
                                .frame(width: 36, height: 36)
                                .background(cardFillColor)
                                .clipShape(Circle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(AppLocalization.text("close", fallback: "Close"))
                        .accessibilityLabel(AppLocalization.text("close", fallback: "Close"))
                    }

                    favoriteShelfStand
                }
                .padding(.horizontal, 18)
                .padding(.top, 22)
                .padding(.bottom, 34)
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    var favoriteShelfStand: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                Image(systemName: "books.vertical.fill")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                    .frame(width: 38, height: 38)
                    .background(TallaTheme.Colors.accent)
                    .clipShape(Circle())

                VStack(alignment: .leading, spacing: 3) {
                    Text(AppLocalization.text("favorites_stand", fallback: "Favorites stand"))
                        .font(labelFont(size: 10, weight: .bold))
                        .tracking(AppLocalization.letterSpacing(2.2))
                        .textCase(.uppercase)
                        .foregroundColor(readableBrandGoldColor)

                    Text(String(format: AppLocalization.text("favorites_count", fallback: "%d saved picks"), favoriteProducts.count))
                        .font(bodyFont(size: 13))
                        .foregroundColor(secondaryTextColor)
                }
            }
            .padding(.bottom, 16)

            if favoriteProducts.isEmpty {
                actionEmptyState(
                    message: AppLocalization.text("favorites_empty", fallback: "Tap the heart on any coffee or gift to save it here."),
                    actionTitle: AppLocalization.text("browse_products", fallback: "Browse Products"),
                    systemImage: "heart.fill"
                ) {
                    isFavoriteShelfPresented = false
                    openShop()
                }
            } else {
                ForEach(Array(favoriteProducts.enumerated()), id: \.element.id) { index, product in
                    favoriteShelfProductRow(product: product, index: index)

                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                        .fill(TallaTheme.Colors.accent.opacity(isLightAppearance ? 0.34 : 0.24))
                        .frame(height: 8)
                        .overlay(alignment: .top) {
                            Rectangle()
                                .fill(Color.white.opacity(isLightAppearance ? 0.35 : 0.08))
                                .frame(height: 1)
                        }
                        .padding(.horizontal, 6)
                        .padding(.bottom, 14)
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(elevatedSurfaceColor)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(TallaTheme.Colors.ink.opacity(0.16), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(isLightAppearance ? 0.08 : 0.24), radius: 18, x: 0, y: 10)
    }

    func favoriteShelfProductRow(product: Product, index: Int) -> some View {
        Button {
            isFavoriteShelfPresented = false
            recordRecentlyViewed(product)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                selectedProduct = product
            }
        } label: {
            HStack(alignment: .center, spacing: 14) {
                ProductThumbnail(imageURL: product.imageURL, size: 78, cornerRadius: 14)
                    .rotationEffect(.degrees(index.isMultiple(of: 2) ? -2 : 2))
                    .shadow(color: Color.black.opacity(isLightAppearance ? 0.08 : 0.24), radius: 8, x: 0, y: 5)

                VStack(alignment: .leading, spacing: 6) {
                    Text(product.categoryLabel)
                        .font(labelFont(size: 9, weight: .bold))
                        .tracking(AppLocalization.letterSpacing(2))
                        .textCase(.uppercase)
                        .foregroundColor(readableBrandGoldColor)

                    Text(product.name)
                        .font(titleFont(size: 18))
                        .foregroundColor(primaryTextColor)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)

                Text(displayedProductPrice(product.price))
                        .font(labelFont(size: 11, weight: .bold))
                        .foregroundColor(secondaryTextColor)
                }

                Spacer(minLength: 8)

                Image(systemName: "chevron.forward")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(tertiaryTextColor)
            }
            .padding(12)
            .background(cardFillColor)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    var tallaPassportSection: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(alignment: .center, spacing: 10) {
                passportLogoIcon

                VStack(alignment: .leading, spacing: 2) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(AppLocalization.text("talla_passport", fallback: "Talla Passport"))
                            .font(labelFont(size: 10, weight: .bold))
                            .tracking(AppLocalization.letterSpacing(2.2))
                            .textCase(.uppercase)
                            .foregroundColor(readableBrandGoldColor)

                        Text("\(stampedCoffeePassportOriginKeys.count) / \(coffeePassportOrigins.count) \(AppLocalization.text("passport_origins", fallback: "origins"))")
                            .font(labelFont(size: 10, weight: .bold))
                            .foregroundColor(secondaryTextColor)
                    }

                    Text(isCoffeePassportComplete
                        ? AppLocalization.text("talla_passport_complete_short", fallback: "Passport complete. Your reward is ready.")
                        : AppLocalization.text("talla_passport_reward_hint_short", fallback: "Complete your passport to unlock a reward."))
                        .font(bodyFont(size: 11))
                        .foregroundColor(isCoffeePassportComplete ? Color(hex: 0x6F8B55) : secondaryTextColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.76)
                }

                Spacer(minLength: 0)
            }

            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule(style: .continuous)
                        .fill(TallaTheme.Colors.accent.opacity(isLightAppearance ? 0.12 : 0.10))

                    Capsule(style: .continuous)
                        .fill(LinearGradient(colors: [TallaTheme.Colors.accent, Color(hex: 0x6F8B55)], startPoint: .leading, endPoint: .trailing))
                        .frame(width: max(proxy.size.width * passportProgressFraction, stampedCoffeePassportOriginKeys.isEmpty ? 0 : 12))
                        .animation(.spring(response: 0.45, dampingFraction: 0.8), value: stampedCoffeePassportOriginKeys.count)
                }
            }
            .frame(height: 7)

            Button {
                withAnimation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.82)) {
                    isTallaPassportExpanded.toggle()
                }
            } label: {
                Label(
                    isTallaPassportExpanded
                        ? AppLocalization.text("hide_passport", fallback: "Hide Passport")
                        : AppLocalization.text("view_passport", fallback: "View Passport"),
                    systemImage: isTallaPassportExpanded ? "chevron.up" : "arrow.right"
                )
                .font(labelFont(size: 10, weight: .bold))
                .tracking(AppLocalization.letterSpacing(1.2))
                .textCase(.uppercase)
                .foregroundColor(readableBrandGoldColor)
            }
            .buttonStyle(.plain)

            if isCoffeePassportComplete {
                Button {
                    openAccountSection(AccountSectionView.ScrollTarget.loyalty)
                } label: {
                    Label(
                        remotePassportSettings?.completionRewardTitle ?? AppLocalization.text("view_available_rewards", fallback: "View available rewards"),
                        systemImage: "gift.fill"
                    )
                    .font(labelFont(size: 10, weight: .bold))
                    .foregroundColor(Color(hex: 0x6F8B55))
                }
                .buttonStyle(.plain)
            }

            if isTallaPassportExpanded {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 140), spacing: 8)], spacing: 8) {
                    ForEach(coffeePassportOrigins) { origin in
                        passportStampButton(for: origin)
                    }
                }
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .padding(12)
        .background(cardFillColor)
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(TallaTheme.Colors.ink.opacity(isLightAppearance ? 0.16 : 0.08), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .padding(.horizontal, 18)
        .padding(.bottom, 14)
    }

    var passportLogoIcon: some View {
        ZStack {
            Circle()
                .fill(TallaTheme.Colors.accent)

            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(Color(hex: 0x151515))
                .frame(width: 16, height: 20)
                .overlay(
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .stroke(TallaTheme.Colors.brandSoft.opacity(0.85), lineWidth: 1)
                )

            Image(systemName: "seal.fill")
                .font(.system(size: 8, weight: .bold))
                .foregroundColor(TallaTheme.Colors.brandSoft)
                .offset(y: 1)
        }
        .frame(width: 38, height: 38)
        .accessibilityHidden(true)
    }

    func passportStampButton(for origin: CoffeePassportOrigin) -> some View {
        let isStamped = stampedCoffeePassportOriginKeys.contains(origin.id)

        return Button {
            openShop(category: "coffee-beans", searchQuery: origin.title)
        } label: {
            VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: 8) {
                    Text(origin.symbol)
                        .font(.system(size: 17, weight: .bold))
                        .frame(width: 20, height: 20)

                    Text(origin.title)
                        .font(labelFont(size: 10, weight: .bold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }

                Text(isStamped
                    ? AppLocalization.text("passport_origin_stamped", fallback: "Stamped")
                    : origin.detail)
                    .font(bodyFont(size: 11))
                    .lineLimit(2)
                    .minimumScaleFactor(0.82)
            }
            .foregroundColor(isStamped ? .white : primaryTextColor)
            .padding(.horizontal, 10)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(isStamped ? TallaTheme.Colors.accent : elevatedSurfaceColor)
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(TallaTheme.Colors.ink.opacity(isStamped ? 0 : 0.18), lineWidth: 1)
            )
            .overlay(alignment: .topTrailing) {
                if isStamped {
                    Text(AppLocalization.text("passport_stamp_mark", fallback: "STAMPED"))
                        .font(labelFont(size: 7, weight: .black))
                        .tracking(AppLocalization.letterSpacing(0.8))
                        .textCase(.uppercase)
                        .foregroundColor(Color(hex: 0x151515))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 4)
                        .background(TallaTheme.Colors.brandSoft.opacity(0.9))
                        .clipShape(Capsule())
                        .rotationEffect(.degrees(-8))
                        .padding(8)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    var homeQuickActions: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(AppLocalization.text("start_here", fallback: "Start here"))
                .font(labelFont(size: 10, weight: .bold))
                .tracking(AppLocalization.letterSpacing(2.2))
                .textCase(.uppercase)
                .foregroundColor(readableBrandGoldColor)

            LazyVGrid(columns: homeQuickActionColumns, spacing: 10) {
                ActionTileView(
                    title: AppLocalization.text("shop_bestsellers", fallback: "Shop Bestsellers"),
                    detail: AppLocalization.text("shop_bestsellers_detail", fallback: "Go straight to coffees, tools, and gifts."),
                    systemImage: "bag.fill",
                    titleFont: labelFont(size: 10, weight: .bold),
                    detailFont: bodyFont(size: 12),
                    primaryTextColor: primaryTextColor,
                    secondaryTextColor: secondaryTextColor,
                    accentColor: TallaTheme.Colors.accent,
                    backgroundColor: cardFillColor,
                    strokeColor: TallaTheme.Colors.accent.opacity(isLightAppearance ? 0.14 : 0.08),
                    minHeight: 106
                ) {
                    openShop()
                }

                ActionTileView(
                    title: AppLocalization.text("check_rewards_home", fallback: "Check Rewards"),
                    detail: AppLocalization.text("check_rewards_home_detail", fallback: "See Beans, rewards, and your member status."),
                    systemImage: "sparkles.rectangle.stack.fill",
                    titleFont: labelFont(size: 10, weight: .bold),
                    detailFont: bodyFont(size: 12),
                    primaryTextColor: primaryTextColor,
                    secondaryTextColor: secondaryTextColor,
                    accentColor: TallaTheme.Colors.accent,
                    backgroundColor: cardFillColor,
                    strokeColor: TallaTheme.Colors.accent.opacity(isLightAppearance ? 0.14 : 0.08),
                    minHeight: 106
                ) {
                    openAccountSection(AccountSectionView.ScrollTarget.loyalty)
                }

                ActionTileView(
                    title: AppLocalization.text("reorder_faster", fallback: "Reorder Faster"),
                    detail: AppLocalization.text("reorder_faster_detail", fallback: "Open saved bags, addresses, and recent orders."),
                    systemImage: "arrow.clockwise.circle.fill",
                    titleFont: labelFont(size: 10, weight: .bold),
                    detailFont: bodyFont(size: 12),
                    primaryTextColor: primaryTextColor,
                    secondaryTextColor: secondaryTextColor,
                    accentColor: TallaTheme.Colors.accent,
                    backgroundColor: cardFillColor,
                    strokeColor: TallaTheme.Colors.accent.opacity(isLightAppearance ? 0.14 : 0.08),
                    minHeight: 106
                ) {
                    isLibrarySectionExpanded = true
                    openAccountSection(AccountSectionView.ScrollTarget.library)
                }

                ActionTileView(
                    title: AppLocalization.text("brew_better", fallback: "Brew Better"),
                    detail: AppLocalization.text("brew_better_detail", fallback: "Use guides and saved recipes for your next cup."),
                    systemImage: "drop.fill",
                    titleFont: labelFont(size: 10, weight: .bold),
                    detailFont: bodyFont(size: 12),
                    primaryTextColor: primaryTextColor,
                    secondaryTextColor: secondaryTextColor,
                    accentColor: TallaTheme.Colors.accent,
                    backgroundColor: cardFillColor,
                    strokeColor: TallaTheme.Colors.accent.opacity(isLightAppearance ? 0.14 : 0.08),
                    minHeight: 106
                ) {
                    openBrewing()
                }
            }
        }
        .padding(.horizontal, 18)
        .padding(.bottom, 16)
    }

    var homeLoyaltyTeaser: some View {
        Group {
            if let loyaltyAccount, !savedLoyaltyEmail.isEmpty {
                let rewardProgressState = rewardProgress(for: loyaltyAccount.pointsBalance)

                VStack(alignment: .leading, spacing: 14) {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(AppLocalization.text("the_talla_club", fallback: "The Talla Club"))
                                .font(labelFont(size: 10, weight: .bold))
                                .tracking(AppLocalization.letterSpacing(2.2))
                                .textCase(.uppercase)
                                .foregroundColor(readableBrandGoldColor)

                            Text(expiringVouchers.isEmpty ? loyaltyAccount.nextReward : String(format: AppLocalization.text("rewards_active_count", fallback: "%d rewards active"), expiringVouchers.count))
                                .font(titleFont(size: 20))
                                .foregroundColor(primaryTextColor)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        Spacer(minLength: 12)

                        Button {
                            openAccountSection(AccountSectionView.ScrollTarget.loyalty)
                        } label: {
                            Text(AppLocalization.text("rewards_button", fallback: "Rewards"))
                                .font(labelFont(size: 10, weight: .bold))
                                .tracking(AppLocalization.letterSpacing(1.8))
                                .textCase(.uppercase)
                                .foregroundColor(.white)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 9)
                                .background(TallaTheme.Colors.accent)
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text(AppLocalization.text("reward_progress_home", fallback: "Reward Progress"))
                                .font(labelFont(size: 10, weight: .bold))
                                .tracking(AppLocalization.letterSpacing(1.8))
                                .textCase(.uppercase)
                                .foregroundColor(tertiaryTextColor)
                            Spacer()
                            Text("\(rewardProgressState.current)/\(rewardProgressState.target)")
                                .font(bodyFont(size: 12))
                                .foregroundColor(secondaryTextColor)
                        }

                        GeometryReader { proxy in
                            ZStack(alignment: .leading) {
                                Capsule(style: .continuous)
                                    .fill(TallaTheme.Colors.accent.opacity(isLightAppearance ? 0.12 : 0.10))

                                Capsule(style: .continuous)
                                    .fill(
                                        LinearGradient(
                                            colors: [TallaTheme.Colors.accent, TallaTheme.Colors.brand],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                                    .frame(width: max(proxy.size.width * rewardProgressState.fraction, 10))
                                    .animation(.spring(response: 0.48, dampingFraction: 0.78), value: rewardProgressState.fraction)
                            }
                        }
                        .frame(height: 8)
                    }

                    if let voucher = expiringVouchers.first {
                        Text("\(AppLocalization.text("expires_soon", fallback: "Expires soon")): \(voucher.reward) • \(voucherExpiryLabel(for: voucher))")
                            .font(bodyFont(size: 13))
                            .foregroundColor(voucherExpiresSoon(voucher) ? TallaTheme.Colors.destructive.opacity(0.85) : secondaryTextColor)
                            .fixedSize(horizontal: false, vertical: true)
                    } else {
                        Text(String(format: AppLocalization.text("beans_until_reward_unlock", fallback: "%d Beans until your next reward unlock."), rewardProgressState.remaining))
                            .font(bodyFont(size: 13))
                            .foregroundColor(secondaryTextColor)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(18)
                .background(cardFillColor)
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(TallaTheme.Colors.ink.opacity(isLightAppearance ? 0.16 : 0.08), lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .padding(.horizontal, 18)
                .padding(.bottom, 20)
            }
        }
    }

    var heroSection: some View {
        heroIntroduction
        .padding(isCompact ? 16 : 20)
        .background(
            LinearGradient(
                colors: isLightAppearance
                    ? [Color(hex: 0xFFF7ED), Color(hex: 0xEAD9C3)]
                    : (isOLEDAppearance ? [.black, .black] : [Color(hex: 0x22170F), elevatedSurfaceColor]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 28, style: .continuous)
        )
        .padding(.horizontal, 18)
        .padding(.top, 8)
        .padding(.bottom, 14)
        .accessibilityIdentifier("home.hero")
    }

    var heroIntroduction: some View {
        VStack(alignment: .leading, spacing: 12) {
            (dynamicTypeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
                : AnyLayout(HStackLayout(alignment: .top, spacing: 12))) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(homeSettingText(remoteHomeSettings?.heroEyebrow, arabicValue: remoteHomeSettings?.heroEyebrowAR, localizationKey: "roastery", fallback: "Welcome"))
                        .font(labelFont(size: 10, weight: .bold))
                        .tracking(AppLocalization.letterSpacing(3))
                        .textCase(.uppercase)
                        .foregroundColor(readableBrandGoldColor)

                }

                Spacer(minLength: 12)

                HStack(spacing: 8) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 12, weight: .semibold))
                    Text(homeSettingText(remoteHomeSettings?.heroBadge, arabicValue: remoteHomeSettings?.heroBadgeAR, localizationKey: "fresh_roast", fallback: "Fresh Roast"))
                        .font(labelFont(size: 9, weight: .bold))
                        .tracking(AppLocalization.letterSpacing(1.5))
                        .textCase(.uppercase)
                }
                .foregroundColor(readableBrandGoldColor)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(
                    Capsule(style: .continuous)
                        .fill(Color(hex: 0xF3DFC2).opacity(isLightAppearance ? 0.95 : 0.12))
                )
                .overlay(
                    Capsule(style: .continuous)
                        .stroke(TallaTheme.Colors.ink.opacity(isLightAppearance ? 0.22 : 0.08), lineWidth: 1)
                )
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(homeSettingText(remoteHomeSettings?.heroTitle, arabicValue: remoteHomeSettings?.heroTitleAR, localizationKey: "hero_title", fallback: "Better coffee starts here"))
                    .font(displayFont(size: isCompact ? 26 : 32))
                    .lineSpacing(1)
                    .foregroundColor(primaryTextColor)

                    Text(homeSettingText(remoteHomeSettings?.heroSubtitle, arabicValue: remoteHomeSettings?.heroSubtitleAR, localizationKey: "hero_subtitle", fallback: "Freshly roasted specialty coffee, brewing essentials, and guided recipes—all in one place."))
                    .font(bodyFont(size: 13))
                    .foregroundColor(secondaryTextColor)
                    .fixedSize(horizontal: false, vertical: true)
            }

            (dynamicTypeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(spacing: 10))
                : AnyLayout(HStackLayout(spacing: 10))) {
                heroActions
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    var heroActions: some View {
        Button {
            openShop()
        } label: {
            Text(homeSettingText(remoteHomeSettings?.primaryButtonTitle, arabicValue: remoteHomeSettings?.primaryButtonTitleAR, localizationKey: "explore_coffees", fallback: "SHOP").uppercased())
                .font(labelFont(size: 11, weight: .bold))
                .accessibilityIdentifier("home.explore")
                .tracking(AppLocalization.letterSpacing(2))
                .foregroundColor(.white)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 12)
                .frame(minHeight: 48)
                .background(TallaTheme.Colors.accent)
                .clipShape(RoundedRectangle(cornerRadius: TallaTheme.CornerRadius.control, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("home.explore")

        Button {
            openBrewing()
        } label: {
            Text(homeSettingText(remoteHomeSettings?.secondaryButtonTitle, arabicValue: remoteHomeSettings?.secondaryButtonTitleAR, localizationKey: "brewing_guide", fallback: "GUIDED BREW").uppercased())
                .font(labelFont(size: 11, weight: .bold))
                .accessibilityIdentifier("home.brew")
                .tracking(AppLocalization.letterSpacing(2))
                .foregroundColor(primaryTextColor)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 12)
                .frame(minHeight: 48)
                .background(cardFillColor)
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(TallaTheme.Colors.ink.opacity(isLightAppearance ? 0.18 : 0.08), lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: TallaTheme.CornerRadius.control, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("home.brew")
    }

    var featureStrip: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
            featureItem(
                symbol: "flame.fill",
                eyebrow: "",
                title: "Small-Batch Roasting",
                detail: "Carefully profiled batches roasted for sweetness, balance, and clarity."
            )
            featureItem(
                symbol: "leaf.fill",
                eyebrow: "",
                title: "Origin-Driven Coffees",
                detail: "Single-origin selections chosen for distinctive character in every cup."
            )
            featureItem(
                symbol: "cup.and.saucer.fill",
                eyebrow: "",
                title: "Cafe-Inspired Rituals",
                detail: "Thoughtful brews and daily pours shaped around a calm coffee ritual."
            )
            featureItem(
                symbol: "gift.fill",
                eyebrow: "",
                title: "Gifts & Brewing Essentials",
                detail: "Tools, boxes, and thoughtful extras assembled for home or gifting."
            )
        }
        .padding(.horizontal, 18)
        .padding(.bottom, 20)
        .frame(maxWidth: .infinity)
    }

    var loyaltySection: some View {
        LoyaltySectionView(
            isCompact: isCompact,
            isLightAppearance: isLightAppearance,
            isOLEDAppearance: isOLEDAppearance,
            primaryTextColor: primaryTextColor,
            secondaryTextColor: secondaryTextColor,
            tertiaryTextColor: tertiaryTextColor,
            cardFillColor: cardFillColor,
            elevatedSurfaceColor: elevatedSurfaceColor,
            accentColor: TallaTheme.Colors.accent,
            labelFont: labelFont(size: 10, weight: .semibold),
            titleFont: displayFont(size: isCompact ? 28 : 32),
            bodyFont: bodyFont(size: 15),
            sectionTitleFont: labelFont(size: 11, weight: .bold),
            isCustomerSignedIn: customerProfile != nil,
            savedLoyaltyEmail: savedLoyaltyEmail,
            loyaltyEmail: $loyaltyEmail,
            loyaltyError: loyaltyError,
            isLoadingLoyalty: isLoadingLoyalty,
            loyaltyAccount: loyaltyAccount,
            loyaltyPerks: loyaltyPerks,
            rewardProgress: loyaltyAccount.map { rewardProgress(for: $0.pointsBalance) },
            tierProgress: loyaltyAccount.map { tierProgress(for: $0.pointsBalance) },
            checkRewardsAction: {
                Task {
                    await loadLoyaltyAccount()
                }
            },
            signOutAction: {
                savedLoyaltyEmail = ""
                loyaltyEmail = ""
                loyaltyAccount = nil
                loyaltyError = nil
            },
            expiringRewardsSection: AnyView(expiringRewardsSection),
            rewardsActionsSection: AnyView(Group {
                if let loyaltyAccount {
                    loyaltyRewardsActions(account: loyaltyAccount)
                }
            }),
            transactionsSection: AnyView(Group {
                if let loyaltyAccount {
                    loyaltyTransactionsSection(account: loyaltyAccount)
                }
            }),
            walletCallToAction: AnyView(walletCallToAction)
            ,phaseSixSection: AnyView(phaseSixLoyaltySection)
        )
    }

    var phaseSixLoyaltySection: some View {
        let completed = phaseSixCompletedActivityIDs
        let activities: [(String, String, String)] = [
            ("birthday", "Birthday reward", "A complimentary birthday drink is waiting in your birthday month."),
            ("mission", "Monthly brewing mission", "Brew three different methods and log the cups this month."),
            ("achievement", "Method achievement", "Unlock badges for V60, espresso, immersion, and traditional brewing."),
            ("review", "Useful review", "Share a helpful tasting note or complete a coffee lesson.")
        ]
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("More ways to earn", systemImage: "sparkles")
                    .font(labelFont(size: 11, weight: .bold))
                    .foregroundStyle(TallaTheme.Colors.ink)
                Spacer()
            }
            Text("Birthday rewards, monthly missions, method achievements, and useful reviews turn your coffee habits into Beans.")
                .font(bodyFont(size: 15)).foregroundStyle(secondaryTextColor)
            ForEach(activities, id: \.0) { id, title, detail in
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: completed.contains(id) ? "checkmark.seal.fill" : "circle.dotted")
                        .foregroundStyle(completed.contains(id) ? TallaTheme.Colors.ink : secondaryTextColor)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(primaryTextColor)
                        Text(detail).font(.caption).foregroundStyle(secondaryTextColor)
                    }
                    Spacer()
                    Text(completed.contains(id) ? "Reward added" : "Automatic")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(completed.contains(id) ? TallaTheme.Colors.ink : secondaryTextColor)
                }
            }
            if !phaseSixPersonalizedOfferTitles.isEmpty {
                Divider()
                Label("Picked for your taste", systemImage: "wand.and.stars").font(.subheadline.weight(.bold)).foregroundStyle(primaryTextColor)
                ForEach(phaseSixPersonalizedOfferTitles, id: \.self) { Text($0).font(.caption).foregroundStyle(secondaryTextColor) }
            }
            if !phaseSixLimitedLotTitles.isEmpty {
                Divider()
                Label("Early access", systemImage: "ticket.fill").font(.subheadline.weight(.bold)).foregroundStyle(primaryTextColor)
                ForEach(phaseSixLimitedLotTitles, id: \.self) { Text($0).font(.caption).foregroundStyle(secondaryTextColor) }
            }
        }
        .padding(16)
        .background(cardFillColor)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    var phaseSixCompletedActivityIDs: Set<String> {
        guard let loyaltyAccount else { return [] }
        var completed = Set<String>()
        for transaction in loyaltyAccount.transactions where transaction.type == "earn" {
            if transaction.id.hasPrefix("phase6:birthday:") { completed.insert("birthday") }
            if transaction.id.hasPrefix("phase6:mission:") { completed.insert("mission") }
            if transaction.id == "phase6:achievement" { completed.insert("achievement") }
            if transaction.id.hasPrefix("review:") || transaction.id == "phase6:education" { completed.insert("review") }
        }
        return completed
    }

    var phaseSixPersonalizedOfferTitles: [String] {
        let taste = tasteMemoryRecords.first.map { ([$0.reaction] + $0.tags).joined(separator: " ").lowercased() } ?? ""
        if taste.contains("bright") || taste.contains("acid") {
            return ["10% off a bright washed lot", "Try the V60 mission for bonus Beans"]
        }
        if orderHistory.contains(where: { $0.items?.contains(where: { $0.name.localizedCaseInsensitiveContains("espresso") }) == true }) {
            return ["Early access to the next espresso lot", "A milk-base recipe matched to your recent order"]
        }
        return ["A curated starter offer based on your coffee history", "Complete a brewing lesson for bonus Beans"]
    }

    var phaseSixLimitedLotTitles: [String] {
        activeSeasonalEvents.filter { $0.enabled }.map { "\($0.name) · \($0.subtitleEN)" }
    }

    /// Coffee Club is explicitly curated in Admin > Live Controls > Coffee Club.
    /// The fallback supports whole beans and the weekly drip-bag plan.
    var coffeeClubEligibleProducts: [ContentView.Product] {
        let configuredIDs = Set(remoteAppSettings?.coffeeClub?.productIDs ?? [])
        if !configuredIDs.isEmpty {
            return products.filter {
                (defaultPrepaidPlanType(for: $0) != nil || isEquipmentConsumable($0) || configuredIDs.contains($0.id)) && $0.isAvailableForSale
            }
        }

        return products.filter { product in
            let normalizedName = product.name.lowercased().replacingOccurrences(of: "&", with: "and")
            let excludedAccessoryNames = [
                "coffee brew water", "coffee scale", "coffee server", "coffee spoon",
                "rdt", "bean doser", "v60 dripper", "v60 filters"
            ]
            let isAccessory = excludedAccessoryNames.contains { normalizedName.contains($0) }
            let isHawarIslandsCoffee = normalizedName.contains("hawar islands")
            return (defaultPrepaidPlanType(for: product) != nil || isEquipmentConsumable(product) || isHawarIslandsCoffee)
                && (!isAccessory || defaultPrepaidPlanType(for: product) != nil)
                && product.isAvailableForSale
        }
    }

}

private struct CoffeeShelfButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.95 : 1)
            .opacity(configuration.isPressed ? 0.82 : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.14), value: configuration.isPressed)
    }
}
