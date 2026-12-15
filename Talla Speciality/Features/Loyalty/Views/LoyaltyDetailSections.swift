import SwiftUI
#if canImport(PassKit)
import PassKit
#endif

struct LoyaltyRewardsActionsView: View {
    let account: ContentView.LoyaltyAccount
    let configuration: ContentView.AppSettings.Loyalty?
    let primaryTextColor: Color
    let secondaryTextColor: Color
    let tertiaryTextColor: Color
    let cardFillColor: Color
    let accentColor: Color
    let isLightAppearance: Bool
    let isRedeemingReward: Bool
    let celebrationTrigger: Int
    @State private var showsCelebration = false
    let redeemAction: (Int, String, String) -> Void

    private struct RewardOption: Identifiable {
        let id: String
        let title: String
        let detail: String
        let points: Int
        let reward: String
        let minimumTier: String
    }

    private var rewardOptions: [RewardOption] {
        if let configuration {
            return configuration.rewards.filter { reward in
                reward.enabled && ["free drink", "pastry pairing", "crmb pairing", "coffee bag credit"].contains(reward.reward.trimmingCharacters(in: .whitespacesAndNewlines).lowercased())
            }.map { reward in
                RewardOption(
                    id: reward.id,
                    title: AppLocalization.currentLanguage.effectiveLanguageCode == "ar" ? reward.titleAR : reward.titleEN,
                    detail: AppLocalization.currentLanguage.effectiveLanguageCode == "ar" ? reward.detailAR : reward.detailEN,
                    points: reward.points,
                    reward: reward.reward,
                    minimumTier: reward.minimumTier ?? "Bronze"
                )
            }
        }
        return [
            RewardOption(
                id: "espresso-pour",
                title: AppLocalization.text("reward_espresso_pour", fallback: "Drink of Your Choice"),
                detail: AppLocalization.text("reward_espresso_pour_detail", fallback: "Choose any eligible drink"),
                points: 50,
                reward: "Free Drink",
                minimumTier: "Bronze"
            )
        ]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(AppLocalization.text("earn_beans", fallback: "Earn Beans"))
                .font(Font.custom("AvenirNext-Bold", size: 11))
                .tracking(AppLocalization.letterSpacing(2))
                .textCase(.uppercase)
                .foregroundColor(TallaTheme.Colors.ink)

            VStack(alignment: .leading, spacing: 8) {
                Text(configuration.map {
                    String(format: AppLocalization.text("earn_beans_rate_dynamic", fallback: "Completed orders earn %.1f Beans for every 1 BHD spent."), $0.pointsPerBHD)
                } ?? AppLocalization.text("earn_beans_rate", fallback: "Completed orders earn 5 Beans for every 1 BHD spent."))
                    .font(Font.custom("AvenirNext-Bold", size: 11))
                    .tracking(AppLocalization.letterSpacing(1.3))
                    .foregroundColor(primaryTextColor)

                Text(AppLocalization.text("earn_beans_detail", fallback: "Completed purchases update your rewards balance automatically once they are recorded."))
                    .font(Font.custom("AvenirNext-Regular", size: 13))
                    .foregroundColor(secondaryTextColor)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background(cardFillColor)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

            Text(AppLocalization.text("redeem_rewards", fallback: "Redeem Rewards"))
                .font(Font.custom("AvenirNext-Bold", size: 11))
                .tracking(AppLocalization.letterSpacing(2))
                .textCase(.uppercase)
                .foregroundColor(TallaTheme.Colors.ink)

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(rewardOptions) { reward in
                    redeemButton(reward)
                }
            }

            VStack(alignment: .leading, spacing: 10) {
                Text("Membership tiers")
                    .font(Font.custom("AvenirNext-Bold", size: 11))
                    .tracking(AppLocalization.letterSpacing(2))
                    .foregroundColor(TallaTheme.Colors.ink)
                ForEach(tierRows, id: \.name) { tier in
                    tierCard(tier)
                }
            }

            let firstRewardPoints = rewardOptions.map(\.points).min() ?? 50
            Text(account.pointsBalance >= firstRewardPoints
                ? AppLocalization.text("choose_reward_redeem", fallback: "Choose a reward to redeem with your available Beans.")
                : String(format: AppLocalization.text("reach_first_reward_dynamic", fallback: "Reach %d Beans to unlock your first reward."), firstRewardPoints))
                .font(Font.custom("AvenirNext-Regular", size: 12))
                .foregroundColor(tertiaryTextColor)
                .fixedSize(horizontal: false, vertical: true)
        }
        .overlay(alignment: .top) {
            if showsCelebration {
                CoffeeBeansBurstView(accentColor: TallaTheme.Colors.brandSoft, id: celebrationTrigger)
                    .allowsHitTesting(false)
            }
        }
        .task(id: celebrationTrigger) {
            guard celebrationTrigger > 0 else { return }
            showsCelebration = true
            do { try await Task.sleep(for: .seconds(1.15)) } catch { return }
            showsCelebration = false
        }
    }

    private var tierRows: [(name: String, threshold: String, benefits: [String])] {
        let benefits = configuration?.tierBenefits ?? [
            "Bronze": ["Earn Beans on every purchase", "Redeem Beans for drinks and other rewards", "Birthday reward during your birthday month"],
            "Silver": ["Everything in Bronze", "Silver status • Early access to seasonal offers and member-only extras", "Member-only extras throughout the year"],
            "Gold": ["Everything in Silver", "Gold-only rewards • Priority access to limited roast drops", "Priority access to seasonal coffee releases"],
            "Reserve": ["Everything in Gold", "First access to limited lots and Reserve tastings", "Free delivery on every order"]
        ]
        let rows = [
            ("Bronze", "0 Beans"),
            ("Silver", "\(configuration?.silverThreshold ?? 150) Beans"),
            ("Gold", "\(configuration?.goldThreshold ?? 300) Beans"),
            ("Reserve", "\(configuration?.reserveThreshold ?? 600) Beans")
        ]
        return rows.map { (name: $0.0, threshold: $0.1, benefits: benefits[$0.0] ?? []) }
    }

    private func tierCard(_ tier: (name: String, threshold: String, benefits: [String])) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(tier.name)
                    .font(Font.custom("AvenirNext-DemiBold", size: 13))
                    .foregroundColor(primaryTextColor)
                Spacer()
                Text(tier.threshold)
                    .font(Font.custom("AvenirNext-Bold", size: 11))
                    .foregroundColor(secondaryTextColor)
            }
            ForEach(tier.benefits, id: \.self) { benefit in
                Label(benefit, systemImage: "checkmark.circle.fill")
                    .font(Font.custom("AvenirNext-Regular", size: 11))
                    .foregroundColor(secondaryTextColor)
            }
        }
        .padding(12)
        .background(cardFillColor)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func redeemButton(_ reward: RewardOption) -> some View {
        let tierRank = ["Bronze": 0, "Silver": 1, "Gold": 2, "Reserve": 3]
        let tierEligible = (tierRank[account.tier] ?? 0) >= (tierRank[reward.minimumTier] ?? 0)
        let isUnlocked = tierEligible && account.pointsBalance >= reward.points
        let remaining = max(reward.points - account.pointsBalance, 0)

        return Button {
            redeemAction(reward.points, reward.id, reward.title)
        } label: {
            VStack(alignment: .leading, spacing: 7) {
                HStack(alignment: .top, spacing: 6) {
                    if !isUnlocked {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 10, weight: .bold))
                    }

                    Text(reward.title)
                        .font(Font.custom("AvenirNext-Bold", size: 11))
                        .tracking(AppLocalization.letterSpacing(1.6))
                        .textCase(.uppercase)
                        .lineLimit(2)
                        .minimumScaleFactor(0.78)
                }

                Text(reward.detail)
                    .font(Font.custom("AvenirNext-Regular", size: 12))
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)

                Spacer(minLength: 2)

                Text(!tierEligible
                    ? "Requires \(reward.minimumTier)"
                    : isUnlocked
                    ? String(format: AppLocalization.text("beans_count", fallback: "%d Beans"), reward.points)
                    : String(format: AppLocalization.text("beans_remaining_format", fallback: "%d Beans remaining"), remaining))
                    .font(Font.custom("AvenirNext-Bold", size: 11))
                    .foregroundColor(isUnlocked ? .white : TallaTheme.Colors.ink)
            }
            .foregroundColor(isUnlocked ? .white : primaryTextColor)
            .frame(maxWidth: .infinity, minHeight: 118, alignment: .leading)
            .padding(.horizontal, 14)
            .padding(.vertical, 14)
            .background(isUnlocked ? accentColor : cardFillColor)
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(TallaTheme.Colors.ink.opacity(isUnlocked ? 0 : 0.24), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(isRedeemingReward || !isUnlocked)
    }

    private func clubOfferCard(title: String, detail: String, icon: String) -> some View {
        HStack(spacing: 11) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(TallaTheme.Colors.ink)
                .frame(width: 34, height: 34)
                .background(accentColor.opacity(0.12), in: Circle())
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(Font.custom("AvenirNext-DemiBold", size: 13))
                    .foregroundColor(primaryTextColor)
                Text(detail)
                    .font(Font.custom("AvenirNext-Regular", size: 12))
                    .foregroundColor(secondaryTextColor)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(cardFillColor)
        .overlay(RoundedRectangle(cornerRadius: 15, style: .continuous).stroke(TallaTheme.Colors.ink.opacity(isLightAppearance ? 0.14 : 0.08), lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
    }
}

struct ExpiringRewardsSectionView: View {
    @State private var isExpanded = false

    let vouchers: [ContentView.VoucherRecord]
    let primaryTextColor: Color
    let secondaryTextColor: Color
    let accentColor: Color
    let cardFillColor: Color
    let isLightAppearance: Bool
    let expiryLabel: (ContentView.VoucherRecord) -> String
    let expiresSoon: (ContentView.VoucherRecord) -> Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    isExpanded.toggle()
                }
            } label: {
                HStack(spacing: 10) {
                    Text(AppLocalization.text("expiring_rewards", fallback: "Expiring Rewards"))
                        .font(Font.custom("AvenirNext-Bold", size: 11))
                        .tracking(AppLocalization.letterSpacing(2))
                        .textCase(.uppercase)
                        .foregroundColor(TallaTheme.Colors.ink)

                    if !vouchers.isEmpty {
                        Text("\(vouchers.count)")
                            .font(Font.custom("AvenirNext-Bold", size: 10))
                            .foregroundColor(secondaryTextColor)
                    }

                    Spacer()

                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(secondaryTextColor)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityValue(isExpanded ? "Expanded" : "Collapsed")

            if isExpanded {
                if vouchers.isEmpty {
                    Text(AppLocalization.text("expiring_rewards_empty", fallback: "Redeemed rewards will appear here with their expiry window."))
                        .font(Font.custom("AvenirNext-Regular", size: 13))
                        .foregroundColor(secondaryTextColor)
                } else {
                    ForEach(vouchers.prefix(3)) { voucher in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(voucher.reward)
                                    .font(Font.custom("AvenirNext-Bold", size: 11))
                                    .tracking(AppLocalization.letterSpacing(1.5))
                                    .textCase(.uppercase)
                                    .foregroundColor(primaryTextColor)

                                Spacer()

                                Text(expiryLabel(voucher))
                                    .font(Font.custom("AvenirNext-Bold", size: 10))
                                    .tracking(AppLocalization.letterSpacing(1.2))
                                    .textCase(.uppercase)
                                    .foregroundColor(expiresSoon(voucher) ? TallaTheme.Colors.destructive.opacity(0.85) : TallaTheme.Colors.ink)
                            }

                            Text(voucher.code)
                                .font(Font.custom("AvenirNext-Regular", size: 12))
                                .foregroundColor(TallaTheme.Colors.ink)

                            Text(voucher.detail)
                                .font(Font.custom("AvenirNext-Regular", size: 12))
                                .foregroundColor(secondaryTextColor)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(14)
                        .background(cardFillColor)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                }
            }
        }
    }
}

