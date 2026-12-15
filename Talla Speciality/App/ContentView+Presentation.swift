import Foundation
import SwiftUI
import StoreKit
#if canImport(Security)
import Security
#endif
#if canImport(UIKit) && os(iOS)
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
    // The supplied square artwork has substantial transparent margins.
    // Render once at native tab size so UIKit can tint the mark in both states.
    private static let crmbTabIcon: Image = {
        let size = CGSize(width: 26, height: 26)
        let logo = UIImage(named: "CRMBLogo")
        let icon = UIGraphicsImageRenderer(size: size).image { _ in
            logo?.draw(in: CGRect(x: -10, y: -10, width: 46, height: 46))
        }
        return Image(uiImage: icon.withRenderingMode(.alwaysTemplate))
    }()

    private func mainTabLabel(_ tab: Tab, key: String) -> some View {
        Label {
            Text(remoteTabLabel(key, fallback: tab.title))
        } icon: {
            Group {
                if tab == .bakery {
                    Self.crmbTabIcon
                } else {
                    Image(systemName: tab.systemImage)
                        .symbolVariant(.fill)
                        .font(.system(size: 24, weight: .semibold))
                }
            }
            .frame(width: 26, height: 26)
        }
    }

    func remoteTabLabel(_ key: String, fallback: String) -> String {
        if key == "bakery" { return "CRMB" }
        let value = remoteAppSettings?.ui?.tabLabels[key]?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return value.isEmpty ? fallback : value
    }

    var body: some View {
        presentedContent
            .font(TallaTheme.Fonts.body)
            .tint(TallaTheme.Colors.ink)
            // Keep inputs plain by default. Feature screens opt into their own
            // field treatment when a contained form is actually useful.
            .textFieldStyle(.plain)
            .buttonBorderShape(.roundedRectangle(radius: TallaTheme.CornerRadius.control))
            .controlSize(.large)
            .sensoryFeedback(.selection, trigger: activeTab)
            .onOpenURL(perform: handleDeepLink)
            .onContinueUserActivity(NSUserActivityTypeBrowsingWeb) { activity in
                guard let url = activity.webpageURL else { return }
                handleDeepLink(url)
            }
            .environment(\.locale, Locale(identifier: appLanguage.localeIdentifier))
            .environment(\.layoutDirection, appLanguage.layoutDirection)
            .preferredColorScheme(appearanceMode.colorScheme)
    }

    var rootContent: some View {
        ZStack {
            LinearGradient(
                colors: backgroundGradientColors,
                startPoint: .top,
                endPoint: .bottom
            )
                .ignoresSafeArea()

            Circle()
                .fill(TallaTheme.Colors.accent.opacity(isOLEDAppearance ? 0 : (isLightAppearance ? 0.10 : 0.08)))
                .frame(width: isCompact ? 260 : 420)
                .blur(radius: 18)
                .offset(x: isCompact ? 150 : 320, y: -280)
                .allowsHitTesting(false)
                .accessibilityHidden(true)

            Circle()
                .fill(TallaTheme.Colors.brand.opacity(isOLEDAppearance ? 0 : (isLightAppearance ? 0.06 : 0.09)))
                .frame(width: isCompact ? 220 : 360)
                .blur(radius: 24)
                .offset(x: isCompact ? -160 : -340, y: 340)
                .allowsHitTesting(false)
                .accessibilityHidden(true)

            if showLaunchSplash {
                launchSplashView
                    .transition(.opacity)
                    .zIndex(80)
            } else {
                appTabView

                if cartOpen {
                    cartDrawer
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }

                if !hasSeenWelcome {
                    WelcomeOverlayView(
                        primaryTextColor: primaryTextColor,
                        secondaryTextColor: secondaryTextColor,
                        cardFillColor: elevatedSurfaceColor,
                        accentColor: TallaTheme.Colors.accent,
                        scrimColor: scrimColor,
                        titleFont: displayFont(size: isCompact ? 34 : 42),
                        bodyFont: bodyFont(size: 14),
                        labelFont: labelFont(size: 10, weight: .bold),
                        startAction: {
                            startFirstRunAccountSetup()
                        },
                        choiceAction: { choice in
                            handleWelcomeChoice(choice)
                        },
                        skipAction: {
                            hasSeenWelcome = true
                        }
                    )
                    .transition(.opacity.combined(with: .scale(scale: 0.98)))
                    .zIndex(40)
                }

                if shouldShowFeatureTour {
                    FeatureTourOverlayView(
                        highlights: featureTourHighlights,
                        currentIndex: featureTourIndex,
                        primaryTextColor: primaryTextColor,
                        secondaryTextColor: secondaryTextColor,
                        cardFillColor: elevatedSurfaceColor,
                        accentColor: TallaTheme.Colors.accent,
                        scrimColor: scrimColor,
                        titleFont: displayFont(size: isCompact ? 30 : 36),
                        bodyFont: bodyFont(size: 14),
                        labelFont: labelFont(size: 10, weight: .bold),
                        nextAction: advanceFeatureTour,
                        skipAction: dismissFeatureTour
                    )
                    .transition(.opacity.combined(with: .scale(scale: 0.98)))
                    .zIndex(45)
                }

                if isAnnouncementPopupPresented {
                    announcementPopupView
                        .transition(.opacity.combined(with: .scale(scale: 0.97)))
                        .zIndex(50)
                }

            }
        }
        .onChange(of: remoteAppSettings?.announcement.message) { _, _ in
            presentAnnouncementPopupIfNeeded()
        }
        .onChange(of: hasSeenWelcome) { _, _ in
            presentAnnouncementPopupIfNeeded()
        }
        .onChange(of: showLaunchSplash) { _, _ in
            presentAnnouncementPopupIfNeeded()
        }
        .onChange(of: cartOpen) { _, open in
            if open { dismissKeyboard() }
        }
        .onChange(of: activeTab) { oldTab, newTab in
            if oldTab != newTab { dismissKeyboard() }
        }
    }

    @MainActor
    func presentAnnouncementPopupIfNeeded() {
        guard !showLaunchSplash,
              hasSeenWelcome,
              !didPresentAnnouncementPopupThisSession,
              let announcement = remoteAppSettings?.announcement,
              announcement.enabled,
              !announcement.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              !announcement.message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              !cartOpen,
              checkoutSession == nil,
              selectedProduct == nil,
              articleSession == nil else { return }

        didPresentAnnouncementPopupThisSession = true
        withAnimation(.easeInOut(duration: 0.22)) {
            isAnnouncementPopupPresented = true
        }
    }

    var lifecycleContent: some View {
        rootContent
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: cartOpen)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.28), value: showLaunchSplash)
        .transaction { transaction in
            if reduceMotion {
                transaction.disablesAnimations = true
            }
        }
        .sensoryFeedback(.success, trigger: delightFeedbackTrigger)
        .task {
            guard !didStartInitialLaunchSequence else { return }
            didStartInitialLaunchSequence = true
            if configureReleaseUITestScenarioIfNeeded() { return }
            await runInitialLaunchSequence()
        }
        .task {
            refreshHomeShelfCache()
        }
        .onChange(of: coffeeData.changeToken) { _, _ in
            refreshHomeShelfCache()
        }
        .onChange(of: lastProductsRefreshAt) { _, _ in
            refreshHomeShelfCache()
        }
        .onChange(of: orderHistory.count) { _, _ in
            refreshHomeShelfCache()
        }
        .task {
            while !Task.isCancelled {
                do {
                    try await Task.sleep(nanoseconds: 30_000_000_000)
                } catch {
                    return
                }
                await loadAppSettings()
                if activeTab == .shop || activeTab == .bakery {
                    await refreshProductsIfNeeded()
                }
            }
        }
        .onChange(of: activeTab) { _, newTab in
            guard (newTab == .shop || newTab == .bakery), hasLoadedProducts, !didConfigureReleaseUITest else { return }
            Task {
                await loadPassportSettings()
                await refreshProductsIfNeeded()
            }
        }
        .onChange(of: scenePhase) { _, newPhase in
            guard newPhase == .active else { return }
#if DEBUG
            guard ProcessInfo.processInfo.environment["TALLA_UI_TEST_SCENARIO"] == nil else { return }
#endif
            synchronizeBrewTimerWithClock()
            Task {
                let restoredCredential = restoreSyncedCustomerCredential()
                if restoredCredential, customerProfile == nil {
                    await loadCustomerProfile()
                }
                await loadAppSettings()
                await loadEventSettings()
                await loadPassportSettings()
                guard hasLoadedProducts else { return }
                if activeTab == .shop || activeTab == .bakery {
                    await refreshProductsIfNeeded()
                }
                await refreshWalletPassPresence()
                await refreshNotificationStatus()
                await syncRemotePushTokenIfPossible()
                if customerProfile != nil {
                    await refreshSignedInProfile()
                    await synchronizeCustomerLibrary()
                    await loadOrderHistory()
                    await loadBackendStockAlerts()
                    await loadAddresses()
                    await loadAlertInbox()
                    if !activeEazyShopifyPaymentID.isEmpty, checkoutSession == nil {
                        await refreshActiveEazyShopifyPayment(openHostedCheckout: false)
                    }
                    if !loyaltyEmail.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        await loadLoyaltyAccount()
                    }
                }
                recordLaunchAndRequestReviewIfReady()
            }
        }
        .onChange(of: savedPushDeviceToken) { _, _ in
            Task {
                await syncRemotePushTokenIfPossible()
            }
        }
        .onChange(of: savedCustomerAccessToken) { _, _ in
            Task {
                await syncRemotePushTokenIfPossible()
            }
        }
        .onChange(of: savedLoyaltyEmail) { _, _ in
            syncWidgetSharedState(reload: true)
        }
        .onChange(of: savedFavoriteProductIDs) { _, _ in
            syncWidgetSharedState(reload: true)
        }
        .onChange(of: savedRecentlyViewedProductIDs) { _, _ in
            syncWidgetSharedState(reload: true)
        }
        .onChange(of: savedCartsPayload) { _, _ in
            syncWidgetSharedState(reload: true)
        }
        .onChange(of: cartItems.map { "\($0.id):\($0.quantity)" }.joined(separator: "|")) { _, _ in
            persistActiveCartForSync()
        }
        .onChange(of: savedAppLanguage) { _, _ in
            syncWidgetSharedState(reload: true)
            guard !didConfigureReleaseUITest else { return }
            Task {
                await loadProducts(force: true)
                await loadBrewingMethods(force: true)
            }
        }
        .onChange(of: shortcutDestination) { _, _ in
            handleShortcutDestination()
        }
        .onChange(of: products.count) { _, _ in
            resolvePendingUniversalLinkProduct()
        }
