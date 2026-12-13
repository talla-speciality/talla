import SwiftUI

struct ShopSectionView: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    let activeCategoryTitle: String
    let availableCategories: [ContentView.ShopCategory]
    let filteredProducts: [ContentView.Product]
    let allProductsAreEmpty: Bool
    let isLoadingProducts: Bool
    let loadingError: String?
    let showsBeanBundlePromotion: Bool
    let beanBundleBagCount: Int
    let beanBundleDiscounts: [Int]
    let isCartOpen: Bool
    @Binding var activeCategory: String
    @Binding var searchQuery: String
    @Binding var sortMode: ContentView.ShopSortMode
    let primaryTextColor: Color
    let secondaryTextColor: Color
    let tertiaryTextColor: Color
    let cardFillColor: Color
    let accentColor: Color
    let isLightAppearance: Bool
    let titleFont: Font
    let sectionTitleFont: Font
    let bodyFont: Font
    let labelFont: Font
    let categoryLabelFont: Font
    let categoryBodyFont: Font
    let gridColumns: [GridItem]
    let recentSearches: [String]
    let quickSearches: [(title: String, query: String, categoryKey: String)]
    let guidancePanel: AnyView
    let renderProductCard: (ContentView.Product, Bool) -> AnyView
    let submitSearch: (String) -> Void
    let selectQuickSearch: (String, String) -> Void
    let clearRecentSearches: () -> Void
    let retryLoad: () -> Void
    let categorySelected: () -> Void
    @State private var isSortDialogPresented = false
    @FocusState private var isSearchFocused: Bool

    private var usesArabicTypography: Bool {
        AppLocalization.currentLanguage.effectiveLanguageCode == "ar"
    }

    private func localizedTracking(_ value: CGFloat) -> CGFloat {
        usesArabicTypography ? 0 : value
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            shopSearchField

            if showsBeanBundlePromotion && (activeCategory == "all" || activeCategory == "coffee-beans" || activeCategory == "arabic-coffee-beans") {
                beanBundlePromotion
            }

            if isSearchFocused || !searchQuery.isEmpty {
                VStack(alignment: .leading, spacing: 14) {
                    shopSearchSuggestions
                }
                .transition(.move(edge: .top).combined(with: .opacity))
            }

            shopCategoriesSection
            shopSortSection

            if isLoadingProducts && allProductsAreEmpty {
                loadingSection
            } else if let loadingError, allProductsAreEmpty {
                errorSection(message: loadingError)
            } else if filteredProducts.isEmpty {
                emptySection
            } else {
                let discoveryBreakIndex = min(4, filteredProducts.count)

                LazyVGrid(columns: gridColumns, spacing: 16) {
                    ForEach(Array(filteredProducts.prefix(discoveryBreakIndex))) { product in
                        renderProductCard(product, true)
                    }
                }

                guidancePanel

                if filteredProducts.count > discoveryBreakIndex {
                    LazyVGrid(columns: gridColumns, spacing: 16) {
                        ForEach(Array(filteredProducts.dropFirst(discoveryBreakIndex))) { product in
                            renderProductCard(product, true)
                        }
                    }
                }
            }
        }
        .animation(.easeInOut(duration: 0.2), value: isSearchFocused)
        .onChange(of: isCartOpen) { _, open in
            if open { isSearchFocused = false }
        }
        .confirmationDialog(
            AppLocalization.text("sort_by", fallback: "Sort by"),
            isPresented: $isSortDialogPresented,
            titleVisibility: .visible
        ) {
            ForEach(ContentView.ShopSortMode.allCases) { mode in
                Button(mode.title) {
                    sortMode = mode
                }
            }

            Button(AppLocalization.text("cancel", fallback: "Cancel"), role: .cancel) { }
        }
    }

    private var beanBundlePromotion: some View {
        let tiers = ["2 + 1", "3 + 1", "4 + 1", "5 + 1"]
        return Button {
            TallaTelemetry.shared.track("bean_bundle_promotion_tapped", properties: ["bag_count": String(beanBundleBagCount)])
            activeCategory = "coffee-beans"
            searchQuery = "bundle"
            isSearchFocused = false
            categorySelected()
        } label: {
            HStack(spacing: 9) {
                VStack(spacing: 0) {
                    Image(systemName: "shippingbox.fill")
                        .font(.system(size: 11, weight: .bold))
                        .symbolEffect(.bounce, value: beanBundleBagCount)
                    Text("+1")
                        .font(.system(size: 23, weight: .black, design: .rounded))
                }
                .foregroundColor(isLightAppearance ? TallaTheme.Colors.brand : TallaTheme.Colors.brandSoft)

                VStack(alignment: .leading, spacing: 2) {
                    Text(beanBundlePromotionTitle)
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundColor(primaryTextColor)
                        .lineLimit(2)
                        .minimumScaleFactor(0.82)
                    Text(beanBundlePromotionDetail)
                        .font(.system(size: 10, weight: .medium, design: .rounded))
                        .foregroundColor(secondaryTextColor)
                        .lineLimit(1)
                }

                Spacer(minLength: 4)

                HStack(spacing: 4) {
                    ForEach(0..<tiers.count, id: \.self) { index in
                        Text("\(beanBundleDiscounts[index])%")
                            .font(.system(size: 9, weight: .bold, design: .rounded))
                            .foregroundColor(index == beanBundleActiveTierIndex ? TallaTheme.Colors.accent : primaryTextColor)
                            .frame(width: 27, height: 24)
                            .background(index == beanBundleActiveTierIndex ? TallaTheme.Colors.brandSoft : cardFillColor, in: Capsule())
                    }
                }

                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(secondaryTextColor)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 7)
            .frame(maxWidth: .infinity, minHeight: 58, alignment: .leading)
            .background(
                isLightAppearance ? TallaTheme.Colors.lightElevatedSurface : cardFillColor,
                in: RoundedRectangle(cornerRadius: 16, style: .continuous)
            )
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(
                (isLightAppearance ? TallaTheme.Colors.brand : TallaTheme.Colors.brandSoft).opacity(0.28),
                lineWidth: 1
            ))
        }
        .buttonStyle(.plain)
        .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityIdentifier("shop.beanBundlePromotion")
        .accessibilityLabel(beanBundlePromotionTitle)
        .accessibilityValue(beanBundlePromotionDetail)
        .accessibilityHint("Opens coffee beans")
    }

    private var beanBundleActiveTierIndex: Int {
        switch beanBundleBagCount {
        case 2: return 0
        case 3: return 1
        case 4: return 2
        case 5...: return 3
        default: return -1
        }
    }

    private var beanBundlePromotionTitle: String {
        if AppLocalization.currentLanguage.effectiveLanguageCode == "ar" {
            switch beanBundleBagCount {
            case 0...1:
                return "أضف \(3 - beanBundleBagCount) أكياس لخصم \(beanBundleDiscounts[0])٪"
            case 2: return "أضف كيساً آخر ووفر \(beanBundleDiscounts[0])٪"
            case 3: return "أضف كيساً آخر ووفر \(beanBundleDiscounts[1])٪"
            case 4: return "أضف كيساً آخر ووفر \(beanBundleDiscounts[2])٪"
            case 5: return "أضف كيساً آخر ووفر \(beanBundleDiscounts[3])٪"
            default: return "تم تفعيل خصم حزمة البن \(beanBundleDiscounts[3])٪"
            }
        }
        switch beanBundleBagCount {
        case 0...1:
            let needed = 3 - beanBundleBagCount
            return "Add \(needed) more bag\(needed == 1 ? "" : "s") · save \(beanBundleDiscounts[0])%"
        case 2: return "Add one more bag · save \(beanBundleDiscounts[0])%"
        case 3: return "Add one more bag · save \(beanBundleDiscounts[1])%"
        case 4: return "Add one more bag · save \(beanBundleDiscounts[2])%"
        case 5: return "Add one more bag · save \(beanBundleDiscounts[3])%"
        default: return "Bean bundle unlocked · save \(beanBundleDiscounts[3])%"
        }
    }

    private var beanBundlePromotionDetail: String {
        if AppLocalization.currentLanguage.effectiveLanguageCode == "ar" {
            switch beanBundleBagCount {
            case 0...1: return "بدون كود"
            case 2...5: return "زد كيساً ووفر أكثر · بدون كود"
            default: return "الخصم يطبق عند الدفع · بدون كود"
            }
        }
        switch beanBundleBagCount {
        case 0...1: return "No code needed"
        case 2...5: return "Add another bag · no code needed"
        default: return "Applied at checkout · no code needed"
        }
    }

    private var shopSearchField: some View {
        HStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(secondaryTextColor)

            TextField(AppLocalization.text("search_shop_placeholder", fallback: "Search products"), text: $searchQuery)
                .textFieldStyle(.plain)
                .font(bodyFont)
                .foregroundColor(primaryTextColor)
                .focused($isSearchFocused)
                .textInputAutocapitalization(.never)
                .disableAutocorrection(true)
                .submitLabel(.search)
                .accessibilityIdentifier("shop.search")
                .onSubmit {
                    submitSearch(searchQuery)
                    isSearchFocused = false
                }

            if !searchQuery.isEmpty {
                Button {
                    searchQuery = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(secondaryTextColor.opacity(0.75))
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(AppLocalization.text("clear_search", fallback: "Clear search"))
            }

            if isSearchFocused {
                Button {
                    isSearchFocused = false
                } label: {
                    Image(systemName: "keyboard.chevron.compact.down")
                        .font(.system(size: 17, weight: .medium))
                        .foregroundColor(secondaryTextColor)
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Hide keyboard")
                .accessibilityIdentifier("shop.search.dismissKeyboard")
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .contentShape(Rectangle())
        .onTapGesture { isSearchFocused = true }
        .background(cardFillColor)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var shopSearchSuggestions: some View {
        VStack(alignment: .leading, spacing: 12) {
            searchChipRow(
                title: AppLocalization.text("quick_searches", fallback: "Quick searches"),
                items: quickSearches.map { ($0.title, $0.query, $0.categoryKey) },
                showClear: false
            )

            if !recentSearches.isEmpty {
                searchChipRow(
                    title: AppLocalization.text("recent_searches", fallback: "Recent searches"),
                    items: recentSearches.map { ($0, $0, "all") },
                    showClear: true
                )
            }
        }
    }

    private func searchChipRow(title: String, items: [(title: String, query: String, categoryKey: String)], showClear: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                    .font(categoryLabelFont)
                    .tracking(localizedTracking(1.6))
                    .textCase(.uppercase)
                    .foregroundColor(TallaTheme.Colors.ink)

                Spacer()

                if showClear {
                    Button(action: clearRecentSearches) {
                        Text(AppLocalization.text("clear", fallback: "Clear"))
                            .font(categoryLabelFont)
                            .foregroundColor(secondaryTextColor)
                    }
                    .buttonStyle(.plain)
                }
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(items.indices, id: \.self) { index in
                        let item = items[index]
                        Button {
                            isSearchFocused = false
                            selectQuickSearch(item.query, item.categoryKey)
                        } label: {
                            Text(item.title)
                                .font(categoryLabelFont)
                                .tracking(localizedTracking(1.2))
                                .textCase(.uppercase)
                                .foregroundColor(primaryTextColor)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 9)
                                .background(cardFillColor)
                                .clipShape(Capsule(style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }

    private var shopSortSection: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(activeCategoryTitle)
                    .font(categoryLabelFont)
                    .tracking(localizedTracking(1.2))
                    .textCase(.uppercase)
                    .foregroundColor(TallaTheme.Colors.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.76)

                Text(resultsCountText)
                    .font(categoryBodyFont)
                    .foregroundColor(secondaryTextColor)
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            if activeCategory != "all" || !searchQuery.isEmpty {
                Button {
                    activeCategory = "all"
                    searchQuery = ""
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(TallaTheme.Colors.ink)
                        .frame(width: 30, height: 30)
                        .background(accentColor.opacity(isLightAppearance ? 0.10 : 0.14))
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(AppLocalization.text("clear", fallback: "Clear"))
            }

            Button {
                isSortDialogPresented = true
            } label: {
                HStack(spacing: 7) {
                    Text("\(AppLocalization.text("sort", fallback: "Sort")): \(sortMode.title)")
                        .font(categoryLabelFont)
                        .tracking(localizedTracking(1.0))
                        .lineLimit(1)
                        .minimumScaleFactor(0.74)

                    Image(systemName: "chevron.down")
                        .font(.system(size: 10, weight: .bold))
                }
                .foregroundColor(primaryTextColor)
                .padding(.horizontal, 12)
                .padding(.vertical, 9)
                .background(cardFillColor)
                .overlay(
                    Capsule(style: .continuous)
                        .stroke(TallaTheme.Colors.ink.opacity(0.18), lineWidth: 1)
                )
                .clipShape(Capsule(style: .continuous))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(cardFillColor)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .id("shop-catalogue")
    }

    private var shopResultsSummary: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(activeCategoryTitle)
                    .font(categoryLabelFont)
                    .tracking(localizedTracking(1.6))
                    .textCase(.uppercase)
                    .foregroundColor(TallaTheme.Colors.ink)

                Text(resultsCountText)
                    .font(categoryBodyFont)
                    .foregroundColor(secondaryTextColor)
            }

            Spacer()

            if activeCategory != "all" || !searchQuery.isEmpty {
                Button {
                    activeCategory = "all"
                    searchQuery = ""
                } label: {
                    Text(AppLocalization.text("clear", fallback: "Clear"))
                        .font(categoryLabelFont)
                        .tracking(localizedTracking(1.6))
                        .textCase(.uppercase)
                        .foregroundColor(TallaTheme.Colors.ink)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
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
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(cardFillColor)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .padding(.top, 12)
        .id("shop-catalogue")
    }

    private var resultsCountText: String {
        if searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            let key = filteredProducts.count == 1 ? "shop_catalog_product_count_one" : "shop_catalog_product_count_many"
            let fallback = filteredProducts.count == 1 ? "%d product" : "%d products"
            return String(format: AppLocalization.text(key, fallback: fallback), filteredProducts.count)
        }

        let key = filteredProducts.count == 1 ? "shop_search_count_one" : "shop_search_count_many"
        let fallback = filteredProducts.count == 1 ? "%d result for \"%@\"" : "%d results for \"%@\""
        return String(format: AppLocalization.text(key, fallback: fallback), filteredProducts.count, searchQuery)
    }

    private var shopCategoriesSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(AppLocalization.text("shop_browse", fallback: "Browse"))
                .font(labelFont)
                .tracking(localizedTracking(4))
                .textCase(.uppercase)
                .foregroundColor(TallaTheme.Colors.ink)

            if horizontalSizeClass == .compact {
                Menu {
                    ForEach(availableCategories) { category in
                        Button {
                            activeCategory = category.key
                            isSearchFocused = false
                            categorySelected()
                        } label: {
                            if activeCategory == category.key {
                                Label(category.title, systemImage: "checkmark")
                            } else {
                                Text(category.title)
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 10) {
                        Text(activeCategoryTitle)
                            .font(categoryLabelFont)
                            .tracking(localizedTracking(0.8))
                            .textCase(.uppercase)
                            .foregroundColor(primaryTextColor)
                        Spacer()
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(TallaTheme.Colors.ink)
                    }
                    .padding(.horizontal, 14)
                    .frame(maxWidth: .infinity, minHeight: 46)
                    .background(cardFillColor)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(TallaTheme.Colors.ink.opacity(0.28), lineWidth: 1)
                    )
                }
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 7) {
                        ForEach(availableCategories) { category in
                            shopCategoryButton(category)
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
        }
    }

    private func shopCategoryButton(_ category: ContentView.ShopCategory) -> some View {
        let isSelected = activeCategory == category.key

        return Button {
            activeCategory = category.key
            isSearchFocused = false
            categorySelected()
        } label: {
            HStack(spacing: 7) {
                categoryButtonIcon(for: category, isSelected: isSelected)

                Text(category.title)
                    .font(categoryLabelFont)
                    .tracking(localizedTracking(0.8))
                    .textCase(.uppercase)
                    .lineLimit(1)
                    .minimumScaleFactor(0.76)
                    .foregroundColor(primaryTextColor)

                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 9, weight: .black))
                        .foregroundColor(TallaTheme.Colors.ink)
                }
            }
            .frame(minHeight: 44, alignment: .leading)
            .padding(.horizontal, 11)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(cardFillColor)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(TallaTheme.Colors.ink.opacity(isSelected ? 0.82 : 0.18), lineWidth: isSelected ? 2 : 1)
            )
        }
        .buttonStyle(.plain)
    }

    private func categoryButtonIcon(for category: ContentView.ShopCategory, isSelected: Bool) -> some View {
        Group {
            if category.key == "coffee-beans" {
                Image(systemName: "capsule.portrait.fill")
                    .rotationEffect(.degrees(28))
            } else {
                Image(systemName: category.symbol)
            }
        }
        .font(.system(size: 15, weight: .semibold))
        .foregroundColor(TallaTheme.Colors.ink)
        .frame(width: 18, height: 18)
    }

    private var loadingSection: some View {
        LazyVGrid(columns: gridColumns, spacing: 16) {
            ForEach(0..<6, id: \.self) { _ in
                productSkeletonCard
            }
        }
        .accessibilityLabel(AppLocalization.text("loading_shop", fallback: "Loading the shop"))
    }

    private var productSkeletonCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(skeletonFill)
                .frame(height: 184)

            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(skeletonFill)
                .frame(width: 92, height: 10)

            RoundedRectangle(cornerRadius: 5, style: .continuous)
                .fill(skeletonFill)
                .frame(height: 22)

            RoundedRectangle(cornerRadius: 5, style: .continuous)
                .fill(skeletonFill)
                .frame(width: 150, height: 22)

            VStack(alignment: .leading, spacing: 7) {
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(skeletonFill)
                    .frame(height: 10)
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(skeletonFill)
                    .frame(width: 132, height: 10)
            }

            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(skeletonFill)
                .frame(width: 78, height: 14)

            RoundedRectangle(cornerRadius: 999, style: .continuous)
                .fill(skeletonFill)
                .frame(height: 38)
        }
        .padding(14)
        .background(cardFillColor)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .redacted(reason: .placeholder)
        .allowsHitTesting(false)
    }

    private var skeletonFill: Color {
        isLightAppearance ? accentColor.opacity(0.13) : Color.white.opacity(0.08)
    }

    private var emptySection: some View {
        VStack(spacing: 14) {
            Text(searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                ? AppLocalization.text("no_products", fallback: "No products match this category right now.")
                : AppLocalization.text("no_search_results", fallback: "No products match that search right now."))
                .font(.system(size: 15, weight: .medium, design: .serif))
                .foregroundColor(secondaryTextColor)

            if !searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Text(AppLocalization.text("try_quick_searches", fallback: "Try a quick search or clear the search."))
                    .font(categoryBodyFont)
                    .foregroundColor(secondaryTextColor)
                    .multilineTextAlignment(.center)
            }

            Button {
                activeCategory = "all"
                searchQuery = ""
            } label: {
                Text(AppLocalization.text("show_all_products", fallback: "Show All Products"))
                    .font(.system(size: 10, weight: .semibold))
                    .tracking(localizedTracking(3))
                    .textCase(.uppercase)
                    .padding(.vertical, 10)
                    .padding(.horizontal, 16)
                    .background(accentColor)
                    .foregroundColor(.white)
                    .cornerRadius(2)
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 48)
    }

    private func errorSection(message: String) -> some View {
        VStack(spacing: 14) {
            Text(AppLocalization.text("shop_load_failed", fallback: "We couldn’t load the shop."))
                .font(.system(size: 16, weight: .semibold, design: .serif))
                .foregroundColor(primaryTextColor)

            Text(message)
                .font(.system(size: 12, weight: .light))
                .multilineTextAlignment(.center)
                .foregroundColor(secondaryTextColor)

            Button(action: retryLoad) {
                Text(AppLocalization.text("retry", fallback: "Retry"))
                    .font(.system(size: 10, weight: .semibold))
                    .tracking(localizedTracking(3))
                    .textCase(.uppercase)
                    .padding(.vertical, 10)
                    .padding(.horizontal, 16)
                    .background(accentColor)
                    .foregroundColor(.white)
                    .cornerRadius(2)
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 48)
    }
}