struct LoyaltyTransactionsSectionView: View {
    @State private var isExpanded = false

    let account: ContentView.LoyaltyAccount
    let primaryTextColor: Color
    let secondaryTextColor: Color
    let tertiaryTextColor: Color
    let accentColor: Color
    let cardFillColor: Color
    let isLightAppearance: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    isExpanded.toggle()
                }
            } label: {
                HStack(spacing: 10) {
                    Text(AppLocalization.text("recent_activity", fallback: "Recent Activity"))
                        .font(Font.custom("AvenirNext-Bold", size: 11))
                        .tracking(AppLocalization.letterSpacing(2))
                        .textCase(.uppercase)
                        .foregroundColor(TallaTheme.Colors.ink)

                    if !account.transactions.isEmpty {
                        Text("\(account.transactions.count)")
                            .font(Font.custom("AvenirNext-Bold", size: 10))
                            .foregroundColor(secondaryTextColor)
                    }

                    Spacer()

                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(secondaryTextColor)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityValue(isExpanded ? "Expanded" : "Collapsed")

            if isExpanded {
                if account.transactions.isEmpty {
                    Text(AppLocalization.text("no_loyalty_activity", fallback: "No loyalty activity yet."))
                        .font(Font.custom("AvenirNext-Regular", size: 13))
                        .foregroundColor(secondaryTextColor)
                } else {
                    ForEach(account.transactions.prefix(4)) { transaction in
                        HStack(alignment: .top, spacing: 12) {
                            Circle()
                                .fill(Color(hex: ["redeem", "reversal"].contains(transaction.type) ? 0x8A5E30 : 0x151515))
                                .frame(width: 8, height: 8)
                                .padding(.top, 6)

                            VStack(alignment: .leading, spacing: 4) {
                                Text(transaction.note)
                                    .font(Font.custom("AvenirNext-Bold", size: 11))
                                    .tracking(AppLocalization.letterSpacing(1.5))
                                    .foregroundColor(primaryTextColor)

                                if let voucherCode = transaction.voucherCode, !voucherCode.isEmpty {
                                    Text("\(AppLocalization.text("voucher", fallback: "Voucher")): \(voucherCode)")
                                        .font(Font.custom("AvenirNext-Bold", size: 10))
                                        .tracking(AppLocalization.letterSpacing(1.2))
                                        .foregroundColor(TallaTheme.Colors.ink)
                                }

                                if let voucherDetail = transaction.voucherDetail, !voucherDetail.isEmpty {
                                    Text(voucherDetail)
                                        .font(Font.custom("AvenirNext-Regular", size: 12))
                                        .foregroundColor(secondaryTextColor)
                                        .fixedSize(horizontal: false, vertical: true)
                                }

                                if transaction.voucherCode != nil {
                                    let expiryText = transaction.voucherExpiresAt?.replacingOccurrences(of: "T", with: " ").replacingOccurrences(of: "Z", with: "") ?? "N/A"
                                    let usageText = transaction.voucherSingleUse == false
                                        ? AppLocalization.text("multi_use", fallback: "Multi-use")
                                        : AppLocalization.text("single_use", fallback: "Single use")
                                    let statusText = transaction.voucherStatus?.capitalized ?? AppLocalization.text("active", fallback: "Active")

                                    Text("\(usageText) • \(AppLocalization.text("expires", fallback: "Expires")) \(expiryText) • \(statusText)")
                                        .font(Font.custom("AvenirNext-Regular", size: 11))
                                        .foregroundColor(tertiaryTextColor)
                                        .fixedSize(horizontal: false, vertical: true)
                                }

                                Text(formattedTransactionDate(transaction.createdAt))
                                    .font(Font.custom("AvenirNext-Regular", size: 12))
                                    .foregroundColor(tertiaryTextColor)
                            }

                            Spacer()

                            Text(transaction.points >= 0 ? "+\(transaction.points)" : "\(transaction.points)")
                                .font(Font.custom("AvenirNext-Bold", size: 12))
                                .foregroundColor(["redeem", "reversal"].contains(transaction.type) ? primaryTextColor : TallaTheme.Colors.ink)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                        .background(cardFillColor)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                }
            }
        }
    }

    private func formattedTransactionDate(_ value: String) -> String {
        if let date = ISO8601DateFormatter().date(from: value) {
            return displayTransactionDate(date)
        }

        let normalized = value
            .replacingOccurrences(of: "T", with: " ")
            .replacingOccurrences(of: "Z", with: "")

        let parser = DateFormatter()
        parser.locale = Locale(identifier: "en_US_POSIX")
        parser.timeZone = .current

        for format in ["yyyy-MM-dd HH:mm:ss.SSS", "yyyy-MM-dd HH:mm:ss", "yyyy-MM-dd"] {
            parser.dateFormat = format
            if let date = parser.date(from: normalized) {
                return displayTransactionDate(date)
            }
        }

        return normalized
    }

    private func displayTransactionDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "d MMMM yyyy · h:mm a"
        return formatter.string(from: date)
    }
}

