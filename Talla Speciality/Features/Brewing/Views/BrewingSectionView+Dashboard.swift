import Foundation
import SwiftUI
#if canImport(PhotosUI)
import PhotosUI
#endif
#if canImport(FoundationModels)
import FoundationModels
#endif
#if canImport(ActivityKit)
import ActivityKit
#endif
#if canImport(WatchConnectivity) && os(iOS)
import WatchConnectivity
#endif
#if canImport(UIKit)
import UIKit
#endif


extension BrewingSectionView {
    var brewingDashboardContent: some View {
        VStack(alignment: .leading, spacing: TallaTheme.Page.spacing) {
            primaryBrewActionCard
            tallaBrewPassportSection
            dashboardSupportedDevicesSection
            dashboardContinueSection
            dashboardSavedRecipesSection
            dashboardQuickToolsSection
            dashboardBrowseMethodsSection
        }
    }

    // A compact method passport: the three ways Talla helps a customer brew at home.
    // Keep this action-led so the card feels like a destination, not another settings panel.
    var tallaBrewPassportSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .bottom, spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("TALLA PASSPORT")
                        .font(Font.custom("AvenirNext-Bold", size: 10))
                        .tracking(2.1)
                        .foregroundColor(brewAccentColor)

                    Text("Find your brew rhythm")
                        .font(Font.custom("Georgia-Bold", size: isCompact ? 24 : 28))
                        .foregroundColor(primaryTextColor)

