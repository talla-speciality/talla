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
    func productCard(product: Product, showDescription: Bool) -> some View {
        let tasteSummary = productTasteSummary(for: product)
        let cardMinimumHeight: CGFloat = showDescription ? (isCompact ? 264 : 286) : (isCompact ? 314 : 338)
        let shouldShowAlertButton = !product.isAvailableForSale || isAlertEnabled(product)

        return VStack(alignment: .leading, spacing: showDescription ? 8 : 10) {
            ZStack(alignment: .topTrailing) {
                ProductThumbnail(imageURL: product.imageURL, size: nil, cornerRadius: 10)
                    .frame(height: showDescription ? (isCompact ? 124 : 138) : (isCompact ? 148 : 160))

                HStack(spacing: 5) {
                    ForEach(productBadges(for: product).prefix(1), id: \.self) { badge in
                        productBadge(badge)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(9)

                VStack(alignment: .trailing, spacing: 8) {
                    Button {
                        toggleFavorite(product: product)
                    } label: {
                        Image(systemName: isFavorite(product) ? "heart.fill" : "heart")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(isFavorite(product) ? TallaTheme.Colors.ink : primaryTextColor)
                            .symbolEffect(.bounce, value: isFavorite(product))
                            .frame(width: 44, height: 44)
                            .background(cardFillColor.opacity(0.92))
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("product.favorite.\(product.id)")
                    .accessibilityLabel(isFavorite(product)
                        ? AppLocalization.text("remove_from_favorites", fallback: "Remove from favorites")
                        : AppLocalization.text("add_to_favorites", fallback: "Add to favorites"))

                    if shouldShowAlertButton {
                        Button {
                            Task {
                                await toggleAlert(product: product)
                            }
                        } label: {
                            Image(systemName: isAlertEnabled(product) ? "bell.fill" : "bell")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(isAlertEnabled(product) ? TallaTheme.Colors.ink : primaryTextColor)
                                .symbolEffect(.bounce, value: isAlertEnabled(product))
                                .frame(width: 44, height: 44)
                                .background(cardFillColor.opacity(0.92))
                                .clipShape(Circle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(isAlertEnabled(product)
                            ? AppLocalization.text("remove_alert", fallback: "Remove alert")
                            : AppLocalization.text("notify_when_available", fallback: "Notify when available"))
                    }

                }
                .padding(9)
            }

            VStack(alignment: .leading, spacing: 8) {
                Text(productCountryOfOrigin(for: product) ?? product.categoryLabel)
                    .font(labelFont(size: 10, weight: .semibold))
                    .tracking(AppLocalization.letterSpacing(1.1))
                    .textCase(.uppercase)
                    .foregroundColor(tertiaryTextColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .frame(height: 16, alignment: .leading)
                    .accessibilityLabel(productCountryOfOrigin(for: product).map {
                        "\(AppLocalization.text("country_of_origin", fallback: "Country of origin")): \($0)"
                    } ?? product.categoryLabel)

                Text(product.name)
                    .font(titleFont(size: showDescription ? (isCompact ? 16 : 18) : (isCompact ? 18 : 20)))
                    .foregroundColor(primaryTextColor)
                    .lineLimit(2)
                    .lineSpacing(1)
                    .minimumScaleFactor(0.78)
                    .frame(minHeight: showDescription ? 34 : 42, alignment: .topLeading)

                if showDescription {
                    Text(tasteSummary)
                        .font(bodyFont(size: isCompact ? 11 : 12))
                        .foregroundColor(secondaryTextColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)
                        .frame(maxWidth: .infinity, minHeight: 16, alignment: .leading)
                }
            }

            Spacer(minLength: 0)

            if !showDescription {
                if product.hasVariantChoices, let variant = selectedVariant(for: product) {
                        Text(variant.title)
                        .font(bodyFont(size: 12))
                        .foregroundColor(secondaryTextColor)
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .minimumScaleFactor(0.82)
                        .frame(maxWidth: .infinity, minHeight: 20, alignment: .leading)
                } else {
                    Text(" ")
                        .font(bodyFont(size: 12))
                        .lineLimit(1)
                        .frame(height: 20)
                        .accessibilityHidden(true)
                }
            }

            HStack(alignment: .center, spacing: 10) {
                Text(displayedProductPrice(selectedVariant(for: product)?.price ?? product.price))
                    .font(labelFont(size: isCompact ? 14 : 15, weight: .bold))
                    .foregroundColor(product.isAvailableForSale ? TallaTheme.Colors.ink : tertiaryTextColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .frame(maxWidth: .infinity, minHeight: 18, alignment: .leading)

                Button {
                    if product.hasVariantChoices {
                        recordRecentlyViewed(product)
                        selectedProduct = product
                    } else {
                        addToCart(product: product)
                    }
                } label: {
                    Image(systemName: product.hasVariantChoices ? "slider.horizontal.3" : "plus")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(product.isAvailableForSale ? Color.white : tertiaryTextColor)
                        .frame(width: 42, height: 36)
                        .background(product.isAvailableForSale ? TallaTheme.Colors.accent : tertiaryTextColor.opacity(0.12), in: Capsule())
                }
                .buttonStyle(.plain)
                .disabled(!product.isAvailableForSale || selectedVariant(for: product) == nil)
            }
            .frame(maxWidth: .infinity, minHeight: showDescription ? 44 : 50, alignment: .bottom)
        }
        .padding(showDescription ? 10 : 14)
        .background(
            RoundedRectangle(cornerRadius: TallaTheme.CornerRadius.card, style: .continuous)
                .fill(cardFillColor)
        )
        .overlay(
            RoundedRectangle(cornerRadius: TallaTheme.CornerRadius.card, style: .continuous)
                .stroke(TallaTheme.Colors.ink.opacity(isLightAppearance ? 0.14 : 0.08), lineWidth: 1)
        )
        .frame(maxWidth: .infinity, minHeight: cardMinimumHeight, alignment: .topLeading)
        .hoverEffect(.lift)
        .contentShape(RoundedRectangle(cornerRadius: TallaTheme.CornerRadius.card, style: .continuous))
        .onTapGesture {
            recordRecentlyViewed(product)
            selectedProduct = product
        }
    }

    func signatureRoastCard(_ product: Product) -> some View {
        let notes = productTasteNotes(for: product)
        let compactCardWidth: CGFloat = 176

        return VStack(alignment: .leading, spacing: 7) {
            ProductThumbnail(imageURL: product.imageURL, size: nil, cornerRadius: 14)
                .frame(maxWidth: .infinity)
                .frame(height: isCompact ? 122 : 146)

            VStack(alignment: .leading, spacing: 4) {
                Text(productOriginLabel(for: product))
                    .font(labelFont(size: 8, weight: .bold))
                    .tracking(AppLocalization.letterSpacing(1))
                    .textCase(.uppercase)
                    .foregroundColor(readableBrandGoldColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.76)

                Text(customerFacingProductName(for: product))
                    .font(titleFont(size: isCompact ? 15 : 16))
                    .foregroundColor(primaryTextColor)
                    .lineLimit(2)
                    .lineSpacing(1)
                    .minimumScaleFactor(0.78)
                    .frame(height: 38, alignment: .topLeading)

                HStack(spacing: 5) {
                    ForEach(notes.prefix(2), id: \.self) { note in
                        Text(note)
                            .font(labelFont(size: 8, weight: .bold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.72)
                            .foregroundColor(primaryTextColor)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 4)
                            .background(TallaTheme.Colors.accent.opacity(isLightAppearance ? 0.12 : 0.16))
                            .clipShape(Capsule())
                    }
                }
                .frame(height: 22, alignment: .leading)
            }

            HStack(spacing: 8) {
                Text(displayedProductPrice(selectedVariant(for: product)?.price ?? product.price))
                    .font(labelFont(size: 11, weight: .bold))
                    .foregroundColor(product.isAvailableForSale ? TallaTheme.Colors.ink : tertiaryTextColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)

                Spacer(minLength: 0)

                Button {
                    if product.hasVariantChoices {
                        recordRecentlyViewed(product)
                        selectedProduct = product
                    } else {
                        addToCart(product: product)
                    }
                } label: {
                    Text(signatureRoastActionTitle(for: product))
                        .font(labelFont(size: 8, weight: .bold))
                        .tracking(AppLocalization.letterSpacing(0.6))
                        .textCase(.uppercase)
                        .lineLimit(1)
                        .minimumScaleFactor(0.68)
                        .foregroundStyle(product.isAvailableForSale ? Color.white : tertiaryTextColor)
                        .frame(width: 82)
                        .padding(.vertical, 7)
                        .tallaGlassCapsule(tint: TallaTheme.Colors.accent, enabled: product.isAvailableForSale)
                }
                .buttonStyle(.plain)
                .disabled(!product.isAvailableForSale || selectedVariant(for: product) == nil)
            }
            .frame(height: 30, alignment: .center)
        }
        .padding(10)
        .frame(width: isCompact ? compactCardWidth : nil, height: isCompact ? 258 : 288, alignment: .topLeading)
        .frame(maxWidth: isCompact ? nil : .infinity, alignment: .topLeading)
        .background(cardFillColor)
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(TallaTheme.Colors.ink.opacity(isLightAppearance ? 0.14 : 0.08), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .onTapGesture {
            recordRecentlyViewed(product)
            selectedProduct = product
        }
        .hoverEffect(.lift)
    }

    func signatureRoastActionTitle(for product: Product) -> String {
        if !product.isAvailableForSale {
            return AppLocalization.text("sold_out", fallback: "Sold Out")
        }

        return product.hasVariantChoices
            ? AppLocalization.text("options", fallback: "Options")
            : AppLocalization.text("add", fallback: "Add")
    }

    func customerFacingProductName(for product: Product) -> String {
        let cleanedName = customerFacingText(product.name)
        return cleanedName.isEmpty ? AppLocalization.text("this_product", fallback: "this product") : cleanedName
    }

    func customerFacingText(_ text: String) -> String {
        var cleaned = text
            .replacingOccurrences(of: "<[^>]+>", with: " ", options: .regularExpression)
            .replacingOccurrences(of: "&nbsp;", with: " ")
            .replacingOccurrences(of: "&amp;", with: "&")
            .replacingOccurrences(of: "&quot;", with: "\"")
            .replacingOccurrences(of: "&#39;", with: "'")
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
            .joined(separator: " ")

        let prefixes = [
            "Product Description:",
            "Description:",
            "Product Details:",
            "Product Experience:",
            "Product Quality:"
        ]

        var removedPrefix = true
        while removedPrefix {
            removedPrefix = false
            for prefix in prefixes where cleaned.range(of: prefix, options: [.caseInsensitive, .anchored]) != nil {
                cleaned = String(cleaned.dropFirst(prefix.count))
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                removedPrefix = true
            }
        }

        return cleaned
    }

    func productOriginLabel(for product: Product) -> String {
        if let countryOfOrigin = productCountryOfOrigin(for: product) {
            return AppLocalization.catalogOption(countryOfOrigin)
        }

        return product.categoryLabel.isEmpty
            ? AppLocalization.text("signature_roast_origin_fallback", fallback: "Signature Roast")
            : product.categoryLabel
    }

    func productCountryOfOrigin(for product: Product) -> String? {
        // A gift box can contain coffees from several origins, but the box
        // itself does not have a single coffee origin.
        guard ["coffee-beans", "arabic-coffee-beans", "drip-bags", "coffee-capsules"].contains(product.categoryKey) else { return nil }

        if let countryOfOrigin = product.countryOfOrigin {
            return AppLocalization.catalogOption(countryOfOrigin)
        }

        return firstMatchedValue(in: normalizedSearchText(for: product), matches: [
            ("ethiopia", "Ethiopia"),
            ("colombia", "Colombia"),
            ("brazil", "Brazil"),
            ("yemen", "Yemen"),
            ("kenya", "Kenya"),
            ("guatemala", "Guatemala"),
            ("costa rica", "Costa Rica"),
            ("greece", "Greece"),
            ("qatar", "Qatar"),
            ("united arab emirates", "United Arab Emirates"),
            ("emirati", "United Arab Emirates"),
            ("kuwait", "Kuwait")
        ])
    }

    func productTasteNotes(for product: Product) -> [String] {
        let notes = productTasteSummary(for: product)
            .components(separatedBy: " - ")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        if notes.isEmpty {
            return [
                AppLocalization.text("taste_note_balanced", fallback: "Balanced"),
                AppLocalization.text("taste_note_sweet", fallback: "Sweet")
            ]
        }

        if notes.count == 1 {
            return notes + [AppLocalization.text("taste_note_clean", fallback: "Clean")]
        }

        return Array(notes.prefix(2))
    }

    func productTasteSummary(for product: Product) -> String {
        let searchableText = normalizedSearchText(for: product)
        let isCoffee = ["coffee-beans", "arabic-coffee-beans", "drip-bags", "coffee-capsules"].contains(product.categoryKey)
        guard isCoffee else {
            switch product.categoryKey {
            case "desserts": return AppLocalization.text("crmb_card_summary", fallback: "CRMB by Talla · Pairs well with coffee")
            case "ready-made-drinks", "summer-drinks": return AppLocalization.text("ready_drink_card_summary", fallback: "Ready to drink")
            case "coffee-equipment": return AppLocalization.text("equipment_card_summary", fallback: "Brewing gear")
            case "cups": return AppLocalization.text("cups_card_summary", fallback: "Reusable cup")
            case "spreads": return AppLocalization.text("spreads_card_summary", fallback: "Pantry pick")
            case "gifts": return AppLocalization.text("gifts_card_summary", fallback: "Gift box")
            default: return product.categoryLabel
            }
        }
        let matchedNotes = orderedUniqueValues(tasteNoteMatches(in: searchableText))

        if !matchedNotes.isEmpty {
            return matchedNotes.prefix(3).joined(separator: " - ")
        }

        if ["coffee-beans", "arabic-coffee-beans", "drip-bags", "coffee-capsules"].contains(product.categoryKey) {
            return AppLocalization.text("coffee_card_default_taste", fallback: "Balanced - Sweet - Clean")
        }

        switch product.categoryKey {
        case "ready-made-drinks":
            return AppLocalization.text("ready_drink_card_summary", fallback: "Ready to drink")
        case "summer-drinks":
            return AppLocalization.text("summer_box_card_summary", fallback: "Seasonal drink box")
        case "cups":
            return AppLocalization.text("cups_card_summary", fallback: "Reusable cup")
        case "coffee-equipment":
            return AppLocalization.text("equipment_card_summary", fallback: "Brewing gear")
        case "gifts":
            return AppLocalization.text("gifts_card_summary", fallback: "Gift box")
        case "arabic-coffee", "arabic-coffee-beans":
            return AppLocalization.text("arabic_card_summary", fallback: "Arabic coffee")
        default:
            return product.categoryLabel.isEmpty
                ? AppLocalization.text("product_card_summary_fallback", fallback: "Talla pick")
                : product.categoryLabel
        }
    }

    func tasteNoteMatches(in searchableText: String) -> [String] {
        let notes: [(keyword: String, note: String)] = [
            (keyword: "berry", note: "Berries"),
            (keyword: "berries", note: "Berries"),
            (keyword: "floral", note: "Floral"),
            (keyword: "jasmine", note: "Floral"),
            (keyword: "chocolate", note: "Chocolate"),
            (keyword: "cocoa", note: "Chocolate"),
            (keyword: "caramel", note: "Caramel"),
            (keyword: "citrus", note: "Citrus"),
            (keyword: "orange", note: "Citrus"),
            (keyword: "fruit", note: "Fruity"),
            (keyword: "nut", note: "Nutty"),
            (keyword: "honey", note: "Honey"),
            (keyword: "vanilla", note: "Vanilla")
        ]

        return notes.compactMap { pair in
            searchableText.contains(pair.keyword) ? AppLocalization.catalogOption(pair.note) : nil
        }
    }

    func productMetadataChips(for product: Product) -> [(icon: String, title: String)] {
        let isCoffee = ["coffee-beans", "arabic-coffee-beans", "drip-bags", "coffee-capsules"].contains(product.categoryKey)
        guard isCoffee else { return [] }

        if product.categoryKey == "gifts" {
            return [
                ("gift.fill", AppLocalization.text("gift_box", fallback: "Gift box")),
                ("tag.fill", product.categoryLabel)
            ]
        }

        let searchableText = normalizedSearchText(for: product)
        var chips: [(icon: String, title: String)] = []

        if let roast = firstMatchedValue(in: searchableText, matches: [
            ("light roast", "Light"),
            ("medium roast", "Medium"),
            ("dark roast", "Dark"),
            ("light", "Light"),
            ("medium", "Medium"),
            ("dark", "Dark")
        ]) {
            chips.append(("flame.fill", roast))
        }

        if let process = firstMatchedValue(in: searchableText, matches: [
            ("anaerobic", "Anaerobic"),
            ("natural", "Natural"),
            ("washed", "Washed"),
            ("honey", "Honey")
        ]) {
            chips.append(("sparkles", process))
        }

        chips.append(("drop.fill", productBrewChipTitle(for: product)))

        return Array(chips.prefix(2))
    }

    func productMetadataChip(icon: String, title: String) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 9, weight: .bold))

            Text(title)
                .font(labelFont(size: 9, weight: .bold))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .foregroundColor(readableBrandGoldColor)
        .padding(.horizontal, 8)
        .padding(.vertical, 7)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(TallaTheme.Colors.accent.opacity(isLightAppearance ? 0.10 : 0.14))
        .clipShape(Capsule())
    }

    func productBrewChipTitle(for product: Product) -> String {
        let searchableText = normalizedSearchText(for: product)

        if product.categoryKey == "ready-made-drinks" { return AppLocalization.catalogOption("Chilled") }
        if product.categoryKey == "summer-drinks" { return AppLocalization.catalogOption("Share") }
        if product.categoryKey == "cups" { return AppLocalization.catalogOption("Serve") }
        if product.categoryKey == "coffee-equipment" { return AppLocalization.catalogOption("Gear") }
        if product.categoryKey == "coffee-capsules" { return AppLocalization.catalogOption("Capsule") }
        if searchableText.contains("espresso") { return AppLocalization.catalogOption("Espresso") }
        if searchableText.contains("arabic") { return AppLocalization.catalogOption("Arabic") }
        if searchableText.contains("drip") { return AppLocalization.catalogOption("Drip") }
        return "V60"
    }

    func normalizedSearchText(for product: Product) -> String {
        product.catalogClassificationText.lowercased()
    }

    func coffeePassportOriginKey(in text: String) -> String? {
        let normalizedText = text.lowercased()
        if let origin = remotePassportSettings?.origins.first(where: { origin in
            origin.keywords.contains { keyword in
                normalizedText.contains(keyword.lowercased())
            }
        }) {
            return origin.id
        }

        return defaultCoffeePassportOrigins.first { origin in
            normalizedText.contains(origin.id) || normalizedText.contains(origin.title.lowercased())
        }?.id
    }

    func firstMatchedValue(in text: String, matches: [(needle: String, value: String)]) -> String? {
        matches.first { text.contains($0.needle) }.map { AppLocalization.catalogOption($0.value) }
    }

    func orderedUniqueValues(_ values: [String]) -> [String] {
        var seen = Set<String>()
        return values.filter { seen.insert($0).inserted }
    }

    func productBadges(for product: Product) -> [String] {
        var badges: [String] = []
        let normalizedTag = product.tag?.lowercased() ?? ""
        let normalizedName = product.name.lowercased()

        if !product.isAvailableForSale {
            badges.append(AppLocalization.text("back_soon", fallback: "Back soon"))
        } else if normalizedTag.contains("new") {
            badges.append(AppLocalization.text("new", fallback: "New"))
        } else if normalizedTag.contains("limited") {
            badges.append(AppLocalization.text("limited", fallback: "Limited"))
        } else if normalizedTag.contains("staff") {
            badges.append(AppLocalization.text("staff_pick", fallback: "Staff Pick"))
        } else if normalizedTag.contains("popular") || normalizedTag.contains("best") {
            badges.append(AppLocalization.text("popular", fallback: "Popular"))
        }

        if product.categoryKey == "gifts" || product.categoryKey == "summer-drinks" {
            badges.append(AppLocalization.text("gift_ready", fallback: "Gift ready"))
        }

        if product.categoryKey.contains("coffee") && product.isAvailableForSale {
            badges.append(AppLocalization.text("reward_eligible", fallback: "Reward eligible"))
        }

        if isBeanBundleEligible(product) && product.isAvailableForSale {
            badges.insert(AppLocalization.text("bean_bundle_eligible", fallback: "Bundle offer"), at: 0)
        }

        if normalizedName.contains("cold") || normalizedName.contains("iced") {
            badges.append(AppLocalization.text("cold_pick", fallback: "Cold pick"))
        }

        return Array(badges.prefix(2))
    }

    func productBadge(_ title: String) -> some View {
        Text(title)
            .font(labelFont(size: 8, weight: .bold))
            .tracking(AppLocalization.letterSpacing(1.2))
            .textCase(.uppercase)
            .foregroundStyle(readableBrandGoldColor)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(TallaTheme.Colors.brandSoft.opacity(isLightAppearance ? 0.24 : 0.12))
            .clipShape(Capsule(style: .continuous))
    }

    func productDetailSheet(product: Product) -> some View {
        let selectedVariant = selectedVariant(for: product)
        let canPurchase = selectedVariant?.isAvailableForSale ?? product.isAvailableForSale

        return ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 20) {
                productImageGallery(product)

                HStack(alignment: .top, spacing: 12) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(product.categoryLabel)
                            .font(labelFont(size: 10, weight: .bold))
                            .tracking(AppLocalization.letterSpacing(2))
                            .textCase(.uppercase)
                            .foregroundColor(readableBrandGoldColor)

                        Text(product.name)
                            .font(titleFont(size: 28))
                            .foregroundColor(primaryTextColor)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Spacer()

                    Button {
                        toggleFavorite(product: product)
                    } label: {
                        Image(systemName: isFavorite(product) ? "heart.fill" : "heart")
                            .font(.title3.weight(.semibold))
                            .foregroundColor(isFavorite(product) ? TallaTheme.Colors.ink : primaryTextColor)
                            .frame(width: 40, height: 40)
                            .background(cardFillColor, in: Circle())
                            .overlay(Circle().stroke(TallaTheme.Colors.ink.opacity(0.2), lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(isFavorite(product)
                        ? AppLocalization.text("remove_from_favorites", fallback: "Remove from favorites")
                        : AppLocalization.text("add_to_favorites", fallback: "Add to favorites"))

                    if let tag = product.tag {
                        Text(tag)
                            .font(labelFont(size: 9, weight: .bold))
                            .tracking(AppLocalization.letterSpacing(1.8))
                            .textCase(.uppercase)
                            .foregroundColor(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 6)
                            .background(TallaTheme.Colors.accent)
                            .clipShape(Capsule())
                    }
                }

                Text(displayedProductPrice(selectedVariant?.price ?? product.price))
                    .font(displayFont(size: 24))
                    .foregroundColor((selectedVariant?.isAvailableForSale ?? product.isAvailableForSale) ? TallaTheme.Colors.ink : tertiaryTextColor)

                if isBeanBundleEligible(product) && product.isAvailableForSale {
                    Label(
                        AppLocalization.text("bundle_savings_available", fallback: "Bundle savings available"),
                        systemImage: "shippingbox.fill"
                    )
                        .font(labelFont(size: 11, weight: .semibold))
                        .foregroundColor(readableBrandGoldColor)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(TallaTheme.Colors.brandSoft.opacity(isLightAppearance ? 0.24 : 0.12), in: Capsule())
                        .accessibilityIdentifier("product.beanBundleOffer")
                }

                if !ProductCatalogRules.isWinterBox(title: product.catalogSourceText?.components(separatedBy: "\n").first ?? product.name) {
                    productFactsSection(product)
                }

                if let passport = coffeePassportPage(for: product) {
                    coffeePassportSection(passport)
                } else if isTallaBrewPassportEquipment(product) {
                    tallaProductPassportMethods(page: nil)
                }

                if isBrewableCoffee(product) && tasteProfileConfigured {
                    productTasteProfileFitSection(product)
                }

                if product.hasVariantChoices {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(AppLocalization.text("variants", fallback: "VARIANTS"))
                            .font(labelFont(size: 10, weight: .bold))
                            .tracking(AppLocalization.letterSpacing(2))
                            .textCase(.uppercase)
                            .foregroundColor(readableBrandGoldColor)

                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 8)], spacing: 8) {
                            ForEach(product.variants) { variant in
                                Button {
                                    selectedVariantIDs[product.id] = variant.id
                                } label: {
                                    VStack(alignment: .leading, spacing: 5) {
                                        HStack(spacing: 6) {
                                            Text(variant.title)
                                                .font(bodyFont(size: 13))
                                                .foregroundColor(primaryTextColor)
                                                .lineLimit(2)
                                                .minimumScaleFactor(0.8)
                                            Spacer(minLength: 2)
                                            Image(systemName: selectedVariant?.id == variant.id ? "checkmark.circle.fill" : "circle")
                                                .foregroundColor(selectedVariant?.id == variant.id ? TallaTheme.Colors.ink : tertiaryTextColor)
                                        }
                                        HStack {
                                            Text(displayedProductPrice(variant.price))
                                                .font(labelFont(size: 10, weight: .bold))
                                                .foregroundColor(readableBrandGoldColor)
                                            Spacer()
                                            Text(variant.isAvailableForSale ? AppLocalization.text("available", fallback: "Available") : AppLocalization.text("sold_out", fallback: "Sold Out"))
                                                .font(labelFont(size: 8, weight: .bold))
                                                .textCase(.uppercase)
                                                .foregroundColor(variant.isAvailableForSale ? primaryTextColor : tertiaryTextColor)
                                        }
                                    }
                                    .padding(11)
                                    .frame(maxWidth: .infinity, minHeight: 66, alignment: .leading)
                                    .background(cardFillColor)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                                            .stroke(selectedVariant?.id == variant.id ? TallaTheme.Colors.accent : TallaTheme.Colors.accent.opacity(0.14), lineWidth: 1)
                                    )
                                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                    DetailStatusCardView(
                        title: AppLocalization.text("availability", fallback: "Availability"),
                        detail: canPurchase ? AppLocalization.text("ready_to_order", fallback: "Ready to order now") : AppLocalization.text("currently_sold_out", fallback: "Currently sold out"),
                        titleFont: labelFont(size: 10, weight: .bold),
                        detailFont: bodyFont(size: 13),
                        accentColor: TallaTheme.Colors.accent,
                        primaryTextColor: primaryTextColor,
                        backgroundColor: cardFillColor,
                        strokeColor: TallaTheme.Colors.accent.opacity(isLightAppearance ? 0.14 : 0.08)
                    )
                    DetailStatusCardView(
                        title: AppLocalization.text("category", fallback: "Category"),
                        detail: product.categoryLabel,
                        titleFont: labelFont(size: 10, weight: .bold),
                        detailFont: bodyFont(size: 13),
                        accentColor: TallaTheme.Colors.accent,
                        primaryTextColor: primaryTextColor,
                        backgroundColor: cardFillColor,
                        strokeColor: TallaTheme.Colors.accent.opacity(isLightAppearance ? 0.14 : 0.08)
                    )
                }

                VStack(spacing: 12) {
                    if isBrewableCoffee(product) {
                        Button {
                            startBrewing(product: product, useRecommendedRecipe: true)
                        } label: {
                            Label(
                                AppLocalization.text("recommended_recipe", fallback: "Brew the Recommended Recipe"),
                                systemImage: "wand.and.stars"
                            )
                                .font(labelFont(size: 11, weight: .bold))
                                .tracking(AppLocalization.letterSpacing(1.6))
                                .textCase(.uppercase)
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(TallaTheme.Colors.accent)
                                .clipShape(Capsule(style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("product.recommended-recipe.primary")

                    }
                    HStack(spacing: 12) {
                    if !product.isAvailableForSale || isAlertEnabled(product) {
                            Button {
                                Task {
                                    await toggleAlert(product: product)
                                }
                            } label: {
                                Label(
                                    isAlertEnabled(product)
                                        ? AppLocalization.text("notification_on", fallback: "Notification On")
                                        : AppLocalization.text("notify_when_available", fallback: "Notify When Available"),
                                    systemImage: isAlertEnabled(product) ? "bell.fill" : "bell"
                                )
                                    .font(labelFont(size: 10, weight: .bold))
                                    .tracking(AppLocalization.letterSpacing(1.4))
                                    .textCase(.uppercase)
                                    .foregroundColor(primaryTextColor)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(cardFillColor)
                                    .overlay(
                                        Capsule()
                                            .stroke(TallaTheme.Colors.ink.opacity(0.18), lineWidth: 1)
                                    )
                                    .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    Button {
                        addToCart(product: product)
                        selectedProduct = nil
                    } label: {
                        Text((selectedVariant?.isAvailableForSale ?? product.isAvailableForSale) ? AppLocalization.text("add_to_bag", fallback: "Add to Bag") : AppLocalization.text("sold_out", fallback: "Sold Out"))
                            .font(labelFont(size: 11, weight: .bold))
                            .tracking(AppLocalization.letterSpacing(2))
                            .textCase(.uppercase)
                            .foregroundStyle((selectedVariant?.isAvailableForSale ?? product.isAvailableForSale) ? Color.white : tertiaryTextColor)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .tallaGlassCapsule(
                                tint: TallaTheme.Colors.accent,
                                enabled: selectedVariant?.isAvailableForSale ?? product.isAvailableForSale
                            )
                    }
                    .buttonStyle(.plain)
                    .disabled(!(selectedVariant?.isAvailableForSale ?? false))
                }
            }
            .padding(20)
        }
        .background(backgroundGradientColors[0].ignoresSafeArea())
        .presentationDetents([.medium, .large])
    }

    @ViewBuilder
    func productTasteProfileFitSection(_ product: Product) -> some View {
        let score = tastePreferenceScore(for: product)
        let productText = normalizedSearchText(for: product)
        let matchingProfileSignals = tasteProfileLabels.filter { label in
            let keywords: [String]
            switch label {
            case AppLocalization.text("taste_acidity_low", fallback: "Low acidity"):
                keywords = ["smooth", "low acid", "chocolate", "nutty", "brazil"]
            case AppLocalization.text("taste_acidity_balanced", fallback: "Balanced acidity"):
                keywords = ["balanced", "clean", "sweet"]
            case AppLocalization.text("taste_acidity_high", fallback: "Bright acidity"):
                keywords = ["bright", "acid", "citrus", "floral", "fruit", "berry"]
            case AppLocalization.text("taste_sweetness_sweet", fallback: "Sweet"):
                keywords = ["sweet", "caramel", "honey", "chocolate"]
            case AppLocalization.text("taste_body_full", fallback: "Full body"):
                keywords = ["body", "rich", "espresso", "chocolate", "nutty"]
            case AppLocalization.text("taste_body_light", fallback: "Light body"):
                keywords = ["tea", "clean", "floral", "washed"]
            case AppLocalization.text("taste_temperature_iced", fallback: "Iced"):
                keywords = ["iced", "cold", "summer", "refreshing"]
            case AppLocalization.text("taste_style_arabic", fallback: "Arabic coffee"):
                keywords = ["arabic", "qahwa", "cardamom", "yemen"]
            default:
                keywords = [label.lowercased()]
            }
            return keywords.contains(where: { productText.contains($0) })
        }

        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: score >= 0 ? "wand.and.stars" : "slider.horizontal.3")
                    .foregroundColor(readableBrandGoldColor)
                Text("Fits your taste profile")
                    .font(labelFont(size: 10, weight: .bold))
                    .tracking(AppLocalization.letterSpacing(1.5))
                    .textCase(.uppercase)
                    .foregroundColor(primaryTextColor)
                Spacer()
                Text(score >= 10
                     ? AppLocalization.text("taste_match_strong", fallback: "Strong fit")
                     : score >= 4
                        ? AppLocalization.text("taste_match_possible", fallback: "Possible fit")
                        : AppLocalization.text("taste_match_explore", fallback: "Explore beyond your usual"))
                    .font(labelFont(size: 9, weight: .bold))
                    .foregroundColor(readableBrandGoldColor)
            }

            Text(matchingProfileSignals.isEmpty
                 ? AppLocalization.text("taste_match_explore_detail", fallback: "A Talla pick to help you explore beyond your usual cup.")
                 : String(format: AppLocalization.text("taste_match_signals_format", fallback: "This coffee overlaps with %@."), matchingProfileSignals.prefix(2).joined(separator: " and ")))
                .font(bodyFont(size: 13))
                .foregroundColor(secondaryTextColor)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 7) {
                ForEach(Array(tasteProfileLabels.prefix(4)), id: \.self) { label in
                    Text(label)
                        .font(labelFont(size: 9, weight: .bold))
                        .foregroundColor(primaryTextColor)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 6)
                        .background(elevatedSurfaceColor)
                        .clipShape(Capsule())
                }
            }
        }
        .padding(14)
        .background(TallaTheme.Colors.accent.opacity(isLightAppearance ? 0.08 : 0.11))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    func productFactsSection(_ product: Product) -> some View {
        let isCoffee = ["coffee-beans", "arabic-coffee-beans", "drip-bags", "coffee-capsules"].contains(product.categoryKey)
        let summary = productTasteSummary(for: product)
        let facts: [(String, String)]
        if isCoffee {
            var coffeeFacts = [
                (AppLocalization.text("origin", fallback: "Origin"), productCountryOfOrigin(for: product) ?? AppLocalization.text("origin_not_listed", fallback: "Not listed")),
                (AppLocalization.text("tasting_notes", fallback: "Tasting notes"), summary)
            ]
            if let processing = firstMatchedValue(in: normalizedSearchText(for: product), matches: [("anaerobic", "Anaerobic"), ("natural", "Natural"), ("washed", "Washed"), ("honey", "Honey")]) {
                coffeeFacts.append((AppLocalization.text("processing", fallback: "Processing"), processing))
            }
            facts = coffeeFacts
        } else {
            facts = [(AppLocalization.text("product_details", fallback: "Product details"), product.desc.isEmpty ? summary : product.desc)]
        }

        return VStack(alignment: .leading, spacing: 10) {
            Text(AppLocalization.text(isCoffee ? "coffee_facts" : "product_details", fallback: isCoffee ? "Coffee details" : "Product details"))
                .font(labelFont(size: 10, weight: .bold))
                .tracking(AppLocalization.letterSpacing(1.8))
                .textCase(.uppercase)
                .foregroundColor(readableBrandGoldColor)
            ForEach(Array(facts.enumerated()), id: \.offset) { _, fact in
                VStack(alignment: .leading, spacing: 3) {
                    Text(fact.0).font(labelFont(size: 9, weight: .bold)).foregroundColor(tertiaryTextColor)
                    Text(fact.1).font(bodyFont(size: 13)).foregroundColor(primaryTextColor).fixedSize(horizontal: false, vertical: true)
                }
            }
            if !productMetadataChips(for: product).isEmpty {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                    ForEach(Array(productMetadataChips(for: product).enumerated()), id: \.offset) { _, chip in
                        productMetadataChip(icon: chip.icon, title: chip.title)
                    }
                }
                .padding(.top, 2)
            }
        }
        .padding(14)
        .background(cardFillColor)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityIdentifier("product.coffee-facts")
    }

    struct CoffeePassportPage {
        let origin: String
        let profile: String
        let notes: String
        let method: String
        let dose: String
        let water: String
        let temperature: String
        let grind: String
        let brewTime: String
    }

    func coffeePassportPage(for product: Product) -> CoffeePassportPage? {
        let key = ([product.handle, product.name]
            .joined(separator: " ")
            .lowercased()
            .replacingOccurrences(of: "–", with: "-")
            .replacingOccurrences(of: "—", with: "-")
            .replacingOccurrences(of: " ", with: "-"))

        if let guide = remotePassportSettings?.brewGuides?.first(where: { guide in
            guide.productKeywords.contains { keyword in key.contains(keyword.lowercased()) }
        }) {
            return CoffeePassportPage(
                origin: guide.origin,
                profile: guide.profile,
                notes: guide.notes,
                method: guide.method,
                dose: guide.dose,
                water: guide.water,
                temperature: guide.temperature,
                grind: guide.grind,
                brewTime: guide.brewTime
            )
        }

        if key.contains("hawar-islands") || key.contains("hawari-islands") {
            return CoffeePassportPage(
                origin: "Colombia",
                profile: "Balanced, bright, and smooth",
                notes: "Caramel, ripe fruit, and a clean finish",
                method: "V60 / pour-over",
                dose: "15 g coffee",
                water: "250 g water",
                temperature: "93°C",
                grind: "Medium-fine",
                brewTime: "2:45–3:15"
            )
        }

        if key.contains("muharraq") {
            return CoffeePassportPage(
                origin: "Ethiopia",
                profile: "Floral, bright, and aromatic",
                notes: "Floral aromatics, citrus brightness, and stone fruit",
                method: "V60 / pour-over",
                dose: "15 g coffee",
                water: "250 g water",
                temperature: "94°C",
                grind: "Medium-fine",
                brewTime: "2:45–3:15"
            )
        }

        if key.contains("durrat-al-bahrain") || key.contains("durrat-bahrain") {
            return CoffeePassportPage(
                origin: "Brazil",
                profile: "Smooth, sweet, and comforting",
                notes: "Milk chocolate, toasted nuts, and gentle sweetness",
                method: "V60 / pour-over",
                dose: "15 g coffee",
                water: "240 g water",
                temperature: "92°C",
                grind: "Medium",
                brewTime: "2:45–3:15"
            )
        }

        if key.contains("riffa") {
            return CoffeePassportPage(
                origin: "Yemen",
                profile: "Rich, deep, and wine-like",
                notes: "Cocoa, dried fruit, warm spice, and a lingering finish",
                method: "V60 / pour-over",
                dose: "15 g coffee",
                water: "240 g water",
                temperature: "93°C",
                grind: "Medium",
                brewTime: "3:00–3:30"
            )
        }

        if key.contains("al-majd") || key.contains("almajd") {
            return CoffeePassportPage(
                origin: "Qatar",
                profile: "Golden, aromatic, and delicately floral",
                notes: "Cardamom, saffron, rose water, and gentle floral sweetness",
                method: "Arabic coffee / dallah",
                dose: "10 g coffee",
                water: "150 g water",
                temperature: "90–92°C",
                grind: "Fine",
                brewTime: "8–10 min"
            )
        }

        if key.contains("zayed") {
            return CoffeePassportPage(
                origin: "United Arab Emirates",
                profile: "Light, fragrant, and warmly spiced",
                notes: "Cardamom, saffron, golden sweetness, and delicate spice",
                method: "Arabic coffee / dallah",
                dose: "10 g coffee",
                water: "150 g water",
                temperature: "90–92°C",
                grind: "Fine",
                brewTime: "8–10 min"
            )
        }

        return nil
    }

    @ViewBuilder
    func coffeePassportSection(_ page: CoffeePassportPage) -> some View {
        DisclosureGroup {
            VStack(alignment: .leading, spacing: 8) {
                passportFact(title: "Origin", value: page.origin)
                passportFact(title: "Cup profile", value: page.profile)
                passportFact(title: "Tasting notes", value: page.notes)
            }

            Divider().overlay(TallaTheme.Colors.ink.opacity(0.12))

            Text(page.method)
                .font(bodyFont(size: 15).weight(.semibold))
                .foregroundColor(primaryTextColor)

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                productMetadataChip(icon: "scalemass", title: page.dose)
                productMetadataChip(icon: "drop", title: page.water)
                productMetadataChip(icon: "thermometer.medium", title: page.temperature)
                productMetadataChip(icon: "circle.lefthalf.filled", title: page.grind)
            }

            HStack(spacing: 8) {
                Image(systemName: "timer")
                    .foregroundColor(readableBrandGoldColor)
                Text("Target brew time")
                    .font(labelFont(size: 10, weight: .bold))
                    .foregroundColor(secondaryTextColor)
                Spacer()
                Text(page.brewTime)
                    .font(bodyFont(size: 13).weight(.semibold))
                    .foregroundColor(primaryTextColor)
            }
            .padding(.top, 14)

            // Keep the method passport and xBloom recipe inside the same product-card
            // passport so the customer sees one unified Talla Passport section.
            tallaProductPassportMethods(page: page)

        } label: {
            HStack(spacing: 8) {
                Image(systemName: "point.3.connected.trianglepath.dotted")
                    .foregroundColor(readableBrandGoldColor)
                VStack(alignment: .leading, spacing: 3) {
                    Text("COFFEE PASSPORT")
                        .font(labelFont(size: 10, weight: .bold))
                        .tracking(AppLocalization.letterSpacing(1.8))
                        .foregroundColor(readableBrandGoldColor)
                    Text("\(page.origin) · \(page.method)")
                        .font(bodyFont(size: 12).weight(.semibold))
                        .foregroundColor(secondaryTextColor)
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                Text("BREW GUIDE")
                    .font(labelFont(size: 9, weight: .bold))
                    .tracking(AppLocalization.letterSpacing(1.4))
                    .foregroundColor(tertiaryTextColor)
            }
        }
        .tint(readableBrandGoldColor)
        .padding(14)
        .background(TallaTheme.Colors.accent.opacity(isLightAppearance ? 0.08 : 0.11))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityIdentifier("product.coffee-passport")
    }

    func tallaProductPassportMethods(page: CoffeePassportPage?) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "sparkles")
                    .foregroundColor(readableBrandGoldColor)
                VStack(alignment: .leading, spacing: 2) {
                    Text("BREW PASSPORT")
                        .font(labelFont(size: 10, weight: .bold))
                        .tracking(AppLocalization.letterSpacing(1.6))
                        .foregroundColor(readableBrandGoldColor)
                    Text("Tap a method to reveal its recipe")
                        .font(bodyFont(size: 11))
                        .foregroundColor(primaryTextColor)
                }
                Spacer(minLength: 0)
            }

            HStack(spacing: 8) {
                productPassportMethodCard(
                    title: "V60",
                    detail: "Pour over",
                    icon: "triangle",
                    tint: Color(hex: 0x6F8B55),
                    isExpanded: expandedProductPassportMethod == "v60"
                ) { expandedProductPassportMethod = expandedProductPassportMethod == "v60" ? nil : "v60" }
                productPassportMethodCard(
                    title: "Espresso",
                    detail: "Dial in",
                    icon: "dial.medium",
                    tint: Color(hex: 0xA86B45),
                    isExpanded: expandedProductPassportMethod == "espresso"
                ) { expandedProductPassportMethod = expandedProductPassportMethod == "espresso" ? nil : "espresso" }
                productPassportMethodCard(
                    title: "xBloom",
                    detail: "Automated",
                    icon: "wand.and.stars",
                    tint: Color(hex: 0x6686A5),
                    isExpanded: expandedProductPassportMethod == "xbloom"
                ) { expandedProductPassportMethod = expandedProductPassportMethod == "xbloom" ? nil : "xbloom" }
            }

            if let expandedProductPassportMethod {
                productPassportRecipePanel(method: expandedProductPassportMethod, page: page)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.34, dampingFraction: 0.82), value: expandedProductPassportMethod)
        .padding(14)
        .background(TallaTheme.Colors.accent.opacity(isLightAppearance ? 0.06 : 0.10))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityIdentifier("product.talla-brew-passport")
    }

    func isTallaBrewPassportEquipment(_ product: Product) -> Bool {
        let text = product.catalogClassificationText.lowercased()
        return text.contains("v60") || text.contains("espresso") || text.contains("xbloom") || text.contains("x-bloom")
    }

    func productPassportMethodCard(title: String, detail: String, icon: String, tint: Color, isExpanded: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 7) {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(isExpanded ? .white : tint)
                    .frame(width: 30, height: 30)
                    .background(isExpanded ? tint : tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 9, style: .continuous))

                Text(title)
                    .font(bodyFont(size: 12).weight(.bold))
                    .foregroundColor(primaryTextColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)

                Text(detail)
                    .font(labelFont(size: 9, weight: .semibold))
                    .foregroundColor(isExpanded ? tint : secondaryTextColor)
                    .lineLimit(1)
            }
            .padding(10)
            .frame(maxWidth: .infinity, minHeight: 88, alignment: .topLeading)
            .background(cardFillColor)
            .overlay(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .stroke(isExpanded ? tint.opacity(0.72) : tint.opacity(0.22), lineWidth: isExpanded ? 1.5 : 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Show \(title) recipe")
        .accessibilityValue(isExpanded ? "Expanded" : "Collapsed")
    }

    func productPassportRecipePanel(method: String, page: CoffeePassportPage?) -> some View {
        let rows: [(String, String)]
        let title: String
        let tint: Color

        switch method {
        case "v60":
            title = "V60 starting recipe"
            tint = Color(hex: 0x6F8B55)
            rows = [
                ("Dose", page?.dose ?? "15 g coffee"),
                ("Water", page?.water ?? "250 g water"),
                ("Temperature", page?.temperature ?? "93°C"),
                ("Grind", page?.grind ?? "Medium-fine"),
                ("Time", page?.brewTime ?? "2:45–3:15")
            ]
        case "espresso":
            title = "Espresso starting recipe"
            tint = Color(hex: 0xA86B45)
            rows = [("Dose", "18 g"), ("Yield", "36 g"), ("Ratio", "1:2"), ("Time", "25–32 s")]
        default:
            title = "xBloom starting recipe"
            tint = Color(hex: 0x6686A5)
            rows = [("Dose", "15 g"), ("Water", "250 ml"), ("Grind", "62"), ("Pour", "Spiral · 3.0 ml/s"), ("Temp", "93°C")]
        }

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(title)
                    .font(bodyFont(size: 13).weight(.bold))
                    .foregroundColor(primaryTextColor)
                Spacer()
                Image(systemName: "checkmark.seal.fill")
                    .foregroundColor(tint)
            }

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                    VStack(alignment: .leading, spacing: 3) {
                        Text(row.0.uppercased())
                            .font(labelFont(size: 8, weight: .bold))
                            .tracking(0.8)
                            .foregroundColor(tertiaryTextColor)
                        Text(row.1)
                            .font(bodyFont(size: 12).weight(.semibold))
                            .foregroundColor(primaryTextColor)
                            .lineLimit(2)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(9)
                    .background(tint.opacity(isLightAppearance ? 0.07 : 0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
            }
        }
        .padding(12)
        .background(cardFillColor)
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(tint.opacity(0.22), lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .accessibilityIdentifier("product.talla-brew-passport.\(method).recipe")
    }

    @ViewBuilder
    func passportFact(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(labelFont(size: 9, weight: .bold))
                .foregroundColor(tertiaryTextColor)
            Text(value)
                .font(bodyFont(size: 13))
                .foregroundColor(primaryTextColor)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    @ViewBuilder
    func productImageGallery(_ product: Product) -> some View {
        let images = product.imageURLs
        if images.count > 1 {
            TabView {
                ForEach(Array(images.enumerated()), id: \.element) { index, imageURL in
                    ProductThumbnail(imageURL: imageURL, size: nil, cornerRadius: 22)
                        .accessibilityLabel("\(product.name), photo \(index + 1) of \(images.count)")
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
                        .frame(height: 240)
        } else {
            ProductThumbnail(imageURL: images.first, size: nil, cornerRadius: 22)
                .frame(height: 240)
                .accessibilityLabel(product.name)
        }
    }

    func isBrewableCoffee(_ product: Product) -> Bool {
        ["coffee-beans", "arabic-coffee-beans", "drip-bags", "coffee-capsules"].contains(product.categoryKey)
    }

    func collectionTile(eyebrow: String, name: String, desc: String, accent: String, systemImage: String, color: Color, categoryKey: String) -> some View {
        Button {
            openShop(category: categoryKey)
        } label: {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(eyebrow)
                            .font(labelFont(size: 10, weight: .bold))
                            .tracking(AppLocalization.letterSpacing(2.4))
                            .textCase(.uppercase)
                            .foregroundColor(readableBrandGoldColor)

                        Text(name)
                            .font(titleFont(size: 22))
                            .foregroundColor(primaryTextColor)
                    }

                    Spacer()

                    Image(systemName: systemImage)
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundColor(readableBrandGoldColor)
                }

                Text(desc)
                    .font(bodyFont(size: 14))
                    .foregroundColor(secondaryTextColor)
                    .fixedSize(horizontal: false, vertical: true)

                Spacer(minLength: 0)

                HStack(alignment: .center) {
                    Text(accent)
                        .font(bodyFont(size: 12))
                        .foregroundColor(tertiaryTextColor)
                        .fixedSize(horizontal: false, vertical: true)

                    Spacer(minLength: 10)

                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(TallaTheme.Colors.ink.opacity(0.72))
                }
            }
            .padding(22)
            .frame(maxWidth: .infinity, minHeight: 190, alignment: .leading)
            .background(
                LinearGradient(
                    colors: [color.opacity(0.78), color.opacity(0.56)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    func featureItem(symbol: String, eyebrow: String, title: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: eyebrow.isEmpty ? 0 : 8) {
                    if !eyebrow.isEmpty {
                        Text(eyebrow)
                            .font(labelFont(size: 10, weight: .bold))
                            .tracking(AppLocalization.letterSpacing(2.4))
                            .textCase(.uppercase)
                            .foregroundColor(Color(hex: 0xA46A31))
                    }

                    Text(title)
                        .font(titleFont(size: 17))
                        .foregroundColor(primaryTextColor)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 10)

                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(TallaTheme.Colors.brandSoft.opacity(isLightAppearance ? 0.18 : 0.12))
                    Image(systemName: symbol)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(Color(hex: 0xA46A31))
                }
                .frame(width: 38, height: 38)
            }

            Text(detail)
                .font(bodyFont(size: 13))
                .foregroundColor(secondaryTextColor)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)
        }
        .padding(18)
        .frame(maxWidth: .infinity, minHeight: 154, alignment: .topLeading)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: isLightAppearance
                            ? [
                                TallaTheme.Colors.lightSurface,
                                TallaTheme.Colors.lightElevatedSurface
                            ]
                            : (isOLEDAppearance
                                ? [.black, .black]
                                : [
                                    Color(hex: 0x241A12).opacity(0.94),
                                    elevatedSurfaceColor.opacity(0.96)
                                ]),
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(TallaTheme.Colors.ink.opacity(isLightAppearance ? 0.18 : 0.08), lineWidth: 1)
        )
        .overlay(alignment: .topTrailing) {
            Circle()
                .fill(TallaTheme.Colors.brandSoft.opacity(isLightAppearance ? 0.14 : 0.08))
                .frame(width: 68, height: 68)
                .blur(radius: 10)
                .offset(x: 14, y: -10)
        }
    }

    func loyaltyBenefit(title: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(labelFont(size: 11, weight: .bold))
                .tracking(AppLocalization.letterSpacing(2))
                .textCase(.uppercase)
                .foregroundColor(readableBrandGoldColor)

            Text(detail)
                .font(bodyFont(size: 13))
                .foregroundColor(secondaryTextColor)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(cardFillColor)
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(TallaTheme.Colors.ink.opacity(isLightAppearance ? 0.14 : 0.06), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    func loyaltyRewardsActions(account: LoyaltyAccount) -> some View {
        LoyaltyRewardsActionsView(
            account: account,
            configuration: remoteAppSettings?.loyalty,
            primaryTextColor: primaryTextColor,
            secondaryTextColor: secondaryTextColor,
            tertiaryTextColor: tertiaryTextColor,
            cardFillColor: cardFillColor,
            accentColor: TallaTheme.Colors.accent,
            isLightAppearance: isLightAppearance,
            isRedeemingReward: isRedeemingReward,
            celebrationTrigger: rewardCelebrationTrigger,
            redeemAction: { points, rewardID, rewardTitle in
                Task {
                    await redeemReward(points: points, rewardID: rewardID, rewardTitle: rewardTitle)
                }
            }
        )
    }

    func loyaltyProgressCard(title: String, accent: String, current: Int, target: Int, fraction: Double) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(title)
                    .font(labelFont(size: 11, weight: .bold))
                    .tracking(AppLocalization.letterSpacing(2))
                    .textCase(.uppercase)
                    .foregroundColor(readableBrandGoldColor)

                Spacer()

                Text("\(current)/\(target)")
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
                        .frame(width: max(proxy.size.width * fraction, 10))
                }
            }
            .frame(height: 10)

            Text(accent)
                .font(bodyFont(size: 13))
                .foregroundColor(secondaryTextColor)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .background(cardFillColor)
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(TallaTheme.Colors.ink.opacity(isLightAppearance ? 0.14 : 0.06), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    var expiringRewardsSection: some View {
        ExpiringRewardsSectionView(
            vouchers: expiringVouchers,
            primaryTextColor: primaryTextColor,
            secondaryTextColor: secondaryTextColor,
            accentColor: TallaTheme.Colors.accent,
            cardFillColor: cardFillColor,
            isLightAppearance: isLightAppearance,
            expiryLabel: { voucher in
                voucherExpiryLabel(for: voucher)
            },
            expiresSoon: { voucher in
                voucherExpiresSoon(voucher)
            }
        )
    }

    func loyaltyTransactionsSection(account: LoyaltyAccount) -> some View {
        LoyaltyTransactionsSectionView(
            account: account,
            primaryTextColor: primaryTextColor,
            secondaryTextColor: secondaryTextColor,
            tertiaryTextColor: tertiaryTextColor,
            accentColor: TallaTheme.Colors.accent,
            cardFillColor: cardFillColor,
            isLightAppearance: isLightAppearance
        )
    }

    var walletCallToAction: some View {
        LoyaltyWalletCallToActionView(
            isLoadingWalletPass: isLoadingWalletPass,
            isWalletPassAdded: isLoyaltyPassInWallet,
            tertiaryTextColor: tertiaryTextColor,
            action: {
                Task {
                    await addLoyaltyPassToWallet()
                }
            }
        )
    }

    func formattedRatioValue(_ value: Double) -> String {
        if value == 0 {
            return "0"
        }

        if value.rounded() == value {
            return String(Int(value))
        }

        return String(format: "%.1f", value)
    }

    func displayFont(size: CGFloat) -> Font {
        isArabicInterface ? .system(size: size * displayFontScale, weight: .bold) : .custom("Georgia-Bold", size: size, relativeTo: .largeTitle)
    }

    func titleFont(size: CGFloat) -> Font {
        isArabicInterface ? .system(size: size * titleFontScale, weight: .bold) : .custom("Georgia-Bold", size: size, relativeTo: .title3)
    }

    func bodyFont(size: CGFloat) -> Font {
        isArabicInterface ? .system(size: size * bodyFontScale) : .custom("AvenirNext-Regular", size: size, relativeTo: .body)
    }

    func labelFont(size: CGFloat, weight: Font.Weight) -> Font {
        if isArabicInterface { return .system(size: size * labelFontScale, weight: weight) }
        switch weight {
        case .bold:
            return .custom("AvenirNext-Bold", size: size, relativeTo: .caption)
        case .semibold:
            return .custom("AvenirNext-DemiBold", size: size, relativeTo: .caption)
        default:
            return .custom("AvenirNext-Medium", size: size, relativeTo: .caption)
        }
    }

}