struct LoyaltyWalletCallToActionView: View {
    let isLoadingWalletPass: Bool
    let isWalletPassAdded: Bool
    let tertiaryTextColor: Color
    let action: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if isWalletPassAdded {
                EmptyView()
            } else {
#if canImport(PassKit)
                AddPassToWalletButton(action: action)
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .addPassToWalletButtonStyle(.black)
#else
                Button(action: action) {
                    Text(isLoadingWalletPass
                        ? AppLocalization.text("loading_wallet_pass", fallback: "LOADING WALLET PASS...")
                        : AppLocalization.text("add_to_apple_wallet", fallback: "ADD TO APPLE WALLET"))
                        .font(Font.custom("AvenirNext-Bold", size: 12))
                        .tracking(AppLocalization.letterSpacing(2.5))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.black)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
#endif
            }

        }
    }
}

struct ClubSectionView: View {
    private enum ClubArea: String, CaseIterable, Identifiable {
        case overview, coffeeClub, rewards, coffeeSchool, community
        var id: String { rawValue }

        var title: String {
            switch self {
            case .overview: return "Overview"
            case .coffeeClub: return "Talla Club"
            case .rewards: return "Rewards"
            case .coffeeSchool: return "Coffee School"
            case .community: return "Community"
            }
        }
    }

    let rewardsContent: AnyView
    let coffeeSchoolContent: AnyView
    @Binding var discoverScrollTarget: String?
    let beansBalance: Int
    let rewardStep: Int
    let membershipTier: String
    let isCustomerSignedIn: Bool
    let coffeeClubEnabled: Bool
    let coffeeClubShipmentCount: Int
    let coffeeClubIntervalWeeks: Int
    let coffeeClubDiscountPercent: Int
    let subscriptionPlans: [ContentView.AppSettings.CoffeeClub.Plan]?
    let coffeeClubProducts: [ContentView.Product]
    let memberName: String
    let coffeeClubOrders: [ContentView.AccountOrder]
    let seasonalEvents: [ContentView.EventSettings.SeasonalEvent]
    let savedRecipeCount: Int
    let primaryTextColor: Color
    let secondaryTextColor: Color
    let tertiaryTextColor: Color
    let cardFillColor: Color
    let accentColor: Color
    let pageBackgroundColor: Color
    let isLightAppearance: Bool
    let openCoffeeClubAction: () -> Void
    let openShopCategoryAction: (String) -> Void
    let openSubscriptionPlanAction: (String, String) -> Void
    let addCoffeeToClubAction: (ContentView.Product, ContentView.Product.Variant, Int, TallaFulfillmentMethod) -> Void
    @SceneStorage("discover.club.area") private var selectedClubAreaRaw = ClubArea.overview.rawValue
    @State private var configuredCoffee: ContentView.Product?
    @State private var configuredVariantID = ""
    @State private var configuredQuantity = 1
    @State private var configuredFulfillment: TallaFulfillmentMethod = .delivery