#if canImport(PhotosUI)
        .onChange(of: conciergeImageSelection) { _, newSelection in
            Task {
                await loadConciergeImage(from: newSelection)
            }
        }
#endif
    }

    var presentedContent: some View {
        ZStack {
            lifecycleContent
            if blocksApplicationUse {
                operationalBlockerView
                    .zIndex(200)
            }
        }
        .sheet(item: $checkoutSession, onDismiss: resetPaymentFlowAfterCheckoutDismiss) { session in
            CheckoutWebView(url: session.url)
        }
        .sheet(item: $benefitPaySession, onDismiss: resetPaymentFlowAfterBenefitPayDismiss) { session in
            BenefitPayCheckoutSheet(session: session) {
                benefitPaySession = nil
                paymentFlow.cancel()
            }
        }
#if canImport(Gateway) && canImport(uSDK) && canImport(UIKit)
        .sheet(item: $mastercardPaymentContext, onDismiss: resetPaymentFlowAfterMastercardDismiss) { context in
            MastercardPaymentSheet(context: context, flow: paymentFlow)
        }
#endif
        .sheet(item: $articleSession) { session in
            CheckoutWebView(url: session.url)
        }
        .sheet(item: $selectedProduct) { product in
            productDetailSheet(product: product)
                .tallaSystemSheetSurface()
        }
        .sheet(
            isPresented: Binding(
                get: { selectedCoffeeShelfID != nil },
                set: { isPresented in
                    if !isPresented {
                        selectedCoffeeShelfID = nil
                    }
                }
            )
        ) {
            if let coffeeID = selectedCoffeeShelfID {
                coffeeShelfDetailSheet(coffeeID: coffeeID)
                    .tallaSystemSheetSurface()
            }
        }
        .sheet(item: $socialCoffeeInvite) { invite in
            SocialCoffeeGroupInviteView(invite: invite, products: products, isSignedIn: customerProfile != nil, hasItemsInBag: { !cartItems.isEmpty }, clearBagAction: clearBagForNewFlow, accountAction: {
                accountScrollTarget = nil
                openTab(.account)
            }, checkoutAction: { group in
                guard cartItems.isEmpty else {
                    showToast(message: "Finish or clear your current bag before reviewing this group order.")
                    cartOpen = true
                    return
                }
                requestedSubscriptionPlanType = ""
                cartSubscriptionPlanType = ""
                isCoffeeClubPrepaid = false
                isCafePassPrepaid = false
                suspendedCoffeePass = false
                for line in group.items {
                    guard let product = products.first(where: { $0.id == line.productID }),
                          let variant = product.variants.first(where: { $0.id == line.variantID }),
                          product.isAvailableForSale, variant.isAvailableForSale else { continue }
                    let itemID = cartItemIdentifier(productID: product.id, variantID: variant.id)
                    if let index = cartItems.firstIndex(where: { $0.id == itemID }) {
                        updateCartItemQuantity(at: index, quantity: cartItems[index].quantity + line.quantity)
                    } else {
                        cartItems.append(CartItem(id: itemID, product: product, variant: variant, quantity: line.quantity))
                    }
                }
                isGiftOrder = false
                cartOpen = !cartItems.isEmpty
            })
            .presentationDetents([.medium, .large])
            .tallaSystemSheetSurface()
        }
        .sheet(item: $socialCoffeePassGift) { gift in
            SocialCoffeePassGiftView(gift: gift)
                .presentationDetents([.medium, .large])
                .tallaSystemSheetSurface()
        }
        .sheet(isPresented: $isCoffeeGiftVaultPresented) {
            TallaCoffeeGiftVaultView { gift in
                isCoffeeGiftVaultPresented = false
                socialCoffeePassGift = SocialCoffeePassGift(orderID: gift.orderID, token: gift.token)
            }
            .presentationDetents([.medium, .large])
            .tallaSystemSheetSurface()
        }
        .sheet(isPresented: $isFavoriteShelfPresented) {
            favoriteShelfSheet
                .tallaSystemSheetSurface()
        }
        .sheet(isPresented: $isCartRewardsPresented) {
            cartRewardsSheet
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
                .tallaSystemSheetSurface()
        }
        .sheet(isPresented: $isCoffeeConciergePresented) {
            coffeeConciergeSheet
                .tallaSystemSheetSurface()
        }
        .fullScreenCover(isPresented: $isCheckoutPresented, onDismiss: presentPendingPayment) {
            checkoutView
                .environment(\.locale, Locale(identifier: appLanguage.localeIdentifier))
                .environment(\.layoutDirection, appLanguage.layoutDirection)
        }
        .fullScreenCover(isPresented: $isPostPaymentPresented) {
            postPaymentView
        }
        .fullScreenCover(isPresented: $isAccountOnboardingPresented) {
            accountOnboardingView
                .interactiveDismissDisabled(true)
        }
        .alert(AppLocalization.text("empty_bag_confirmation_title", fallback: "Empty bag?"), isPresented: $isConfirmingEmptyBag) {
            Button(AppLocalization.text("cancel", fallback: "Cancel"), role: .cancel) {
                pendingCartRemovalID = nil
            }

            Button(AppLocalization.text("remove", fallback: "Remove"), role: .destructive) {
                if let pendingCartRemovalID {
                    removeFromCart(id: pendingCartRemovalID)
                }
                pendingCartRemovalID = nil
            }
        } message: {
            Text(AppLocalization.text("empty_bag_confirmation_message", fallback: "Remove the last item from your bag?"))
        }
        .confirmationDialog("Replace current bag?", isPresented: $isConfirmingCartReplacement, titleVisibility: .visible) {
            Button("Replace bag and continue", role: .destructive) {
                let action = pendingCartReplacementAction
                pendingCartReplacementAction = nil
                clearBagForNewFlow()
                action?()
            }
            Button("Keep current bag", role: .cancel) {
                pendingCartReplacementAction = nil
            }
        } message: {
            Text("These items can’t be checked out together. Replace the \(cartCount) item\(cartCount == 1 ? "" : "s") in your bag to start \(pendingCartReplacementFlowName)?")
        }
#if canImport(PassKit)
        .sheet(item: $loyaltyWalletPass, onDismiss: {
            Task {
                await refreshWalletPassPresence()
            }
        }) { item in
            WalletPassView(pass: item.pass)
        }
#endif
    }

    var operationalBlockerView: some View {
        let release = remoteAppSettings?.release
        let title = requiresAppUpdate
            ? (isArabicInterface ? "يرجى تحديث التطبيق" : "Update required")
            : (isArabicInterface ? release?.titleAR : release?.titleEN)
        let message = requiresAppUpdate
            ? (isArabicInterface ? release?.updateMessageAR : release?.updateMessageEN)
            : (isArabicInterface ? release?.messageAR : release?.messageEN)

        return ZStack {
            pageBackgroundColor.ignoresSafeArea()
            VStack(spacing: 18) {
                Image(systemName: requiresAppUpdate ? "arrow.down.app.fill" : "cup.and.saucer.fill")
                    .font(.system(size: 46, weight: .semibold))
                    .foregroundColor(TallaTheme.Colors.ink)
                Text(title ?? "Talla")
                    .font(displayFont(size: 32))
                    .foregroundColor(primaryTextColor)
                    .multilineTextAlignment(.center)
                Text(message ?? "Please try again shortly.")
                    .font(bodyFont(size: 15))
                    .foregroundColor(secondaryTextColor)
                    .multilineTextAlignment(.center)
                if requiresAppUpdate,
                   let urlString = release?.appStoreURL,
                   let url = URL(string: urlString),
                   !urlString.isEmpty {
                    Button(isArabicInterface ? "التحديث من App Store" : "Update on the App Store") {
                        openURL(url)
                    }
                    .buttonStyle(.tallaPrimary)
                    .tint(TallaTheme.Colors.ink)
                }
            }
            .padding(28)
        }
    }

    func resetPaymentFlowAfterCheckoutDismiss() {
        if let eazyShopifyBrowserKind {
            self.eazyShopifyBrowserKind = nil
            paymentFlow.transition(to: .processing)
            presentPostPayment()
            Task {
                await waitForEazyShopifyProgress(openHostedCheckout: eazyShopifyBrowserKind == .shopifyEazy)
            }
            return
        }
        if paymentFlow.selectedMethod == .clickToPay,
           !postPaymentOrderID.isEmpty,
           paymentFlow.state == .awaitingCustomer {
            paymentFlow.transition(to: .processing)
            presentPostPayment()
            Task {
                await waitForClickToPayProgress()
            }
            return
        }
        if paymentFlow.state == .awaitingCustomer {
            paymentFlow.reset()
        }
    }

    @MainActor
    func waitForEazyShopifyProgress(openHostedCheckout: Bool) async {
        for attempt in 0 ..< 20 {
            let completed = await refreshActiveEazyShopifyPayment(openHostedCheckout: openHostedCheckout)
            if completed || checkoutSession != nil { return }
            if attempt < 19 {
                try? await Task.sleep(for: .seconds(1.5))
            }
        }
        paymentFlow.transition(to: .processing)
        showToast(message: AppLocalization.text("payment_verifying", fallback: "Payment is still being verified. You can safely return later."))
    }

    @MainActor
    @discardableResult
    func refreshActiveEazyShopifyPayment(openHostedCheckout: Bool) async -> Bool {
        let paymentID = activeEazyShopifyPaymentID.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !paymentID.isEmpty else { return true }
        do {
            let status = try await AccountService.fetchEazyShopifyPaymentStatus(tallaPaymentID: paymentID)
            if status.paid || status.status == "PAID" {
                activeEazyShopifyPaymentID = ""
                cartItems.removeAll()
                requestedSubscriptionPlanType = ""
                appliedVoucher = nil
                voucherCodeInput = ""
                voucherError = nil
                paymentFlow.transition(to: .succeeded)
                await loadOrderHistory()
                if postPaymentOrderID.isEmpty,
                   let shopifyOrderName = status.shopifyOrderName,
                   !shopifyOrderName.isEmpty {
                    postPaymentOrderID = shopifyOrderName
                }
                presentPostPayment()
                return true
            }
            if ["FAILED", "CANCELLED"].contains(status.status) {
                paymentFlow.transition(to: status.status == "CANCELLED" ? .cancelled : .failed, error: status.message)
                presentPostPayment()
                return true
            }
            if openHostedCheckout, let paymentURL = status.paymentUrl {
                paymentFlow.transition(to: .awaitingCustomer)
                eazyShopifyBrowserKind = .eazyHosted
                checkoutSession = CheckoutSession(url: paymentURL, kind: .eazyHosted)
                return true
            }
            paymentFlow.transition(to: .processing)
            return false
        } catch {
            checkoutError = customerFacingServiceMessage(
                for: error,
                fallback: AppLocalization.text("payment_verification_unavailable", fallback: "Payment verification is temporarily unavailable.")
            )
            return false
        }
    }

    func resetPaymentFlowAfterBenefitPayDismiss() {
        if paymentFlow.state == .awaitingCustomer {
            paymentFlow.cancel()
        }
    }

    func resetPaymentFlowAfterMastercardDismiss() {
        if paymentFlow.state == .succeeded {
            cartItems.removeAll()
            requestedSubscriptionPlanType = ""
            appliedVoucher = nil
            voucherCodeInput = ""
            voucherError = nil
            Task {
                await loadOrderHistory()
                if !loyaltyEmail.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    await loadLoyaltyAccount()
                }
            }
            presentPostPayment()
            return
        }
        paymentFlow.reset()
    }

    @ViewBuilder
    var appTabView: some View {
        // Keep the native tab bar (and its Liquid Glass treatment), but erase
        // each tab's large view type before passing it to SwiftUI. This avoids
        // the iOS 27.2 metadata recursion that occurred in the old monolithic
        // TabView builder.
        TabView(selection: $activeTab) {
            AnyView(tabScreen(tab: .home) { homeView })
                .tag(Tab.home)
                .accessibilityIdentifier("tab.home")
                .tabItem {
                    mainTabLabel(.home, key: "home")
                }

            AnyView(tabScreen(tab: .shop) { shopView })
                .tag(Tab.shop)
                .accessibilityIdentifier("tab.shop")
                .tabItem {
                    mainTabLabel(.shop, key: "shop")
                }

            AnyView(tabScreen(tab: .bakery) { bakeryView })
                .tag(Tab.bakery)
                .accessibilityIdentifier("tab.bakery")
                .tabItem {
                    Label { Text(verbatim: "CRMB") } icon: { Self.crmbTabIcon }
                }

            AnyView(tabScreen(tab: .brewing) { brewingView })
                .tag(Tab.brewing)
                .accessibilityIdentifier("tab.brew")
                .tabItem {
                    mainTabLabel(.brewing, key: "brew")
                }

            AnyView(tabScreen(tab: .account) { accountView })
                .tag(Tab.account)
                .accessibilityIdentifier("tab.account")
                .tabItem {
                    mainTabLabel(.account, key: "account")
                }
        }
        .toolbar(.automatic, for: .tabBar)
        .tallaAdaptiveTabBarBackground()
        .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: activeTab)
    }

    var selectedTabContent: AnyView {
        switch activeTab {
        case .home:
            return AnyView(tabScreen(tab: .home) { homeView }
                .accessibilityIdentifier("tab.home"))
        case .shop:
            return AnyView(tabScreen(tab: .shop) { shopView }
                .accessibilityIdentifier("tab.shop"))
        case .bakery:
            return AnyView(tabScreen(tab: .bakery) { bakeryView }
                .accessibilityIdentifier("tab.bakery"))
        case .brewing:
            return AnyView(tabScreen(tab: .brewing) { brewingView }
                .accessibilityIdentifier("tab.brew"))
        case .discover:
            return AnyView(tabScreen(tab: .discover) { discoverView }
                .accessibilityIdentifier("tab.discover"))
        case .account:
            return AnyView(tabScreen(tab: .account) { accountView }
                .accessibilityIdentifier("tab.account"))
        case .search:
            return AnyView(tabScreen(tab: .shop) { shopView }
                .accessibilityIdentifier("tab.shop"))
        }
    }

    func tabBarButton(_ tab: Tab, key: String) -> some View {
        let title = tab == .bakery ? "CRMB" : remoteTabLabel(key, fallback: AppLocalization.text(key, fallback: key.capitalized))
        return Button {
            activeTab = tab
        } label: {
            VStack(spacing: 3) {
                (tab == .bakery ? Self.crmbTabIcon : Image(systemName: tab.systemImage))
                    .font(.system(size: 17, weight: .semibold))
                Text(title)
                    .font(.caption2.weight(.semibold))
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .foregroundStyle(activeTab == tab ? TallaTheme.Colors.ink : secondaryTextColor)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("tab.button.\(key)")
        .accessibilityLabel(title)
    }

    @ViewBuilder
    var baseTabView: some View {
        if #available(iOS 18.0, *) {
            modernTabView
        } else {
            legacyTabView
        }
    }

    @available(iOS 18.0, *)
    var modernTabView: some View {
        TabView(selection: $activeTab) {
            SwiftUI.Tab(
                remoteTabLabel("home", fallback: AppLocalization.text("home", fallback: "Home")),
                systemImage: Tab.home.systemImage,
                value: Tab.home
            ) {
                tabScreen(tab: .home) {
                    homeView
                }
                .accessibilityIdentifier("tab.home")
            }
            SwiftUI.Tab(
                remoteTabLabel("shop", fallback: AppLocalization.text("shop", fallback: "Shop")),
                systemImage: Tab.shop.systemImage,
                value: Tab.shop
            ) {
                tabScreen(tab: .shop) {
                    shopView
                }
                .accessibilityIdentifier("tab.shop")
            }

            SwiftUI.Tab(
                value: Tab.bakery
            ) {
                tabScreen(tab: .bakery) {
                    bakeryView
                }
                .accessibilityIdentifier("tab.bakery")
            } label: {
                Label { Text(verbatim: "CRMB") } icon: { Self.crmbTabIcon }
            }

            SwiftUI.Tab(
                remoteTabLabel("brew", fallback: AppLocalization.text("brew", fallback: "Brew")),
                systemImage: Tab.brewing.systemImage,
                value: Tab.brewing
            ) {
                tabScreen(tab: .brewing) {
                    brewingView
                }
                .accessibilityIdentifier("tab.brewing")
            }

            SwiftUI.Tab(
                remoteTabLabel("account", fallback: AppLocalization.text("account", fallback: "Account")),
                systemImage: Tab.account.systemImage,
                value: Tab.account
            ) {
                tabScreen(tab: .account) {
                    accountView
                }
                .accessibilityIdentifier("tab.account")
            }
        }
        // Keep the tab bar under system control so iOS can minimize it while
        // the tab's scroll content moves, then restore it at the scroll edge.
        .toolbar(.automatic, for: .tabBar)
        .modifier(TallaTabBarMinimizeBehavior())
        .tallaAdaptiveTabBarBackground()
        .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: activeTab)
    }

    var legacyTabView: some View {
        TabView(selection: $activeTab) {
            tabScreen(tab: .home) { homeView }
                .tag(Tab.home)
                .accessibilityIdentifier("tab.home")
                .tabItem {
                    Label(remoteTabLabel("home", fallback: AppLocalization.text("home", fallback: "Home")), systemImage: Tab.home.systemImage)
                }

            tabScreen(tab: .shop) { shopView }
                .tag(Tab.shop)
                .accessibilityIdentifier("tab.shop")
                .tabItem {
                    Label(remoteTabLabel("shop", fallback: AppLocalization.text("shop", fallback: "Shop")), systemImage: Tab.shop.systemImage)
                }

            tabScreen(tab: .bakery) { bakeryView }
                .tag(Tab.bakery)
                .accessibilityIdentifier("tab.bakery")
                .tabItem {
                    mainTabLabel(.bakery, key: "bakery")
                }

            tabScreen(tab: .brewing) { brewingView }
                .tag(Tab.brewing)
                .accessibilityIdentifier("tab.brewing")
                .tabItem {
                    Label(remoteTabLabel("brew", fallback: AppLocalization.text("brew", fallback: "Brew")), systemImage: Tab.brewing.systemImage)
                }

            tabScreen(tab: .account) { accountView }
                .tag(Tab.account)
                .accessibilityIdentifier("tab.account")
                .tabItem {
                    Label(remoteTabLabel("account", fallback: AppLocalization.text("account", fallback: "Account")), systemImage: Tab.account.systemImage)
                }

        }
        // Keep the tab bar under system control so iOS can minimize it while
        // the tab's scroll content moves, then restore it at the scroll edge.
        .toolbar(.automatic, for: .tabBar)
        .modifier(TallaTabBarMinimizeBehavior())
        .tallaAdaptiveTabBarBackground()
        .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: activeTab)
    }

    func tabScreen<Content: View>(tab: Tab, @ViewBuilder content: @escaping () -> Content) -> some View {
        NavigationStack {
            tabScrollContent(tab: tab, content: content)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            openCoffeeConcierge()
                        } label: {
                            Image(systemName: "sparkles")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundColor(readableBrandGoldColor)
                                .frame(width: 32, height: 32)
                                .background(cardFillColor.opacity(0.58), in: Circle())
                                .overlay(Circle().stroke(TallaTheme.Colors.ink.opacity(0.10), lineWidth: 1))
                                .scaleEffect(isTallaAIButtonBreathing ? 1.045 : 0.985)
                                .rotationEffect(.degrees(isTallaAISparkling ? 9 : -9))
                                .shadow(color: readableBrandGoldColor.opacity(isTallaAISparkling ? 0.16 : 0.04), radius: 5)
                        }
                        .buttonStyle(.plain)
                        .onAppear {
                            guard !reduceMotion else { return }
                            withAnimation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true)) {
                                isTallaAIButtonBreathing = true
                            }
                            withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) {
                                isTallaAISparkling = true
                            }
                        }
                        .accessibilityLabel(AppLocalization.text("coffee_ai_home_title", fallback: "Ask Talla AI"))
                        .accessibilityIdentifier("navigation.tallaAI")
                    }
                    if #available(iOS 27.0, *) {
                        if tab == .home || tab == .shop || tab == .bakery {
                            ToolbarItem(placement: .primaryAction) {
                                Button {
                                    withAnimation(.easeInOut(duration: 0.18)) { cartOpen = true }
                                } label: {
                                    Label(AppLocalization.text("bag", fallback: "Bag"), systemImage: "bag")
                                }
                                .badge(cartCount)
                                .accessibilityIdentifier("navigation.bag")
                                .accessibilityValue(String(cartCount))
                            }
                        }
                        ToolbarItem(placement: .secondaryAction) {
                            makeAppearanceMenu(showTitle: true)
                        }
                    }
                }
                .toolbar(.visible, for: .navigationBar)
                .navigationTitle("")
                .navigationBarTitleDisplayMode(.inline)
                .modifier(DuoToolbarBehavior())
                .tallaAdaptiveNavigationBarBackground(systemChrome: usesSystemNavigationActions)
        }
    }

    func tabScrollContent<Content: View>(tab: Tab, @ViewBuilder content: @escaping () -> Content) -> some View {
        DuoSafePane {
            VStack(spacing: 0) {
                ScrollViewReader { proxy in
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 0) {
                            Color.clear
                                .frame(height: 0)
                                .id("tab-top")
                            if tab == .home {
                                header
                            } else {
                                Text(tab.title)
                                    .font(TallaTheme.Page.heading)
                                    .foregroundColor(primaryTextColor)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.horizontal, TallaTheme.Page.inset)
                                    .padding(.top, 16)
                                    .padding(.bottom, 0)
                                    .accessibilityAddTraits(.isHeader)
                            }
                            // Keep each tab's view identity and local state while resizing.
                            content()
                            Color.clear
                                .frame(height: bottomScrollPadding(for: tab))
                        }
                        .padding(.top, topScrollPadding(for: tab))
                    }
                    .safeAreaPadding(.top, tab == .home ? 1 : 0)
                    .scrollBounceBehavior(.basedOnSize)
                    .scrollDismissesKeyboard(.interactively)
                    .onChange(of: accountScrollTarget) { _, target in
                        guard activeTab == .account, let target else { return }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                            withAnimation(.easeInOut(duration: 0.3)) {
                                proxy.scrollTo(target, anchor: .top)
                            }
                            accountScrollTarget = nil
                        }
                    }
                    .onChange(of: tabScrollTarget) { _, target in
                        guard activeTab == tab, target == tab else { return }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
                            withAnimation(.easeInOut(duration: 0.28)) {
                                proxy.scrollTo("tab-top", anchor: .top)
                            }
                            tabScrollTarget = nil
                        }
                    }
                    .onChange(of: discoverScrollTarget) { _, target in
                        guard let target,
                              (activeTab == .discover && tab == .discover)
                                  || (activeTab == .account && accountShowsDiscover && tab == .account) else { return }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
                            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.28)) {
                                proxy.scrollTo(target, anchor: .top)
                            }
                            discoverScrollTarget = nil
                        }
                    }
                    .onChange(of: shopCatalogueScrollRequest) { _, _ in
                        guard activeTab == .shop, tab == .shop else { return }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
                            withAnimation(.easeInOut(duration: 0.28)) {
                                proxy.scrollTo("shop-catalogue", anchor: .top)
                            }
                        }
                    }
                }
                .frame(maxHeight: .infinity)
            }
        }
        .frame(maxWidth: contentMaxWidth)
        .frame(maxWidth: .infinity)
        .background(pageBackgroundColor)
    }

    var tabBarBackgroundColor: Color {
        if isLightAppearance {
            return TallaTheme.Colors.lightElevatedSurface.opacity(0.98)
        }
        return isOLEDAppearance ? .black : TallaTheme.Colors.darkSurface.opacity(0.98)
    }

    var discoverView: some View {
        VStack(alignment: .leading, spacing: 22) {
            NavigationLink {
                ScrollView {
                    clubView.padding(18)
                }
                    .background(pageBackgroundColor)
                    .navigationTitle(isArabicInterface ? "المكافآت والنادي" : "Rewards & Club")
                    .navigationBarTitleDisplayMode(.inline)
            } label: {
                discoverNavigationRow(
                    title: isArabicInterface ? "المكافآت والنادي" : "Rewards & Club",
                    detail: isArabicInterface ? "رصيدك ومكافآتك وخطط القهوة" : "Your Beans, rewards, and coffee plans.",
                    systemImage: "gift.fill"
                )
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 18)

            tallaPassportSection

            VStack(spacing: 12) {
                if remoteAppSettings?.appFeatures?.showGulfCoffeeMap != false {
                    NavigationLink {
                        gulfCoffeeMapView
                    } label: {
                        discoverNavigationRow(
                            title: "Gulf Coffee Map",
                            detail: "Cafés, roasters, and Talla beans.",
                            systemImage: "map.fill"
                        )
                    }
                    .buttonStyle(.plain)
                }

                NavigationLink {
                    SocialCoffeeView(
                        accent: TallaTheme.Colors.accent,
                        background: pageBackgroundColor,
                        surface: cardFillColor,
                        primary: primaryTextColor,
                        secondary: secondaryTextColor,
                        products: products,
                        isSignedIn: customerProfile != nil,
                        cartCount: cartCount,
                        hasItemsInBag: { !cartItems.isEmpty },
                        canContinueGiftShopping: {
                            isGiftOrder && !isCoffeeClubPrepaid && !isCafePassPrepaid
                                && !cartItems.contains(where: { $0.product.isGiftCardProduct })
                        },
                        clearBagAction: clearBagForNewFlow,
                        openCartAction: { cartOpen = true },
                        accountAction: {
                            accountScrollTarget = nil
                            openTab(.account)
                        },
                        addGiftCardAction: { product, variantID, recipientName, recipientEmail, recipientMessage in
                            guard cartItems.isEmpty else {
                                showToast(message: "Finish your current bag before starting a gift-card checkout.")
                                cartOpen = true
                                return
                            }
                            requestedSubscriptionPlanType = ""
                            selectedVariantIDs[product.id] = variantID
                            giftRecipientName = recipientName.trimmingCharacters(in: .whitespacesAndNewlines)
                            giftRecipientEmail = recipientEmail.trimmingCharacters(in: .whitespacesAndNewlines)
                            giftMessage = recipientMessage
                            isGiftOrder = true
                            addToCart(product: product)
                            cartOpen = true
                        },
                        addCoffeeGiftAction: { product, variantID, recipientName, recipientMessage in
                            guard cartItems.isEmpty else {
                                showToast(message: "Finish your current bag before sending a coffee gift.")
                                cartOpen = true
                                return
                            }
                            requestedSubscriptionPlanType = ""
                            selectedVariantIDs[product.id] = variantID
                            addToCart(product: product)
                            isCafePassPrepaid = true
                            cafePassCreditCount = 1
                            suspendedCoffeePass = true
                            isGiftOrder = true
                            giftRecipientName = recipientName
                            giftRecipientPhone = ""
                            giftMessage = recipientMessage
                            fulfillmentMethod = .pickup
                            cartOpen = true
                        },
                        addSuspendedCoffeeAction: { product, variantID, count in
                            guard cartItems.isEmpty else {
                                showToast(message: "Finish your current bag before sponsoring counter coffees.")
                                cartOpen = true
                                return
                            }
                            requestedSubscriptionPlanType = ""
                            selectedVariantIDs[product.id] = variantID
                            addToCart(product: product)
                            isCafePassPrepaid = true
                            cafePassCreditCount = count
                            suspendedCoffeePass = true
                            isGiftOrder = false
                            fulfillmentMethod = .pickup
                            cartOpen = true
                        },
                        shopAction: { category in
                            let canAddToCurrentGift = ["coffee-beans", "coffee-equipment"].contains(category)
                                && isGiftOrder && !isCoffeeClubPrepaid && !isCafePassPrepaid
                                && !cartItems.contains(where: { $0.product.isGiftCardProduct })
                            guard cartItems.isEmpty || canAddToCurrentGift else {
                                showToast(message: "Finish or clear your current bag before starting a Social Coffee gift.")
                                cartOpen = true
                                return
                            }
                            requestedSubscriptionPlanType = ""
                            isGiftOrder = true
                            openShop(category: category)
                        },
                        openGroupAction: { id in
                            socialCoffeeInvite = SocialCoffeeInvite(id: id, inviteCode: "")
                        }
                    )
                } label: {
                    discoverNavigationRow(
                        title: "Social Coffee",
                        detail: "Share coffee through gifts and groups.",
                        systemImage: "person.2.wave.2.fill"
                    )
                }
                .buttonStyle(.plain)

            }
            .padding(.horizontal, 18)
            homeRecentlyViewedShelf
        }
        .padding(.top, 0)
        .padding(.bottom, 40)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(pageBackgroundColor)
    }

    func discoverNavigationRow(title: String, detail: String, systemImage: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: systemImage)
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(readableBrandGoldColor)
                .frame(width: 48, height: 48)
                .background(TallaTheme.Colors.accent.opacity(isLightAppearance ? 0.14 : 0.16), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 17, weight: .semibold, design: .rounded))
                    .foregroundStyle(primaryTextColor)
                Text(detail)
                    .font(.system(size: 13, design: .rounded))
                    .foregroundStyle(secondaryTextColor)
                    .lineLimit(2)
            }
            Spacer(minLength: 8)
            Image(systemName: "chevron.right")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(tertiaryTextColor)
        }
        .padding(16)
        .tallaCard(.standard, cornerRadius: TallaTheme.CornerRadius.card)
    }

    func topScrollPadding(for tab: Tab) -> CGFloat {
        0
    }

    func bottomScrollPadding(for tab: Tab) -> CGFloat {
        switch tab {
        case .home: 36
        case .account: 56
        default: 28
        }
    }
}