                    Text("Three clear ways to brew.")
                        .font(.system(size: 12))
                        .foregroundColor(secondaryTextColor)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 8)

                ZStack {
                    Circle()
                        .fill(brewAccentColor.opacity(0.14))
                    Image(systemName: "map.fill")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(brewAccentColor)
                }
                .frame(width: 42, height: 42)
                .accessibilityHidden(true)
            }

            HStack(spacing: 9) {
                tallaBrewPassportCard(
                    title: "V60",
                    eyebrow: "POUR OVER",
                    detail: "Clarity & control",
                    metric: "15 g · 250 g",
                    icon: "triangle",
                    tint: Color(hex: 0x6F8B55)
                ) {
                    createRecipeBrewer = "v60"
                    recipeBrewControlMode = "Manual"
                    activeDashboardDestination = .createRecipe
                }

                tallaBrewPassportCard(
                    title: "Espresso",
                    eyebrow: "DIAL IN",
                    detail: "Precise & repeatable",
                    metric: "18 g · 36 g",
                    icon: "dial.medium",
                    tint: Color(hex: 0xA86B45),
                    isDisabled: !espressoWorkspaceEnabled
                ) {
                    activeDashboardDestination = .espressoWorkspace
                }

                tallaBrewPassportCard(
                    title: "xBloom",
                    eyebrow: "AUTOMATED",
                    detail: "Recipe to machine",
                    metric: "Grind · pour · enjoy",
                    icon: "wand.and.stars",
                    tint: Color(hex: 0x6686A5)
                ) {
                    createRecipeBrewer = "v60"
                    recipeBrewControlMode = "xBloom Studio"
                    activeDashboardDestination = .createRecipe
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(
                colors: [cardFillColor, brewAccentColor.opacity(isOLEDAppearance ? 0.08 : 0.045)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .overlay(
            RoundedRectangle(cornerRadius: TallaTheme.Page.cardRadius, style: .continuous)
                .stroke(brewAccentColor.opacity(0.20), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: TallaTheme.Page.cardRadius, style: .continuous))
        .accessibilityElement(children: .contain)
    }

    private func destinationHero(eyebrow: String, title: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(eyebrow)
                .font(TallaTheme.Fonts.eyebrow)
                .tracking(1.8)
                .foregroundStyle(brewAccentColor)
            Text(title)
                .font(TallaTheme.Page.heading)
                .foregroundStyle(brewPrimaryTextColor)
            Text(detail)
                .font(TallaTheme.Fonts.body)
                .foregroundStyle(brewSecondaryTextColor)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    @ViewBuilder
    func tallaBrewPassportCard(
        title: String,
        eyebrow: String,
        detail: String,
        metric: String,
        icon: String,
        tint: Color,
        isDisabled: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                    .frame(width: 34, height: 34)
                    .background(tint, in: RoundedRectangle(cornerRadius: 11, style: .continuous))

                VStack(alignment: .leading, spacing: 3) {
                    Text(eyebrow)
                        .font(.system(size: 8, weight: .black))
                        .tracking(1.1)
                        .foregroundColor(tint)
                        .lineLimit(1)

                    Text(title)
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundColor(primaryTextColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)

                    Text(detail)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(secondaryTextColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }

                Spacer(minLength: 0)

                HStack(spacing: 4) {
                    Text(metric)
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundColor(secondaryTextColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.65)
                    Spacer(minLength: 2)
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(tint)
                }
            }
            .padding(11)
            .frame(maxWidth: .infinity, minHeight: 154, alignment: .topLeading)
            .background(cardFillColor.opacity(isDisabled ? 0.55 : 1))
            .overlay(
                RoundedRectangle(cornerRadius: 17, style: .continuous)
                    .stroke(tint.opacity(isDisabled ? 0.10 : 0.24), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 17, style: .continuous))
            .opacity(isDisabled ? 0.52 : 1)
        }
        .buttonStyle(.plain)
        .disabled(isDisabled)
        .accessibilityLabel("\(title), \(detail)")
    }

    var dashboardSupportedDevicesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            dashboardSectionTitle(AppLocalization.text("supported_devices", fallback: "Supported devices"))

            VStack(alignment: .leading, spacing: 13) {
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: "dot.radiowaves.left.and.right")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(brewAccentColor)
                        .frame(width: 40, height: 40)
                        .background(brewAccentColor.opacity(0.12))
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                    VStack(alignment: .leading, spacing: 4) {
                        Text(AppLocalization.text("supported_devices_title", fallback: "Connect your brew setup"))
                            .font(Font.custom("Georgia-Bold", size: 19))
                            .foregroundColor(primaryTextColor)
                        Text(AppLocalization.text("supported_devices_detail", fallback: "Talla reads live weight and flow from supported Bluetooth coffee scales."))
                            .font(.system(size: 12, weight: .regular))
                            .foregroundColor(secondaryTextColor)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                Text(AppLocalization.text("supported_scales_list", fallback: "Acaia · Varia AKU Pro / Mini / Micro · BOOKOO · GINA · HIROIA JIMMY · MANTABREW · TIMEMORE"))
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(primaryTextColor)
                    .fixedSize(horizontal: false, vertical: true)

                Text(AppLocalization.text("supported_equipment_list", fallback: "Recipe equipment: Varia ORBI, VS4, and VS6. Device control stays in the manufacturer app."))
                    .font(.system(size: 11, weight: .regular))
                    .foregroundColor(secondaryTextColor)
                    .fixedSize(horizontal: false, vertical: true)

                Button {
                    isScalePickerPresented = true
                } label: {
                    Label(AppLocalization.text("connect_supported_scale", fallback: "Connect a supported scale"), systemImage: "link")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(brewAccentForegroundColor)
                        .frame(maxWidth: .infinity, minHeight: 40)
                        .background(brewAccentColor)
                        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                }
                .buttonStyle(.plain)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(cardFillColor)
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(TallaTheme.Colors.ink.opacity(0.16), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
    }

    var primaryBrewActionCard: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top, spacing: 14) {
                Image(systemName: "brain.head.profile")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(brewAccentForegroundColor)
                    .frame(width: 46, height: 46)
                    .background(accentColor)
                    .clipShape(Circle())
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 8) {
                    Text(AppLocalization.text("brew_coach", fallback: "Brew Coach"))
                        .font(Font.custom("Georgia-Bold", size: isCompact ? 25 : 30))
                        .foregroundColor(primaryTextColor)
                        .fixedSize(horizontal: false, vertical: true)

                Text(AppLocalization.text("brew_coach_default_detail", fallback: "A guided start using your recent brews and setup."))
                        .font(bodyFont)
                        .foregroundColor(secondaryTextColor)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            VStack(spacing: 10) {
                Button {
                    activeDashboardDestination = .brewCoach
                } label: {
                    Label(AppLocalization.text("start_brew_coach", fallback: "Start with Brew Coach"), systemImage: "arrow.forward")
                        .font(Font.custom("AvenirNext-Bold", size: 12))
                        .tracking(AppLocalization.letterSpacing(1.2))
                        .textCase(.uppercase)
                        .lineLimit(1)
                        .minimumScaleFactor(0.76)
                        .foregroundColor(brewAccentForegroundColor)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(accentColor)
                        .clipShape(Capsule(style: .continuous))
                }
                .buttonStyle(.plain)

                HStack(spacing: 10) {
                    Button {
                        activeDashboardDestination = .createRecipe
                    } label: {
                        Label(AppLocalization.text("create_recipe", fallback: "Create Recipe"), systemImage: "slider.horizontal.3")
                            .font(Font.custom("AvenirNext-Bold", size: 12))
                            .tracking(AppLocalization.letterSpacing(1.2))
                            .textCase(.uppercase)
                            .lineLimit(1)
                            .minimumScaleFactor(0.72)
                            .foregroundColor(primaryTextColor)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(cardFillColor)
                            .overlay(
                                Capsule(style: .continuous)
                                    .stroke(TallaTheme.Colors.ink.opacity(0.22), lineWidth: 1)
                            )
                            .clipShape(Capsule(style: .continuous))
                    }
                    .buttonStyle(.plain)

                    if coffeeMemoryEnabled && roastDateOCREnabled {
                        Button {
                            activeDashboardDestination = .scanCoffeeBag
                        } label: {
                            Text(AppLocalization.text("scan_coffee_bag", fallback: "Scan Coffee Bag"))
                                .font(Font.custom("AvenirNext-Bold", size: 12))
                                .tracking(AppLocalization.letterSpacing(1.2))
                                .textCase(.uppercase)
                                .lineLimit(1)
                                .minimumScaleFactor(0.72)
                                .foregroundColor(primaryTextColor)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 13)
                                .background(cardFillColor)
                                .overlay(
                                    Capsule(style: .continuous)
                                        .stroke(TallaTheme.Colors.ink.opacity(0.22), lineWidth: 1)
                                )
                                .clipShape(Capsule(style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(cardFillColor)
        .overlay(
            RoundedRectangle(cornerRadius: TallaTheme.Page.cardRadius, style: .continuous)
                .stroke(TallaTheme.Colors.ink.opacity(0.18), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: TallaTheme.Page.cardRadius, style: .continuous))
        .accessibilityElement(children: .contain)
    }

    var dashboardContinueSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            dashboardSectionTitle(
                isBrewModeRunning || brewModeElapsedSeconds > 0
                    ? AppLocalization.text("continue_active_brew", fallback: "Continue Brew")
                    : AppLocalization.text("brew_again", fallback: "Brew Again")
            )

            let latest = brewHistoryItems.first
            Button {
                if let latest {
                    applySavedRecipe(latest, start: false)
                    activeDashboardDestination = .brewTimer
                } else if let profile = selectedGuideProfile {
                    applyGuideProfile(profile, start: false)
                    activeDashboardDestination = .brewTimer
                } else {
                    activeDashboardDestination = .brewTimer
                }
            } label: {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(alignment: .top, spacing: 12) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(latest?.title ?? currentBrewRecipeTitle)
                                .font(Font.custom("Georgia-Bold", size: isCompact ? 21 : 24))
                                .foregroundColor(primaryTextColor)
                                .lineLimit(2)
                                .minimumScaleFactor(0.82)

                            Text(dashboardBrewMetaLine(for: latest))
                                .font(Font.custom("AvenirNext-Regular", size: 13))
                                .foregroundColor(secondaryTextColor)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        Spacer(minLength: 0)

                        Image(systemName: "arrow.forward")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(TallaTheme.Colors.ink)
                            .frame(width: 36, height: 36)
                            .background(accentColor.opacity(0.10))
                            .clipShape(Circle())
                            .accessibilityHidden(true)
                    }

                    HStack(spacing: 8) {
                        dashboardPill("\(formattedRatioValue(latest?.coffeeGrams ?? validCoffeeAmount)) g")
                        dashboardPill("1:\(formattedRatioValue(latest?.ratio ?? validRatioValue))")
                        dashboardPill(AppLocalization.text("last_used_recently", fallback: "Last used recently"))
                    }
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(cardFillColor)
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(TallaTheme.Colors.ink.opacity(0.16), lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            }
            .buttonStyle(.plain)
        }
    }

    var dashboardSavedRecipesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            dashboardSectionTitle(AppLocalization.text("saved_recipes", fallback: "Saved Recipes"))

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    if brewHistoryItems.isEmpty {
                        ForEach(brewGuideProfiles) { profile in
                            savedDashboardProfileCard(profile)
                        }
                    } else {
                        ForEach(Array(brewHistoryItems.prefix(6).enumerated()), id: \.offset) { _, recipe in
                            savedDashboardRecipeCard(recipe)
                        }
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }

    var dashboardQuickToolsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            dashboardSectionTitle(AppLocalization.text("quick_tools", fallback: "Quick Tools"))

            LazyVGrid(columns: [GridItem(.adaptive(minimum: isCompact ? 138 : 168), spacing: 12)], spacing: 12) {
                quickToolButton(
                    title: AppLocalization.text("ratio_calculator", fallback: "Ratio Calculator"),
                    detail: AppLocalization.text("ratio_calculator_detail_short", fallback: "Dose and water"),
                    systemImage: "scalemass.fill",
                    destination: .ratioCalculator
                )
                quickToolButton(
                    title: AppLocalization.text("brew_timer", fallback: "Brew Timer"),
                    detail: AppLocalization.text("brew_timer_detail_short", fallback: "Guided pours"),
                    systemImage: "timer",
                    destination: .brewTimer
                )
                quickToolButton(
                    title: AppLocalization.text("coffee_journal", fallback: "Coffee Journal"),
                    detail: AppLocalization.text("coffee_journal_detail_short", fallback: "Taste notes"),
                    systemImage: "book.closed.fill",
                    destination: .coffeeJournal
                )
                quickToolButton(
                    title: AppLocalization.text("brew_coach", fallback: "Brew Coach"),
                    detail: AppLocalization.text("brew_coach_detail_short", fallback: "Tune the cup"),
                    systemImage: "brain.head.profile",
                    destination: .brewCoach
                )
            }
        }
    }

    var dashboardBrowseMethodsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            dashboardSectionTitle(AppLocalization.text("browse_methods", fallback: "Browse Methods"))

            LazyVGrid(columns: [GridItem(.adaptive(minimum: isCompact ? 138 : 166), spacing: 12)], spacing: 12) {
                methodFamilyButton(title: AppLocalization.text("pour_over", fallback: "Pour Over"), systemImage: "drop.fill", keywords: ["pour", "v60", "chemex", "filter"])
                methodFamilyButton(title: AppLocalization.text("immersion", fallback: "Immersion"), systemImage: "cylinder.split.1x2.fill", keywords: ["immersion", "press", "aeropress"])
                methodFamilyButton(title: AppLocalization.text("traditional", fallback: "Traditional"), systemImage: "flame.fill", keywords: ["traditional", "arabic", "dallah"])
                methodFamilyButton(title: AppLocalization.text("cold_brew", fallback: "Cold Brew"), systemImage: "snowflake", keywords: ["cold"])
                methodFamilyButton(title: AppLocalization.text("espresso", fallback: "Espresso"), systemImage: "cup.and.saucer.fill", keywords: ["espresso"])
            }
        }
    }

    func dashboardSectionTitle(_ title: String) -> some View {
        Text(title)
            .font(sectionTitleFont)
            .tracking(AppLocalization.letterSpacing(2.2))
            .textCase(.uppercase)
            .foregroundColor(TallaTheme.Colors.ink)
            .accessibilityAddTraits(.isHeader)
    }

    func dashboardPill(_ title: String) -> some View {
        Text(title)
            .font(Font.custom("AvenirNext-Bold", size: 10))
            .tracking(AppLocalization.letterSpacing(0.8))
            .textCase(.uppercase)
            .lineLimit(1)
            .minimumScaleFactor(0.74)
            .foregroundColor(primaryTextColor)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(accentColor.opacity(0.10))
            .clipShape(Capsule(style: .continuous))
    }

    func dashboardBrewMetaLine(for recipe: BrewRecipeRecord?) -> String {
        let method = selectedBrewModeMethod?.name ?? AppLocalization.text("filter", fallback: "Filter")
        let coffee = formattedRatioValue(recipe?.coffeeGrams ?? validCoffeeAmount)
        let ratio = formattedRatioValue(recipe?.ratio ?? validRatioValue)
        return "\(method) · \(coffee) g · 1:\(ratio)"
    }

    func savedDashboardRecipeCard(_ recipe: BrewRecipeRecord) -> some View {
        Button {
            applySavedRecipe(recipe, start: false)
            activeDashboardDestination = .brewTimer
        } label: {
            savedDashboardCardContent(
                title: recipe.title,
                brewer: selectedBrewModeMethod?.name ?? AppLocalization.text("filter", fallback: "Filter"),
                dose: "\(formattedRatioValue(recipe.coffeeGrams ?? validCoffeeAmount)) g",
                ratio: "1:\(formattedRatioValue(recipe.ratio ?? validRatioValue))",
                time: formattedTimerTime(brewModeTotalSeconds),
                rating: AppLocalization.text("saved", fallback: "Saved")
            )
        }
        .buttonStyle(.plain)
    }

    func savedDashboardProfileCard(_ profile: BrewGuideProfile) -> some View {
        Button {
            applyGuideProfile(profile, start: true)
        } label: {
            savedDashboardCardContent(
                title: profile.title,
                brewer: profile.methodKeywords.first?.capitalized ?? AppLocalization.text("filter", fallback: "Filter"),
                dose: "\(formattedRatioValue(profile.coffeeGrams)) g",
                ratio: "1:\(formattedRatioValue(profile.ratio))",
                time: profile.time,
                rating: "4.8"
            )
        }
        .buttonStyle(.plain)
    }

    func savedDashboardCardContent(title: String, brewer: String, dose: String, ratio: String, time: String, rating: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(Font.custom("Georgia-Bold", size: 18))
                .foregroundColor(primaryTextColor)
                .lineLimit(2)
                .minimumScaleFactor(0.82)

            Text(brewer)
                .font(Font.custom("AvenirNext-Regular", size: 12))
                .foregroundColor(secondaryTextColor)
                .lineLimit(1)

            VStack(alignment: .leading, spacing: 5) {
                Text("\(dose) · \(ratio)")
                Text("\(time) · ★ \(rating)")
            }
            .font(Font.custom("AvenirNext-Bold", size: 10))
            .tracking(AppLocalization.letterSpacing(0.8))
            .textCase(.uppercase)
            .foregroundColor(TallaTheme.Colors.ink)
            .lineLimit(1)
            .minimumScaleFactor(0.76)

            Spacer(minLength: 0)

            Text(AppLocalization.text("brew", fallback: "Brew"))
                .font(Font.custom("AvenirNext-Bold", size: 11))
                .tracking(AppLocalization.letterSpacing(1.2))
                .textCase(.uppercase)
                .foregroundColor(brewAccentForegroundColor)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(accentColor)
                .clipShape(Capsule(style: .continuous))
        }
        .padding(14)
        .frame(width: 178, height: 178, alignment: .leading)
        .background(cardFillColor)
        .overlay(
            RoundedRectangle(cornerRadius: TallaTheme.Page.cardRadius, style: .continuous)
                .stroke(TallaTheme.Colors.ink.opacity(0.16), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: TallaTheme.Page.cardRadius, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    func quickToolButton(title: String, detail: String, systemImage: String, destination: BrewingDashboardDestination) -> some View {
        Button {
            activeDashboardDestination = destination
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                Image(systemName: systemImage)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(TallaTheme.Colors.ink)
                    .frame(width: 34, height: 34)
                    .background(accentColor.opacity(0.10))
                    .clipShape(Circle())
                    .accessibilityHidden(true)

                Text(title)
                    .font(Font.custom("AvenirNext-Bold", size: 13))
                    .foregroundColor(primaryTextColor)
                    .lineLimit(2)
                    .minimumScaleFactor(0.82)

                Text(detail)
                    .font(Font.custom("AvenirNext-Regular", size: 12))
                    .foregroundColor(secondaryTextColor)
                    .lineLimit(2)
            }
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 128, alignment: .leading)
            .background(cardFillColor)
            .overlay(
                RoundedRectangle(cornerRadius: TallaTheme.Page.cardRadius, style: .continuous)
                    .stroke(TallaTheme.Colors.ink.opacity(0.15), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: TallaTheme.Page.cardRadius, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    func methodFamilyButton(title: String, systemImage: String, keywords: [String]) -> some View {
        Button {
            openMethodFamily(keywords: keywords, fallbackCategory: title)
        } label: {
            HStack(spacing: 10) {
                Image(systemName: systemImage)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(TallaTheme.Colors.ink)
                    .frame(width: 32, height: 32)
                    .background(accentColor.opacity(0.10))
                    .clipShape(Circle())
                    .accessibilityHidden(true)

                Text(title)
                    .font(Font.custom("AvenirNext-Bold", size: 13))
                    .foregroundColor(primaryTextColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)

                Spacer(minLength: 0)

                Image(systemName: "chevron.forward")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(tertiaryTextColor)
                    .accessibilityHidden(true)
            }
            .padding(13)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(cardFillColor)
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(TallaTheme.Colors.ink.opacity(0.14), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    func openMethodFamily(keywords: [String], fallbackCategory: String) {
        let method = displayedMethods.first { method in
            let source = ([method.name, method.summary, method.detail] + method.categories)
                .joined(separator: " ")
                .lowercased()
            return keywords.contains { source.contains($0) }
        }

        if let articleURL = method?.articleURL {
            openArticleAction(articleURL)
        } else if let category = brewingCategories.first(where: { $0.localizedCaseInsensitiveContains(fallbackCategory) || fallbackCategory.localizedCaseInsensitiveContains($0) }) {
            activeCategory = category
        }
    }

    func dashboardDestinationView(_ destination: BrewingDashboardDestination) -> some View {
        NavigationStack {
            Group {
                if destinationUsesOwnScrollView(destination) {
                    dashboardDestinationContent(destination)
                        .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    ScrollView {
                        dashboardDestinationContent(destination)
                            .frame(maxWidth: brewColumnMaxWidth, alignment: .leading)
                            .padding(.horizontal, isCompact ? 22 : 28)
                            .padding(.top, 18)
                            .padding(.bottom, 34)
                            .frame(maxWidth: .infinity, alignment: .center)
                    }
                    .scrollIndicators(.hidden)
                }
            }
            .id(destination == .brewTimer ? (isProGuidedControlsSelected ? "guided-pro" : "guided-simple") : destination.rawValue)
            .background(brewBackgroundColor.ignoresSafeArea())
            .tint(brewAccentColor)
            .navigationTitle(destinationTitle(destination))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        if destination == .coffeeLibrary && returnsToGuidedBrewFromCoffeeLibrary {
                            returnToGuidedBrewFromCoffeeLibrary()
                        } else {
                            activeDashboardDestination = nil
                        }
                    } label: {
                        Label(AppLocalization.text("done", fallback: "Done"), systemImage: "checkmark")
                    }
                    .font(Font.custom("AvenirNext-Bold", size: 13))
                    .foregroundColor(TallaTheme.Colors.ink)
                    .labelStyle(.iconOnly)
                    .frame(width: 40, height: 40)
                    .background(brewSurfaceColor, in: Circle())
                    .overlay(Circle().stroke(brewBorderColor, lineWidth: 1))
                }
            }
            .toolbar(.hidden, for: .tabBar)
        }
    }

    private func destinationUsesOwnScrollView(_ destination: BrewingDashboardDestination) -> Bool {
        switch destination {
        case .espressoWorkspace, .cuppingMode, .communityRecipes:
            return true
        default:
            return false
        }
    }

    @ViewBuilder
    private func dashboardDestinationContent(_ destination: BrewingDashboardDestination) -> some View {
        VStack(alignment: .leading, spacing: TallaTheme.Page.spacing) {
            switch destination {
            case .createRecipe:
                createBrewRecipeFlow(startsWithScan: false)
            case .scanCoffeeBag:
                createBrewRecipeFlow(startsWithScan: true)
            case .ratioCalculator:
                VStack(alignment: .leading, spacing: TallaTheme.Page.spacing) {
                    destinationHero(eyebrow: "BREW TOOL", title: AppLocalization.text("ratio_calculator", fallback: "Ratio Calculator"), detail: "Set a coffee-to-water ratio and see the exact water target.")
                    goldenRatioSection
                }
            case .brewTimer:
                if isProGuidedControlsSelected {
                    guidedBrewModeSection
                } else {
                    customerGuidedBrewModeSection
                }
            case .coffeeJournal:
                coffeeJournalSection
            case .coffeeLibrary:
                CoffeeLibraryView(brewCoffeeAction: { coffee in
                    brewRecipeName = coffee.productName
                    coffeeName = coffee.productName
                    selectedPurchasedCoffeeID = coffee.id
                    customerGuidedValidationMessage = nil
                    returnToGuidedBrewFromCoffeeLibrary()
                }, canReorderCoffee: { lot in
                    guard let productID = lot.productID, let variantID = lot.variantID else { return false }
                    return canReorderCoffee(productID, variantID)
                }, reorderCoffeeAction: { lot in
                    guard let productID = lot.productID else { return }
                    reorderCoffeeAction(productID, lot.variantID)
                })
            case .brewCoach:
                if let selectedGuideProfile {
                    VStack(alignment: .leading, spacing: TallaTheme.Page.spacing) {
                        destinationHero(eyebrow: "BREW GUIDANCE", title: AppLocalization.text("brew_coach", fallback: "Brew Coach"), detail: "Make one deliberate adjustment, then taste and compare the result.")
                        brewCoachCard(for: selectedGuideProfile)
                    }
                }
            case .espressoWorkspace:
                EspressoWorkspaceView(accent: brewAccentColor, background: brewBackgroundColor, surface: brewSurfaceColor, primary: brewPrimaryTextColor, secondary: brewSecondaryTextColor)
            case .cuppingMode:
                CuppingWorkspaceView(isSignedIn: isCustomerSignedIn, accent: brewAccentColor, background: brewBackgroundColor, surface: brewSurfaceColor, primary: brewPrimaryTextColor, secondary: brewSecondaryTextColor)
            case .communityRecipes:
                CommunityRecipesView(isSignedIn: isCustomerSignedIn, accent: brewAccentColor, background: brewBackgroundColor, surface: brewSurfaceColor, primary: brewPrimaryTextColor, secondary: brewSecondaryTextColor) { recipe in
                    brewRecipeName = recipe.title
                    if let coffeeGrams = recipe.coffeeGrams { ratioCoffeeInput = formattedRatioValue(coffeeGrams) }
                    if let ratio = recipe.ratio { ratioValueInput = formattedRatioValue(ratio) }
                    activeDashboardDestination = .brewTimer
                }
            case .privacyControls:
                PrivacyControlsView(accent: brewAccentColor, background: brewBackgroundColor, primary: brewPrimaryTextColor, secondary: brewSecondaryTextColor)
            }
        }
    }

    func returnToGuidedBrewFromCoffeeLibrary() {
        returnsToGuidedBrewFromCoffeeLibrary = false
        activeDashboardDestination = nil
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            activeDashboardDestination = .brewTimer
        }
    }

    func destinationTitle(_ destination: BrewingDashboardDestination) -> String {
        switch destination {
        case .createRecipe:
            return AppLocalization.text("create_recipe", fallback: "Create Recipe")
        case .scanCoffeeBag:
            return AppLocalization.text("scan_coffee_bag", fallback: "Scan Coffee Bag")
        case .ratioCalculator:
            return AppLocalization.text("ratio_calculator", fallback: "Ratio Calculator")
        case .brewTimer:
            return AppLocalization.text("brew_timer", fallback: "Brew Timer")
        case .coffeeJournal:
            return AppLocalization.text("coffee_journal", fallback: "Coffee Journal")
        case .coffeeLibrary:
            return AppLocalization.text("coffee_inventory", fallback: "Coffee Inventory")
        case .brewCoach:
            return AppLocalization.text("brew_coach", fallback: "Brew Coach")
        case .espressoWorkspace:
            return "Espresso Workspace"
        case .cuppingMode:
            return AppLocalization.text("cupping_mode", fallback: "Cupping Mode")
        case .communityRecipes:
            return AppLocalization.text("community_recipes", fallback: "Community Recipes")
        case .privacyControls:
            return AppLocalization.text("privacy_controls", fallback: "Privacy & Explanations")
        }
    }

}