    private var selectedClubArea: ClubArea {
        get {
            let area = ClubArea(rawValue: selectedClubAreaRaw) ?? .overview
            return area == .coffeeSchool || area == .community ? .overview : area
        }
        set { selectedClubAreaRaw = newValue.rawValue }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            clubWelcomeHeader

            clubNavigation

            clubAreaContent
        }
        .sheet(item: $configuredCoffee) { product in
            coffeeClubConfigureSheet(product: product)
        }
    }

    private var clubNavigation: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach([ClubArea.overview, .coffeeClub, .rewards]) { area in
                    Button {
                        withAnimation(.easeInOut(duration: 0.22)) {
                            selectedClubAreaRaw = area.rawValue
                            discoverScrollTarget = "discover.club.\(area.id)"
                        }
                    } label: {
                        Text(area.title)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(selectedClubArea == area ? .white : primaryTextColor)
                            .lineLimit(1)
                            .padding(.horizontal, 14)
                            .frame(minHeight: 42)
                            .background(selectedClubArea == area ? accentColor : cardFillColor, in: Capsule())
                            .overlay(
                                Capsule()
                                    .stroke(TallaTheme.Colors.ink.opacity(selectedClubArea == area ? 0 : 0.16), lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(selectedClubArea == area ? .isSelected : [])
                    .accessibilityIdentifier("club.section.\(area.id)")
                }
            }
        }
        .contentMargins(.horizontal, 1, for: .scrollContent)
        .scrollClipDisabled()
    }

    @ViewBuilder
    private var clubAreaContent: some View {
        Group {
            switch selectedClubArea {
        case .overview:
            VStack(alignment: .leading, spacing: 14) {
                membershipDashboard
                ForYourRitualCard(
                    primaryTextColor: primaryTextColor,
                    secondaryTextColor: secondaryTextColor,
                    cardFillColor: cardFillColor,
                    accentColor: accentColor
                )
            }
        case .rewards:
            VStack(alignment: .leading, spacing: 14) {
                rewardsContent
                clubExclusives
            }
            .padding(.top, 2)
        case .coffeeClub:
            VStack(alignment: .leading, spacing: 24) {
                subscriptionsDetail
                coffeeClubDetail
            }
            .padding(.top, 2)
        case .coffeeSchool:
            coffeeSchoolContent
                .padding(.top, 2)
        case .community:
            VStack(alignment: .leading, spacing: 12) {
                Text("COMMUNITY")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(2.1)
                    .foregroundColor(TallaTheme.Colors.ink)
                Text("Keep exploring together.")
                    .font(.system(size: 24, weight: .semibold, design: .serif))
                    .foregroundColor(primaryTextColor)
                Text("Seasonal events, early access, and tasting moments from the wider Talla coffee community.")
                    .font(.system(size: 14))
                    .foregroundColor(secondaryTextColor)
                    .fixedSize(horizontal: false, vertical: true)
                clubExclusives
            }
            .padding(.top, 2)
            }
        }
        .id("discover.club.\(selectedClubArea.id)")
    }

    private var clubWelcomeHeader: some View {
        HStack(alignment: .center, spacing: 13) {
            Image(systemName: "cup.and.saucer.fill")
                .font(.system(size: 19, weight: .semibold))
                .foregroundColor(.white)
                .frame(width: 44, height: 44)
                .background(accentColor, in: RoundedRectangle(cornerRadius: 14, style: .continuous))

            VStack(alignment: .leading, spacing: 3) {
                Text("THE TALLA CLUB")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(2.0)
                    .foregroundColor(TallaTheme.Colors.ink)
                Text(isCustomerSignedIn ? "Welcome back, \(memberName)." : "Your coffee ritual, in one place.")
                    .font(.system(size: 22, weight: .semibold, design: .serif))
                    .foregroundColor(primaryTextColor)
                    .lineLimit(2)
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 3) {
                Text("\(beansBalance)")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundColor(primaryTextColor)
                Text("BEANS")
                    .font(.system(size: 8, weight: .bold))
                    .tracking(1.2)
                    .foregroundColor(secondaryTextColor)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(cardFillColor, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(TallaTheme.Colors.ink.opacity(0.18), lineWidth: 1))
    }

    private var coffeeClubOverviewCard: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("COFFEE CLUB")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(2.0)
                        .foregroundColor(Color(hex: 0xEFD6AF))
                    Text(coffeeClubEnabled ? "Your next bag is already\nwithin reach." : "Coffee Club is\ncoming soon.")
                        .font(.system(size: 27, weight: .bold, design: .serif))
                        .foregroundColor(.white)
                }
                Spacer()
                Image(systemName: "shippingbox.fill")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(width: 42, height: 42)
                    .background(Color.white.opacity(0.10), in: Circle())
            }

            Text(coffeeClubEnabled
                 ? "Choose your coffee once, then enjoy a considered delivery every few weeks — prepaid and without auto-renewal."
                 : "A considered subscription for your daily ritual.")
                .font(.system(size: 14))
                .foregroundColor(Color.white.opacity(0.72))
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 7) {
                overviewClubFact("\(coffeeClubShipmentCount) bags", icon: "shippingbox")
                overviewClubFact("Every \(coffeeClubIntervalWeeks) weeks", icon: "calendar")
                overviewClubFact("\(coffeeClubDiscountPercent)% saving", icon: "percent")
            }

            Button(coffeeClubEnabled ? "EXPLORE COFFEE CLUB" : "LEARN MORE") {
                selectedClubAreaRaw = ClubArea.coffeeClub.rawValue
            }
            .clubPrimaryButton(accent: Color(hex: 0x151515))
        }
        .padding(20)
        .background(
            LinearGradient(colors: [Color(hex: 0x151515), Color(hex: 0x56331C)], startPoint: .topLeading, endPoint: .bottomTrailing),
            in: RoundedRectangle(cornerRadius: 24, style: .continuous)
        )
    }

    private func overviewClubFact(_ title: String, icon: String) -> some View {
        Label(title, systemImage: icon)
            .font(.system(size: 10, weight: .semibold))
            .foregroundColor(Color.white.opacity(0.82))
            .lineLimit(1)
            .padding(.horizontal, 9)
            .padding(.vertical, 8)
            .background(Color.white.opacity(0.09), in: Capsule())
    }

    private var overviewSnapshot: some View {
        VStack(alignment: .leading, spacing: 13) {
            HStack {
                Text("YOUR SNAPSHOT")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(2.0)
                    .foregroundColor(TallaTheme.Colors.ink)
                Spacer()
                Text(membershipTier.uppercased())
                    .font(.system(size: 10, weight: .bold))
                    .tracking(1.2)
                    .foregroundColor(secondaryTextColor)
            }
            HStack(spacing: 9) {
                overviewMetric(value: "\(beansBalance)", label: "BEANS", icon: "sparkles")
                overviewMetric(value: "\(savedRecipeCount)", label: "RECIPES", icon: "book.closed.fill")
                overviewMetric(value: coffeeClubOrders.isEmpty ? "—" : "Active", label: "COFFEE CLUB", icon: "shippingbox.fill")
            }
            Button(isCustomerSignedIn ? "VIEW REWARDS" : "OPEN REWARDS") {
                selectedClubAreaRaw = ClubArea.rewards.rawValue
            }
            .clubSecondaryButton(accent: accentColor, foreground: primaryTextColor)
        }
        .padding(18)
        .background(cardFillColor, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(TallaTheme.Colors.ink.opacity(0.16), lineWidth: 1))
    }

    private func overviewMetric(value: String, label: String, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(TallaTheme.Colors.ink)
            Text(value)
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .foregroundColor(primaryTextColor)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Text(label)
                .font(.system(size: 8, weight: .bold))
                .tracking(1.1)
                .foregroundColor(secondaryTextColor)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(11)
        .background(accentColor.opacity(0.07), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var overviewShortcuts: some View {
        VStack(alignment: .leading, spacing: 11) {
            Text("KEEP EXPLORING")
                .font(.system(size: 10, weight: .bold))
                .tracking(2.0)
                .foregroundColor(TallaTheme.Colors.ink)
            HStack(spacing: 9) {
                overviewShortcut(title: "Coffee School", detail: "Learn your next brew", icon: "drop.fill") {
                    selectedClubAreaRaw = ClubArea.coffeeSchool.rawValue
                }
            }
        }
    }

    private func overviewShortcut(title: String, detail: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 9) {
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(TallaTheme.Colors.ink)
                Text(title)
                    .font(.system(size: 14, weight: .semibold, design: .serif))
                    .foregroundColor(primaryTextColor)
                Text(detail)
                    .font(.system(size: 11))
                    .foregroundColor(secondaryTextColor)
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity, minHeight: 94, alignment: .leading)
            .padding(13)
            .background(cardFillColor, in: RoundedRectangle(cornerRadius: 17, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 17, style: .continuous).stroke(TallaTheme.Colors.ink.opacity(0.15), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private var membershipDashboard: some View {
        let drinkRewardStep = max(rewardStep, 1)
        let cycleProgress = beansBalance % drinkRewardStep
        let rewardProgress = min(Double(cycleProgress) / Double(drinkRewardStep), 1)
        let rewardRemaining = cycleProgress == 0 ? drinkRewardStep : drinkRewardStep - cycleProgress
        let activeOrder = coffeeClubOrders.first(where: { order in
            guard let club = order.details?.coffeeClub else { return false }
            return club.lifecycleStatus == "active" || club.lifecycleStatus == "paused"
        })

        return VStack(alignment: .leading, spacing: 13) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("YOUR CLUB")
                        .font(.system(size: 9, weight: .bold))
                        .tracking(1.8)
                        .foregroundColor(TallaTheme.Colors.ink)
                    Text("A little closer to your next cup.")
                        .font(.system(size: 20, weight: .semibold, design: .serif))
                        .foregroundColor(primaryTextColor)
                }
                Spacer()
                Text("\(beansBalance)")
                    .font(.system(size: 21, weight: .bold, design: .rounded))
                    .foregroundColor(primaryTextColor)
                Text("BEANS")
                    .font(.system(size: 8, weight: .bold))
                    .tracking(1)
                    .foregroundColor(secondaryTextColor)
            }

            HStack(spacing: 8) {
                Text("Drink reward progress")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(secondaryTextColor)
                Spacer()
                Text("\(cycleProgress) / \(drinkRewardStep) Beans")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(TallaTheme.Colors.ink)
            }
            ProgressView(value: rewardProgress == 0 && beansBalance > 0 ? 0.02 : rewardProgress)
                .tint(TallaTheme.Colors.ink)
            Text("\(rewardRemaining) Beans to your next drink reward.")
                .font(.system(size: 11))
                .foregroundColor(secondaryTextColor)
                .fixedSize(horizontal: false, vertical: true)

            if let club = activeOrder?.details?.coffeeClub {
                HStack(spacing: 9) {
                    Image(systemName: "shippingbox.fill")
                        .foregroundColor(TallaTheme.Colors.ink)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(club.preference?.coffeeName ?? "Coffee Club delivery")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(primaryTextColor)
                        Text(club.nextShipmentAt.map { formattedClubDate($0) } ?? "\(club.remainingCount) deliveries remaining")
                            .font(.system(size: 11))
                            .foregroundColor(secondaryTextColor)
                    }
                    Spacer()
                    Text(club.lifecycleStatus.capitalized)
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(TallaTheme.Colors.ink)
                }
                .padding(11)
                .background(accentColor.opacity(0.07), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }

            Button("OPEN REWARDS") { selectedClubAreaRaw = ClubArea.rewards.rawValue }
                .font(.system(size: 10, weight: .bold))
                .tracking(1.2)
                .foregroundColor(primaryTextColor)
                .frame(maxWidth: .infinity, minHeight: 36)
                .background(accentColor.opacity(0.13), in: Capsule())
                .buttonStyle(.plain)
        }
        .padding(16)
        .background(cardFillColor, in: RoundedRectangle(cornerRadius: 21, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 21, style: .continuous).stroke(TallaTheme.Colors.ink.opacity(0.16), lineWidth: 1))
    }

    private func formattedClubDate(_ value: String) -> String {
        let parser = ISO8601DateFormatter()
        if let date = parser.date(from: value) {
            let formatter = DateFormatter()
            formatter.dateFormat = "EEE, d MMM · h:mm a"
            return formatter.string(from: date)
        }
        return value.replacingOccurrences(of: "T", with: " ").replacingOccurrences(of: "Z", with: "")
    }

    private var clubExclusives: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("CLUB EXCLUSIVES")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(2.1)
                        .foregroundColor(TallaTheme.Colors.ink)
                    Text("More to look forward to")
                        .font(.system(size: 24, weight: .semibold, design: .serif))
                        .foregroundColor(primaryTextColor)
                }
                Spacer()
                Image(systemName: "star.circle.fill")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundColor(TallaTheme.Colors.ink)
            }

            if seasonalEvents.isEmpty {
                exclusiveRow(title: "Seasonal coffees", detail: "First taste of limited drops", icon: "leaf.fill")
                exclusiveRow(title: "Member pricing", detail: "Better value on your regulars", icon: "tag.fill")
            } else {
                ForEach(seasonalEvents.prefix(2)) { event in
                    exclusiveRow(title: event.titleEN, detail: event.subtitleEN, icon: event.symbol.isEmpty ? "sparkles" : event.symbol)
                }
            }

            HStack(spacing: 8) {
                exclusivePill("Early access")
                exclusivePill("Tasting events")
                exclusivePill("Limited drops")
            }
        }
        .padding(21)
        .background(
            LinearGradient(colors: isLightAppearance ? [TallaTheme.Colors.lightElevatedSurface, TallaTheme.Colors.lightSurface] : [cardFillColor, cardFillColor], startPoint: .topLeading, endPoint: .bottomTrailing),
            in: RoundedRectangle(cornerRadius: 25, style: .continuous)
        )
    }

    private func exclusiveRow(title: String, detail: String, icon: String) -> some View {
        HStack(spacing: 11) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(isLightAppearance ? Color(hex: 0x6C431F) : primaryTextColor)
                .frame(width: 34, height: 34)
                .background(Color.white.opacity(0.45), in: Circle())
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.system(size: 14, weight: .semibold)).foregroundColor(primaryTextColor)
                Text(detail).font(.system(size: 12)).foregroundColor(isLightAppearance ? Color(hex: 0x4A2A16).opacity(0.78) : secondaryTextColor)
            }
            Spacer()
        }
    }

    private func exclusivePill(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 10, weight: .bold))
            .foregroundColor(isLightAppearance ? Color(hex: 0x4A2A16) : primaryTextColor)
            .padding(.horizontal, 9)
            .padding(.vertical, 7)
            .background(Color.white.opacity(0.42), in: Capsule())
    }

    private var rewardsCard: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("TALLA REWARDS CLUB")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(2.1)
                        .foregroundColor(TallaTheme.Colors.ink)
                    Text(isCustomerSignedIn ? "Member wallet" : "Your member wallet")
                        .font(.system(size: 24, weight: .semibold, design: .serif))
                        .foregroundColor(primaryTextColor)
                }
                Spacer()
                Image(systemName: "sparkles")
                    .font(.system(size: 19, weight: .bold))
                    .foregroundColor(TallaTheme.Colors.ink)
                    .frame(width: 46, height: 46)
                    .background(accentColor.opacity(0.13), in: Circle())
            }
            HStack(alignment: .lastTextBaseline, spacing: 8) {
                Text(isCustomerSignedIn ? "\(beansBalance)" : "—")
                    .font(.system(size: 52, weight: .bold, design: .serif))
                    .foregroundColor(primaryTextColor)
                Text("BEANS")
                    .font(.system(size: 11, weight: .bold))
                    .tracking(2)
                    .foregroundColor(secondaryTextColor)
            }
            HStack(spacing: 0) {
                rewardWalletRow(title: "TIER", value: membershipTier)
                Rectangle().fill(accentColor.opacity(0.16)).frame(width: 1, height: 32)
                rewardWalletRow(title: "NEXT REWARD", value: "50 Beans")
            }
            .padding(.vertical, 13)
            .background(accentColor.opacity(0.07), in: RoundedRectangle(cornerRadius: 15, style: .continuous))
            Button(isCustomerSignedIn ? "VIEW REWARDS" : "OPEN REWARDS") {
                selectedClubAreaRaw = ClubArea.rewards.rawValue
            }
            .clubPrimaryButton(accent: accentColor)
        }
        .padding(21)
        .background(cardFillColor, in: RoundedRectangle(cornerRadius: 25, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 25, style: .continuous).stroke(TallaTheme.Colors.ink.opacity(0.18), lineWidth: 1))
    }

    private func rewardWalletRow(title: String, value: String) -> some View {
        VStack(spacing: 4) {
            Text(title).font(.system(size: 8, weight: .bold)).tracking(1.3).foregroundColor(secondaryTextColor)
            Text(value).font(.system(size: 13, weight: .semibold)).foregroundColor(primaryTextColor)
        }
        .frame(maxWidth: .infinity)
    }

    private var coffeeClubCard: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                Text("TALLA COFFEE CLUB")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(2.1)
                    .foregroundColor(Color(hex: 0xEFD6AF))
                Spacer()
                Image(systemName: "shippingbox.fill")
                    .foregroundColor(.white)
            }
            Text(coffeeClubEnabled ? "Your coffee,\non repeat." : "Coffee Club\nis coming soon.")
                .font(.system(size: 32, weight: .bold, design: .serif))
                .foregroundColor(.white)
            Text(coffeeClubEnabled
                 ? "A considered subscription for a better daily ritual."
                 : "A considered subscription for your daily ritual.")
                .font(.system(size: 14))
                .foregroundColor(Color.white.opacity(0.72))
            HStack(spacing: 0) {
                coffeeClubStep(number: "01", title: "CHOOSE")
                coffeeClubStep(number: "02", title: "RECEIVE")
                coffeeClubStep(number: "03", title: "BREW")
            }
            .padding(.vertical, 14)
            .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            Button("EXPLORE COFFEE CLUB") {
                selectedClubAreaRaw = ClubArea.coffeeClub.rawValue
            }
            .clubPrimaryButton(accent: Color(hex: 0x151515))
        }
        .padding(22)
        .background(
            LinearGradient(colors: [Color(hex: 0x151515), Color(hex: 0x4A2A16)], startPoint: .topLeading, endPoint: .bottomTrailing),
            in: RoundedRectangle(cornerRadius: 25, style: .continuous)
        )
    }

    private func coffeeClubStep(number: String, title: String) -> some View {
        VStack(spacing: 5) {
            Text(number).font(.system(size: 11, weight: .bold, design: .monospaced)).foregroundColor(.white)
            Text(title).font(.system(size: 8, weight: .bold)).tracking(1.2).foregroundColor(Color.white.opacity(0.72))
        }
        .frame(maxWidth: .infinity)
    }

    private var coffeeSchoolCard: some View {
        Button {
            selectedClubAreaRaw = ClubArea.coffeeSchool.rawValue
        } label: {
            VStack(alignment: .leading, spacing: 17) {
                HStack {
                    Text("COFFEE SCHOOL")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(2.1)
                    Spacer()
                    Text("START →")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(1.2)
                }
                .foregroundColor(isLightAppearance ? Color(hex: 0x5D371D) : primaryTextColor)
                Text("Taste more.\nUnderstand more.")
                    .font(.system(size: 31, weight: .bold, design: .serif))
                    .foregroundColor(primaryTextColor)
                    .multilineTextAlignment(.leading)
                Text("A guided path from flavour notes to confident brewing.")
                    .font(.system(size: 14))
                    .foregroundColor(isLightAppearance ? Color(hex: 0x4A2A16).opacity(0.78) : secondaryTextColor)
                HStack(spacing: 7) {
                    schoolPathStep(icon: "leaf.fill", title: "TASTE")
                    schoolPathStep(icon: "drop.fill", title: "BREW")
                    schoolPathStep(icon: "checkmark.seal.fill", title: "MASTER")
                }
            }
            .padding(22)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                LinearGradient(colors: isLightAppearance ? [TallaTheme.Colors.lightSurface, TallaTheme.Colors.lightElevatedSurface] : [cardFillColor, cardFillColor], startPoint: .topLeading, endPoint: .bottomTrailing),
                in: RoundedRectangle(cornerRadius: 25, style: .continuous)
            )
        }
        .buttonStyle(.plain)
    }

    private func schoolPathStep(icon: String, title: String) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon).font(.system(size: 14, weight: .bold))
            Text(title).font(.system(size: 8, weight: .bold)).tracking(1.1)
        }
        .foregroundColor(isLightAppearance ? Color(hex: 0x5D371D) : primaryTextColor)
        .frame(maxWidth: .infinity)
        .frame(height: 52)
        .background(Color.white.opacity(0.38), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
    }

    private var coffeeClubDetail: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                Text("Coffee Club")
                    .font(.system(size: 28, weight: .semibold, design: .serif))
                    .foregroundColor(primaryTextColor)
                Spacer()
                Text("PREPAID")
                    .font(.system(size: 9, weight: .bold))
                    .tracking(1.2)
                    .foregroundColor(TallaTheme.Colors.ink)
            }
            Text("Build your next set of deliveries. Pay once; renew when you’re ready.")
                .font(.system(size: 14))
                .foregroundColor(secondaryTextColor)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 7) {
                clubFact("\(coffeeClubShipmentCount) deliveries", icon: "shippingbox.fill")
                clubFact("Every \(coffeeClubIntervalWeeks) weeks", icon: "calendar")
                clubFact("\(coffeeClubDiscountPercent)% off", icon: "percent")
            }
            Text("PICK YOUR COFFEE")
                .font(.system(size: 10, weight: .bold))
                .tracking(1.8)
                .foregroundColor(TallaTheme.Colors.ink)

            if coffeeClubProducts.isEmpty {
                Text("Eligible products will appear here when the shop is loaded.")
                    .font(.system(size: 14))
                    .foregroundColor(secondaryTextColor)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(coffeeClubProducts) { product in
                            coffeeClubProductCard(product)
                        }
                    }
                }
            }
            if coffeeClubProducts.isEmpty {
                Button("CHOOSE PLAN ITEMS") {
                    selectedClubAreaRaw = ClubArea.overview.rawValue
                    openCoffeeClubAction()
                }
                .font(.system(size: 12, weight: .bold))
                .tracking(1.6)
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .frame(minHeight: 52)
                .background(accentColor, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .buttonStyle(.plain)
            }
        }
    }

    private var subscriptionsDetail: some View {
        VStack(alignment: .leading, spacing: 25) {
            VStack(alignment: .leading, spacing: 7) {
                Text("SUBSCRIPTIONS")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(2.2)
                    .foregroundColor(TallaTheme.Colors.ink)
                Text("Coffee, on your terms.")
                    .font(.system(size: 30, weight: .medium, design: .serif))
                    .foregroundColor(primaryTextColor)
                Text("A good ritual, made easy to keep.")
                    .font(.system(size: 15))
                    .foregroundColor(secondaryTextColor)
            }

            subscriptionFlexibilityNote

            VStack(alignment: .leading, spacing: 9) {
                subscriptionGroupHeading("AT HOME", detail: "Your coffee shelf, taken care of.")
                VStack(spacing: 0) {
                    subscriptionPlanCards(group: "home")
                }
            }

            VStack(alignment: .leading, spacing: 9) {
                subscriptionGroupHeading("FOR YOUR DAY", detail: "At work or on the way.")
                VStack(spacing: 0) {
                    subscriptionPlanCards(group: "day")
                    if subscriptionPlans?.contains(where: { $0.enabled && $0.group == "day" }) == true {
                        subscriptionRowDivider
                    }
                    subscriptionPlanCard(title: "Daily cup pass", detail: "20 drinks · pickup · valid for 30 days.", icon: "cup.and.saucer", actionTitle: "Choose a drink") {
                        openShopCategoryAction("ready-made-drinks")
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func subscriptionPlanCards(group: String) -> some View {
        if let plans = subscriptionPlans {
            let visiblePlans = plans.filter { $0.enabled && $0.group == group }
            ForEach(Array(visiblePlans.enumerated()), id: \.element.id) { index, plan in
                subscriptionPlanCard(
                    title: AppLocalization.currentLanguage.effectiveLanguageCode == "ar" && !plan.titleAR.isEmpty ? plan.titleAR : plan.titleEN,
                    detail: AppLocalization.currentLanguage.effectiveLanguageCode == "ar" && !plan.detailAR.isEmpty ? plan.detailAR : plan.detailEN,
                    icon: plan.icon,
                    actionTitle: coffeeClubEnabled ? subscriptionCTA(for: plan.id) : nil,
                    action: coffeeClubEnabled ? { openSubscriptionPlanAction(plan.id, plan.categoryKey) } : nil
                )
                if index < visiblePlans.count - 1 { subscriptionRowDivider }
            }
        } else if group == "home" {
            subscriptionPlanCard(title: "Bean deliveries", detail: "\(coffeeClubShipmentCount) deliveries · every \(coffeeClubIntervalWeeks) weeks · \(coffeeClubDiscountPercent)% off", icon: "shippingbox", actionTitle: coffeeClubEnabled ? "Choose beans" : nil, action: coffeeClubEnabled ? { openSubscriptionPlanAction("beans", "coffee-beans") } : nil)
            subscriptionRowDivider
            subscriptionPlanCard(title: "Drip bags", detail: "A fresh cup, every week.", icon: "drop", actionTitle: coffeeClubEnabled ? "Choose drip bags" : nil, action: coffeeClubEnabled ? { openSubscriptionPlanAction("drip-bags", "drip-bags") } : nil)
            subscriptionRowDivider
            subscriptionPlanCard(title: "Discovery box", detail: "A new seasonal selection.", icon: "sparkles", actionTitle: coffeeClubEnabled ? "Choose a box" : nil, action: coffeeClubEnabled ? { openSubscriptionPlanAction("seasonal-box", "gifts") } : nil)
            subscriptionRowDivider
            subscriptionPlanCard(title: "Gahwa replenishment", detail: "Arabic coffee, ready when you are.", icon: "flame", actionTitle: coffeeClubEnabled ? "Choose Gahwa" : nil, action: coffeeClubEnabled ? { openSubscriptionPlanAction("arabic-coffee", "arabic-coffee-beans") } : nil)
            subscriptionRowDivider
            subscriptionPlanCard(title: "Machine care", detail: "Cleaning and descaling essentials.", icon: "wrench.and.screwdriver", actionTitle: coffeeClubEnabled ? "Choose supplies" : nil, action: coffeeClubEnabled ? { openSubscriptionPlanAction("equipment", "coffee-equipment") } : nil)
            subscriptionRowDivider
            subscriptionPlanCard(title: "Coffee filters", detail: "V60 · AeroPress · Kalita · Chemex.", icon: "line.3.horizontal.decrease", actionTitle: coffeeClubEnabled ? "Choose filters" : nil, action: coffeeClubEnabled ? { openSubscriptionPlanAction("filters", "coffee-equipment") } : nil)
        } else {
            subscriptionPlanCard(title: "Office coffee", detail: "Multi-bag supply · pickup or Bahrain delivery.", icon: "building.2", actionTitle: coffeeClubEnabled ? "Build a plan" : nil, action: coffeeClubEnabled ? { openSubscriptionPlanAction("office", "coffee-beans") } : nil)
        }
    }

    private func subscriptionCTA(for planID: String) -> String {
        switch planID {
        case "beans": return "Choose beans"
        case "drip-bags": return "Choose drip bags"
        case "seasonal-box": return "Choose a box"
        case "arabic-coffee": return "Choose Gahwa"
        case "equipment": return "Choose supplies"
        case "filters": return "Choose filters"
        case "office": return "Build a plan"
        default: return "Choose plan"
        }
    }

    private var subscriptionFlexibilityNote: some View {
        HStack(spacing: 9) {
            Image(systemName: "arrow.triangle.2.circlepath")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(TallaTheme.Colors.ink)
            Text("Prepaid, never auto-renews")
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(secondaryTextColor)
            Text("·")
                .foregroundColor(tertiaryTextColor)
            Text("Skip · pause · swap")
                .font(.system(size: 12))
                .foregroundColor(secondaryTextColor)
            Spacer(minLength: 0)
        }
        .padding(.vertical, 12)
        .overlay(alignment: .bottom) {
            Rectangle().fill(accentColor.opacity(0.18)).frame(height: 1)
        }
    }

    private var subscriptionRowDivider: some View {
        Rectangle()
            .fill(accentColor.opacity(0.16))
            .frame(height: 1)
            .padding(.leading, 45)
    }

    private func subscriptionGroupHeading(_ title: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.system(size: 10, weight: .bold))
                .tracking(1.8)
                .foregroundColor(TallaTheme.Colors.ink)
            Text(detail)
                .font(.system(size: 13))
                .foregroundColor(secondaryTextColor)
        }
    }

    private func subscriptionPlanCard(
        title: String,
        detail: String,
        icon: String,
        actionTitle: String? = nil,
        action: (() -> Void)? = nil
    ) -> some View {
        Button {
            action?()
        } label: {
            HStack(alignment: .center, spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 17, weight: .medium))
                    .foregroundColor(TallaTheme.Colors.ink)
                    .frame(width: 32, height: 36)

                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.system(size: 16, weight: .medium, design: .serif))
                        .foregroundColor(primaryTextColor)
                        .lineLimit(1)
                    Text(detail)
                        .font(.system(size: 12))
                        .foregroundColor(secondaryTextColor)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 4)
                if action != nil {
                    Image(systemName: "arrow.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(TallaTheme.Colors.ink)
                } else {
                    Text("SOON")
                        .font(.system(size: 8, weight: .bold))
                        .tracking(1)
                        .foregroundColor(tertiaryTextColor)
                }
            }
            .padding(.vertical, 11)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(action == nil)
        .accessibilityLabel("\(title). \(detail). \(actionTitle ?? "Coming soon")")
    }

    private func coffeeClubProductCard(_ product: ContentView.Product) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Group {
                if let imageURL = product.imageURL {
                    AsyncImage(url: imageURL) { phase in
                        if let image = phase.image {
                            image.resizable().scaledToFill()
                        } else if case .failure = phase {
                            productPlaceholder
                        } else {
                            ZStack {
                                productPlaceholder
                                ProgressView()
                                    .tint(TallaTheme.Colors.ink)
                            }
                        }
                    }
                } else {
                    productPlaceholder
                }
            }
            .frame(width: 150, height: 130)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

            Text(product.name)
                .font(.system(size: 14, weight: .semibold, design: .serif))
                .foregroundColor(primaryTextColor)
                .lineLimit(2)
                .frame(width: 150, alignment: .leading)
            Text(product.defaultVariant?.price ?? product.price)
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(secondaryTextColor)
            Button("CHOOSE FOR PLAN") {
                configuredCoffee = product
                configuredVariantID = product.variants.first(where: \.isAvailableForSale)?.id ?? ""
                configuredQuantity = 1
                configuredFulfillment = .delivery
            }
            .font(.system(size: 9, weight: .bold))
            .tracking(1.0)
            .foregroundColor(.white)
            .frame(width: 150)
            .frame(minHeight: 34)
            .background(accentColor, in: Capsule())
            .buttonStyle(.plain)
        }
        .padding(10)
        .frame(width: 170, alignment: .leading)
        .background(cardFillColor, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(TallaTheme.Colors.ink.opacity(0.16), lineWidth: 1))
    }

    private func coffeeClubConfigureSheet(product: ContentView.Product) -> some View {
        NavigationStack {
            Form {
                Section("Coffee") {
                    Text(product.name)
                        .font(.headline)
                    if product.hasVariantChoices {
                        Picker("Bag size", selection: $configuredVariantID) {
                            ForEach(product.variants.filter(\.isAvailableForSale)) { variant in
                                Text(variant.title).tag(variant.id)
                            }
                        }
                    }
                    Stepper("Quantity · \(configuredQuantity)", value: $configuredQuantity, in: 1...6)
                    if let variant = product.variants.first(where: { $0.id == configuredVariantID && $0.isAvailableForSale }) {
                        HStack {
                            Text("Selected price")
                            Spacer()
                            Text(variant.price)
                                .fontWeight(.semibold)
                        }
                    }
                }

                Section("Fulfilment") {
                    Picker("Receive your coffee", selection: $configuredFulfillment) {
                        Text("Delivery").tag(TallaFulfillmentMethod.delivery)
                        Text("Pickup at Talla").tag(TallaFulfillmentMethod.pickup)
                    }
                    .pickerStyle(.segmented)

                    Text(configuredFulfillment == .pickup
                         ? "Collect from Talla in Riffa when your shipment is ready."
                         : "Delivery is scheduled with your Coffee Club shipments.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section {
                    Button {
                        guard let variant = product.variants.first(where: { $0.id == configuredVariantID && $0.isAvailableForSale }) else { return }
                        addCoffeeToClubAction(product, variant, configuredQuantity, configuredFulfillment)
                        configuredCoffee = nil
                    } label: {
                        Text("ADD TO COFFEE CLUB")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.tallaPrimary)
                    .tint(TallaTheme.Colors.ink)
                }
            }
            .navigationTitle("Customize your bag")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { configuredCoffee = nil } label: { Label("Cancel", systemImage: "xmark") }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private var productPlaceholder: some View {
        ZStack {
            LinearGradient(colors: [accentColor.opacity(0.24), accentColor.opacity(0.06)], startPoint: .topLeading, endPoint: .bottomTrailing)
            Image(systemName: "cup.and.saucer.fill")
                .font(.system(size: 28, weight: .light))
                .foregroundColor(TallaTheme.Colors.ink)
        }
    }

    private func clubFact(_ title: String, icon: String) -> some View {
        Label(title, systemImage: icon)
            .font(.system(size: 13, weight: .semibold))
            .foregroundColor(primaryTextColor)
            .padding(.horizontal, 14)
            .frame(minHeight: 42)
            .background(cardFillColor, in: Capsule())
            .overlay(Capsule().stroke(TallaTheme.Colors.ink.opacity(0.16), lineWidth: 1))
    }

}

private struct ForYourRitualCard: View {
    @AppStorage(BrewingSectionView.BrewSessionStorage.profileExperienceKey) private var experience = "basics"
    @AppStorage(BrewingSectionView.BrewSessionStorage.profileBrewerKey) private var brewer = "v60"
    @AppStorage(BrewingSectionView.BrewSessionStorage.profileTasteKey) private var taste = "balanced"
    @AppStorage(BrewingSectionView.BrewSessionStorage.lastMethodKey) private var lastMethod = ""

    let primaryTextColor: Color
    let secondaryTextColor: Color
    let cardFillColor: Color
    let accentColor: Color

    private var methodName: String {
        switch lastMethod.lowercased() {
        case "aeropress": return "AeroPress"
        case "frenchpress", "french_press": return "French press"
        case "espresso": return "Espresso"
        case "kalita": return "Kalita Wave"
        case "moka": return "Moka pot"
        default: return brewer == "v60" ? "V60 pour over" : "your saved brew"
        }
    }

    private var tasteLabel: String {
        switch taste.lowercased() {
        case "bright", "fruity": return "bright and fruity"
        case "bold", "strong": return "bold and full-bodied"
        case "sweet": return "sweet and rounded"
        default: return "balanced and clear"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "wand.and.stars")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(TallaTheme.Colors.ink)
                    .frame(width: 42, height: 42)
                    .background(accentColor.opacity(0.14), in: Circle())

                VStack(alignment: .leading, spacing: 4) {
                    Text("FOR YOUR RITUAL")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(2.1)
                        .foregroundColor(TallaTheme.Colors.ink)
                    Text("A better next cup")
                        .font(.system(size: 24, weight: .semibold, design: .serif))
                        .foregroundColor(primaryTextColor)
                }
                Spacer(minLength: 0)
            }

            Text("Try \(methodName) with a \(tasteLabel) profile.")
                .font(.system(size: 15))
                .foregroundColor(secondaryTextColor)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 8) {
                ritualChip(title: methodName, icon: "cup.and.saucer.fill")
                ritualChip(title: tasteLabel.capitalized, icon: "sparkles")
            }
        }
        .padding(21)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(cardFillColor, in: RoundedRectangle(cornerRadius: 25, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 25, style: .continuous).stroke(TallaTheme.Colors.ink.opacity(0.18), lineWidth: 1))
    }

    private func ritualChip(title: String, icon: String) -> some View {
        Label(title, systemImage: icon)
            .font(.system(size: 11, weight: .semibold))
            .foregroundColor(primaryTextColor)
            .lineLimit(1)
            .padding(.horizontal, 11)
            .padding(.vertical, 9)
            .background(accentColor.opacity(0.09), in: Capsule())
    }
}

private extension View {
    func clubPrimaryButton(accent: Color) -> some View {
        self
            .font(.system(size: 11, weight: .bold))
            .tracking(1.5)
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .frame(minHeight: 44)
            .background(accent, in: Capsule())
            .buttonStyle(.plain)
    }

    func clubSecondaryButton(accent: Color, foreground: Color) -> some View {
        self
            .font(.system(size: 11, weight: .bold))
            .tracking(1.5)
            .foregroundColor(foreground)
            .frame(maxWidth: .infinity)
            .frame(minHeight: 42)
            .background(accent.opacity(0.12), in: Capsule())
            .overlay(Capsule().stroke(accent.opacity(0.22), lineWidth: 1))
            .buttonStyle(.plain)
    }
}