private struct TallaTabBarMinimizeBehavior: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content.tabBarMinimizeBehavior(.onScrollDown)
        } else {
            content
        }
    }
}

/// The parts of a window that iPhone Duo reserves for a display division.
/// These are intentionally exposed as an environment value so feature views
/// can keep important content on one side of the fold without rebuilding the
/// navigation hierarchy or changing the window's proposed size.
struct DuoLayoutContext: Equatable {
    var divisionFrames: [CGRect] = []
    var hingeAngle: CGFloat?
    var hingeStatus: HingeStatus = .unknown

    enum HingeStatus: String, Equatable {
        case unknown
        case closed
        case partiallyOpen
        case fullyOpen
    }

    var hasVerticalDivision: Bool {
        divisionFrames.contains { $0.height > $0.width }
    }
}

private struct DuoLayoutContextKey: EnvironmentKey {
    static let defaultValue = DuoLayoutContext()
}

extension EnvironmentValues {
    var duoLayoutContext: DuoLayoutContext {
        get { self[DuoLayoutContextKey.self] }
        set { self[DuoLayoutContextKey.self] = newValue }
    }
}

#if canImport(UIKit) && os(iOS)
@available(iOS 27.1, *)
private final class DuoReservedRegionProbeView: UIView {
    var onUpdate: ((DuoLayoutContext) -> Void)?
    private var lastContext = DuoLayoutContext()
    private var hingeInteraction: UIHingeInteraction?

    override func didMoveToWindow() {
        super.didMoveToWindow()
        guard hingeInteraction == nil else { return }

        let interaction = UIHingeInteraction { [weak self] _, update in
            guard let self else { return }
            let status: DuoLayoutContext.HingeStatus
            switch update.hinge?.status {
            case .closed: status = .closed
            case .partiallyOpen: status = .partiallyOpen
            case .fullyOpen: status = .fullyOpen
            default: status = .unknown
            }
            self.publish(hingeAngle: update.hinge?.angle, hingeStatus: status)
        }
        addInteraction(interaction)
        hingeInteraction = interaction
        publish()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        publish()
    }

    private func publish(hingeAngle: CGFloat? = nil, hingeStatus: DuoLayoutContext.HingeStatus? = nil) {
        let divisions = reservedRegions(kind: .division)
            .filter(\.isActive)
            .map(\.frame)
        var context = lastContext
        context.divisionFrames = divisions
        if let hingeAngle { context.hingeAngle = hingeAngle }
        if let hingeStatus { context.hingeStatus = hingeStatus }
        guard context != lastContext else { return }
        lastContext = context
        onUpdate?(context)
    }
}

@available(iOS 27.1, *)
private struct DuoReservedRegionProbe: UIViewRepresentable {
    let onUpdate: (DuoLayoutContext) -> Void

    func makeUIView(context: Context) -> DuoReservedRegionProbeView {
        let view = DuoReservedRegionProbeView()
        view.backgroundColor = .clear
        view.isUserInteractionEnabled = false
        view.onUpdate = onUpdate
        return view
    }

    func updateUIView(_ uiView: DuoReservedRegionProbeView, context: Context) {
        uiView.onUpdate = onUpdate
    }
}
#endif

/// Preserves the window's proposed size across Duo fold transitions while
/// forwarding the active division and hinge state to descendants. A division
/// marks the fold; it does not make either display half unavailable. Native
/// safe areas and toolbars continue to handle display-edge occlusions.
struct DuoSafePane<Content: View>: View {
    @ViewBuilder let content: () -> Content
    @State private var layoutContext = DuoLayoutContext()

    var body: some View {
        content()
            .environment(\.duoLayoutContext, layoutContext)
#if canImport(UIKit) && os(iOS)
            .background {
                if #available(iOS 27.1, *) {
                    DuoReservedRegionProbe { context in
                        guard context != layoutContext else { return }
                        layoutContext = context
                    }
                    .accessibilityHidden(true)
                }
            }
#endif
    }
}
