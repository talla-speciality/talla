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

func monotonicBrewTimerRemainingSeconds(endUptime: TimeInterval, nowUptime: TimeInterval) -> Int {
    max(Int(ceil(endUptime - nowUptime)), 0)
}

extension ContentView {
    var brewingView: some View {
        BrewingSectionView(
            isCompact: isCompact,
            isCustomerSignedIn: customerProfile != nil,
            coffeeMemoryEnabled: remoteAppSettings?.coffeeMemory?.enabled != false,
            roastDateOCREnabled: remoteAppSettings?.coffeeMemory?.roastDateOCR != false,
            brewingGuidesEnabled: remoteAppSettings?.appFeatures?.showBrewingGuides != false,
            communityRecipesEnabled: false,
            espressoWorkspaceEnabled: remoteAppSettings?.appFeatures?.showEspressoWorkspace != false,
            primaryTextColor: primaryTextColor,
            secondaryTextColor: secondaryTextColor,
            tertiaryTextColor: tertiaryTextColor,
            cardFillColor: cardFillColor,
            // Keep primary brew actions high-contrast in both appearances.
            accentColor: isLightAppearance ? TallaTheme.Page.action : TallaTheme.Colors.brandSoft,
            isOLEDAppearance: isOLEDAppearance,
            displayedMethods: displayedBrewingMethods,
            brewingCategories: brewingCategories,
            gridColumns: brewingGridColumns,
            isLoadingMethods: isLoadingBrewingMethods,
            methodsAreEmpty: brewingMethods.isEmpty,
            methodsError: brewingMethodsError,
            activeCategory: $activeBrewingCategory,
            ratioCoffeeInput: $ratioCoffeeInput,
            ratioValueInput: $ratioValueInput,
            brewRecipeName: $brewRecipeName,
            pendingCoffeeName: $pendingBrewingCoffeeName,
            pendingCoffeeID: $pendingBrewingCoffeeID,
            pendingCoffeeOrigin: $pendingBrewingCoffeeOrigin,
            pendingCoffeeNotes: $pendingBrewingCoffeeNotes,
            pendingRecommendedRecipe: $pendingRecommendedRecipe,
            activeDashboardDestination: $activeBrewingDashboardDestination,
            calculatedWaterAmount: calculatedWaterAmount,
            ratioCoffeeAmount: ratioCoffeeAmount,
            ratioValue: ratioValue,
            brewHistoryItems: brewAgainHistoryItems,
            pendingHomeRecipe: $pendingHomeBrewRecipe,
            titleFont: displayFont(size: 28),
            sectionTitleFont: labelFont(size: 11, weight: .bold),
            bodyFont: bodyFont(size: 13),
            labelFont: labelFont(size: 10, weight: .semibold),
            saveRecipeAction: { recipe in
                saveCurrentBrewRecipe(recipe)
            },
            openArticleAction: { url in
                articleSession = CheckoutSession(url: url)
            },
            canReorderCoffee: { productID, variantID in
                products.first(where: { $0.id == productID && $0.isAvailableForSale })?
                    .variants.contains(where: { ($0.id == variantID || $0.id.hasSuffix("/\(variantID)")) && $0.isAvailableForSale }) == true
            },
            reorderCoffeeAction: { productID, variantID in
                guard let product = products.first(where: { $0.id == productID && $0.isAvailableForSale }),
                      let variantID,
                      let variant = product.variants.first(where: { ($0.id == variantID || $0.id.hasSuffix("/\(variantID)")) && $0.isAvailableForSale }) else { return }
                selectedVariantIDs[product.id] = variant.id
                addToCart(product: product)
            },
            guidedBrewFinishedAction: { method, coffeeAmount, ratio, waterAmount, brewTime, purchasedCoffeeID, samples in
                recordCaffeineForCompletedBrew(
                    method: method,
                    coffeeAmount: coffeeAmount,
                    brewTime: brewTime,
                    purchasedCoffeeID: purchasedCoffeeID,
                    samples: samples
                )
                if let brewID = pendingBrewHealthID {
                    try? coffeeData.consumeCoffeeForBrew(
                        sessionID: brewID,
                        purchasedCoffeeID: purchasedCoffeeID,
                        grams: coffeeAmount
                    )
                }
            },
            guidedBrewCompletedAction: { method, coffeeAmount, ratio, waterAmount, brewTime, purchasedCoffeeID, samples, feedbackTags, feedbackNotes, recipe in
                pendingJournalRecipe = recipe
                prepareJournalEntryFromGuidedBrew(
                    method: method,
                    coffeeAmount: coffeeAmount,
                    ratio: ratio,
                    waterAmount: waterAmount,
                    brewTime: brewTime,
                    purchasedCoffeeID: purchasedCoffeeID,
                    samples: samples,
                    feedbackTags: feedbackTags,
                    feedbackNotes: feedbackNotes
                )
            },
            brewTimerSection: AnyView(brewTimerSection),
            coffeeJournalSection: AnyView(coffeeJournalSection),
            loadingView: AnyView(loadingSection)
        )
        .padding(.horizontal, TallaTheme.Page.inset)
        .padding(.vertical, TallaTheme.Page.spacing)
        .task { try? coffeeData.ensureDefaultProfiles() }
    }

    var brewTimerPresets: [(name: String, seconds: Int, symbol: String)] {
        [
            ("Pour Over", 210, "drop.fill"),
            ("French Press", 240, "cup.and.saucer.fill"),
            ("Arabic Coffee", 480, "flame.fill"),
            ("Cold Brew", 43_200, "snowflake")
        ]
    }

    var brewTimerSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "timer")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(isLightAppearance ? .white : .black)
                    .frame(width: 38, height: 38)
                    .background(isLightAppearance ? TallaTheme.Colors.accent : .white)
                    .clipShape(Circle())

                VStack(alignment: .leading, spacing: 5) {
                    Text(AppLocalization.text("brew_timer", fallback: "Brew Timer"))
                        .font(labelFont(size: 10, weight: .bold))
                        .tracking(AppLocalization.letterSpacing(2.2))
                        .textCase(.uppercase)
                        .foregroundColor(readableBrandGoldColor)

                    Text(AppLocalization.text("brew_timer_detail", fallback: "Time your brew."))
                        .font(bodyFont(size: 13))
                        .foregroundColor(secondaryTextColor)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            HStack(alignment: .center, spacing: 12) {
                Text(formattedTimerTime(brewTimerRemainingSeconds))
                    .font(displayFont(size: isCompact ? 42 : 52))
                    .monospacedDigit()
                    .foregroundColor(primaryTextColor)
                    .contentTransition(.numericText())

                Spacer(minLength: 0)

                Button {
                    resetBrewTimer()
                } label: {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(primaryTextColor)
                        .frame(width: 44, height: 44)
                        .background(cardFillColor)
                        .overlay(
                            Circle()
                                .stroke(TallaTheme.Colors.ink.opacity(0.18), lineWidth: 1)
                        )
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(AppLocalization.text("reset_timer", fallback: "Reset timer"))
            }

            Text(brewTimerCueText)
                .font(labelFont(size: 11, weight: .bold))
                .tracking(AppLocalization.letterSpacing(1.2))
                .textCase(.uppercase)
                .foregroundColor(readableBrandGoldColor)
                .lineLimit(2)
                .minimumScaleFactor(0.82)
                .contentTransition(.opacity)

            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule(style: .continuous)
                        .fill(TallaTheme.Colors.accent.opacity(isLightAppearance ? 0.12 : 0.10))

                    Capsule(style: .continuous)
                        .fill(TallaTheme.Colors.accent)
                        .frame(width: max(proxy.size.width * brewTimerFraction, isBrewTimerRunning ? 10 : 0))
                        .animation(.linear(duration: 0.2), value: brewTimerRemainingSeconds)
                }
            }
            .frame(height: 9)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 132), spacing: 8)], spacing: 8) {
                ForEach(brewTimerPresets, id: \.name) { preset in
                    brewTimerPresetButton(preset)
                }
            }

            HStack(spacing: 10) {
                Button {
                    if isBrewTimerRunning {
                        pauseBrewTimer()
                    } else {
                        startBrewTimer()
                    }
                } label: {
                    Label(brewTimerPrimaryActionTitle, systemImage: isBrewTimerRunning ? "pause.fill" : "play.fill")
                        .font(labelFont(size: 11, weight: .bold))
                        .foregroundColor(isLightAppearance ? .white : .black)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(isLightAppearance ? TallaTheme.Colors.accent : .white)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(18)
        .background(cardFillColor)
        .overlay(
            RoundedRectangle(cornerRadius: TallaTheme.Page.cardRadius, style: .continuous)
                .stroke(TallaTheme.Colors.ink.opacity(isLightAppearance ? 0.16 : 0.08), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: TallaTheme.Page.cardRadius, style: .continuous))
        .accessibilityIdentifier("brewing.coffeeJournal")
    }

    var coffeeJournalSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text(AppLocalization.text("coffee_journal", fallback: "Coffee Journal"))
                    .font(TallaTheme.Page.heading)
                    .foregroundColor(primaryTextColor)
                Text(AppLocalization.text("coffee_journal_page_detail", fallback: "Review tasting notes and save the cups worth repeating."))
                    .font(TallaTheme.Fonts.body)
                    .foregroundColor(secondaryTextColor)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "book.pages.fill")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(readableBrandGoldColor)
                    .frame(width: 38, height: 38)
                    .background(TallaTheme.Colors.accent.opacity(isLightAppearance ? 0.12 : 0.16))
                    .clipShape(Circle())

                VStack(alignment: .leading, spacing: 5) {
                    Text(AppLocalization.text("coffee_journal", fallback: "Coffee Journal"))
                        .font(labelFont(size: 10, weight: .bold))
                        .tracking(AppLocalization.letterSpacing(2.2))
                        .textCase(.uppercase)
                        .foregroundColor(readableBrandGoldColor)

                    Text(AppLocalization.text("coffee_journal_detail", fallback: "Save what worked: method, rating, and a note for your next cup."))
                        .font(bodyFont(size: 13))
                        .foregroundColor(secondaryTextColor)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            TextField(AppLocalization.text("journal_title", fallback: "Coffee or recipe name"), text: $journalTitleInput)
                .textFieldStyle(.talla)
                .textInputAutocapitalization(.words)
                .font(bodyFont(size: 14))
                .foregroundColor(primaryTextColor)
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .overlay(alignment: .bottom) {
                    Divider().overlay(primaryTextColor.opacity(0.14))
                }

            TextField(AppLocalization.text("method", fallback: "Method"), text: $journalMethodInput)
                .textFieldStyle(.talla)
                .textInputAutocapitalization(.words)
                .font(bodyFont(size: 14))
                .foregroundColor(primaryTextColor)
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .overlay(alignment: .bottom) {
                    Divider().overlay(primaryTextColor.opacity(0.14))
                }

            if !coffeeData.inventory().isEmpty {
                Picker("Coffee bag", selection: $selectedJournalCoffeeID) {
                    Text("Do not deduct a bag").tag(nil as UUID?)
                    ForEach(coffeeData.inventory().filter { $0.remainingQuantityGrams > 0 }) { coffee in
                        Text("\(coffee.productName) · \(coffee.remainingQuantityGrams, specifier: "%.0f") g")
                            .tag(Optional(coffee.id))
                    }
                }
                .pickerStyle(.menu)
                .accessibilityIdentifier("journal.coffee-bag")
            }

            if let journalBrewDetailLine {
                Text(journalBrewDetailLine)
                    .font(labelFont(size: 10, weight: .bold))
                    .tracking(AppLocalization.letterSpacing(1.1))
                    .textCase(.uppercase)
                    .foregroundColor(readableBrandGoldColor)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(TallaTheme.Colors.accent.opacity(isLightAppearance ? 0.10 : 0.16))
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }

            HStack(spacing: 8) {
                ForEach(1...5, id: \.self) { rating in
                    Button {
                        journalRating = rating
                        delightFeedbackTrigger += 1
                    } label: {
                        Image(systemName: rating <= journalRating ? "star.fill" : "star")
                            .font(.system(size: 24, weight: .semibold))
                            .foregroundColor(readableBrandGoldColor)
                            .frame(width: 36, height: 36)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(rating) \(AppLocalization.text("stars", fallback: "stars"))")
                }

                Spacer(minLength: 0)
            }

            TextField(AppLocalization.text("tasting_notes", fallback: "Tasting notes"), text: $journalNotesInput, axis: .vertical)
                .textFieldStyle(.talla)
                .lineLimit(2...4)
                .textInputAutocapitalization(.sentences)
                .font(bodyFont(size: 14))
                .foregroundColor(primaryTextColor)
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .overlay(alignment: .bottom) {
                    Divider().overlay(primaryTextColor.opacity(0.14))
                }

            Button {
                saveCoffeeJournalEntry()
            } label: {
                Text(AppLocalization.text("save_journal_entry", fallback: "Save Journal Entry"))
                    .font(labelFont(size: 11, weight: .bold))
                    .tracking(AppLocalization.letterSpacing(1.8))
                    .textCase(.uppercase)
                    .foregroundColor(isLightAppearance ? .white : .black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(isLightAppearance ? TallaTheme.Colors.accent : .white)
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)

            if !brewJournalEntries.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    Text(AppLocalization.text("recent_notes", fallback: "Recent Notes"))
                        .font(labelFont(size: 10, weight: .bold))
                        .tracking(AppLocalization.letterSpacing(1.8))
                        .textCase(.uppercase)
                        .foregroundColor(readableBrandGoldColor)

                    ForEach(brewJournalEntries.prefix(3)) { entry in
                        HStack(alignment: .top, spacing: 12) {
                            VStack(alignment: .leading, spacing: 5) {
                                Text(entry.title)
                                    .font(titleFont(size: 17))
                                    .foregroundColor(primaryTextColor)

                                Text("\(entry.method) • \(entry.rating)/5")
                                    .font(labelFont(size: 10, weight: .bold))
                                    .tracking(AppLocalization.letterSpacing(1.2))
                                    .textCase(.uppercase)
                                    .foregroundColor(readableBrandGoldColor)

                                if let detail = brewJournalDetailLine(for: entry) {
                                    Text(detail)
                                        .font(labelFont(size: 9, weight: .bold))
                                        .tracking(AppLocalization.letterSpacing(0.9))
                                        .textCase(.uppercase)
                                        .foregroundColor(tertiaryTextColor)
                                        .fixedSize(horizontal: false, vertical: true)
                                }

                                if !entry.notes.isEmpty {
                                    Text(entry.notes)
                                        .font(bodyFont(size: 13))
                                        .foregroundColor(secondaryTextColor)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }

                            Spacer(minLength: 0)

                            Button {
                                deleteCoffeeJournalEntry(entry)
                            } label: {
                                Image(systemName: "trash")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundColor(primaryTextColor)
                                    .frame(width: 32, height: 32)
                                    .background(cardFillColor)
                                    .clipShape(Circle())
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(14)
                        .background(elevatedSurfaceColor)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                }
            }
        }
        .padding(18)
        .background(cardFillColor)
        .overlay(
            RoundedRectangle(cornerRadius: TallaTheme.Page.cardRadius, style: .continuous)
                .stroke(TallaTheme.Colors.ink.opacity(isLightAppearance ? 0.16 : 0.08), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: TallaTheme.Page.cardRadius, style: .continuous))
    }

    func brewTimerPresetButton(_ preset: (name: String, seconds: Int, symbol: String)) -> some View {
        let isSelected = selectedBrewTimerName == preset.name

        return Button {
            cancelBrewTimerCompletionNotification()
            brewTimerRunID = UUID()
            selectedBrewTimerName = preset.name
            selectedBrewTimerSeconds = preset.seconds
            brewTimerRemainingSeconds = preset.seconds
            isBrewTimerRunning = false
            brewTimerEndDate = nil
            brewTimerEndUptime = nil
            journalMethodInput = preset.name
        } label: {
            Label(preset.name, systemImage: preset.symbol)
                .font(labelFont(size: 10, weight: .bold))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .foregroundColor(isSelected ? .white : primaryTextColor)
                .padding(.horizontal, 10)
                .padding(.vertical, 9)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(isSelected ? TallaTheme.Colors.accent : elevatedSurfaceColor)
                .clipShape(Capsule(style: .continuous))
        }
        .buttonStyle(.plain)
    }

    func persistBrewRecipes(_ recipes: [BrewRecipe]) {
        let activeRecipes = recipes.filter { !deletedBrewRecipeIDs.contains($0.id.uuidString.lowercased()) }
        guard let data = try? JSONEncoder().encode(activeRecipes),
              let objects = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else {
            return
        }
        try? coffeeData.replaceLegacyRecords(entityType: "recipe", objects: objects)
    }

    var brewTimerFraction: Double {
        guard selectedBrewTimerSeconds > 0 else { return 0 }
        return min(max(Double(brewTimerRemainingSeconds) / Double(selectedBrewTimerSeconds), 0), 1)
    }

    var brewTimerElapsedSeconds: Int {
        max(selectedBrewTimerSeconds - brewTimerRemainingSeconds, 0)
    }

    var brewTimerPrimaryActionTitle: String {
        if isBrewTimerRunning {
            return AppLocalization.text("pause", fallback: "Pause")
        }

        if brewTimerRemainingSeconds == selectedBrewTimerSeconds {
            return AppLocalization.text("start", fallback: "Start")
        }

        if brewTimerRemainingSeconds == 0 {
            return AppLocalization.text("brew_again", fallback: "Brew Again")
        }

        return AppLocalization.text("resume", fallback: "Resume")
    }

    var brewTimerCueText: String {
        let elapsed = brewTimerElapsedSeconds
        let method = selectedBrewTimerName.lowercased()

        if brewTimerRemainingSeconds == 0 {
            return AppLocalization.text("brew_ready_message", fallback: "Your brew is ready. Enjoy it slowly.")
        }

        if method.contains("cold") {
            if elapsed < 60 {
                return AppLocalization.text("cold_timer_cue_saturate", fallback: "Saturate the grounds")
            }
            if elapsed < 43_000 {
                return AppLocalization.text("cold_timer_cue_steep", fallback: "Steep slowly")
            }
            return AppLocalization.text("cold_timer_cue_filter", fallback: "Filter and serve chilled")
        }

        if method.contains("arabic") {
            if elapsed < 90 {
                return AppLocalization.text("arabic_timer_cue_heat", fallback: "Heat the water")
            }
            if elapsed < 180 {
                return AppLocalization.text("arabic_timer_cue_add", fallback: "Add coffee and spices")
            }
            if elapsed < 360 {
                return AppLocalization.text("arabic_timer_cue_simmer", fallback: "Simmer gently")
            }
            return AppLocalization.text("arabic_timer_cue_settle", fallback: "Let it settle")
        }

        if method.contains("press") {
            if elapsed < 30 {
                return AppLocalization.text("press_timer_cue_pour", fallback: "Pour and saturate")
            }
            if elapsed < 210 {
                return AppLocalization.text("press_timer_cue_steep", fallback: "Let it steep")
            }
            return AppLocalization.text("press_timer_cue_plunge", fallback: "Press slowly")
        }

        if elapsed < 30 {
            return AppLocalization.text("pour_timer_cue_bloom", fallback: "Blooming")
        }
        if elapsed < 45 {
            return AppLocalization.text("pour_timer_cue_bloom_done", fallback: "Bloom complete")
        }
        if elapsed < 90 {
            return AppLocalization.text("pour_timer_cue_second_pour", fallback: "Begin second pour")
        }
        if elapsed < 165 {
            return AppLocalization.text("pour_timer_cue_drawdown", fallback: "Drawdown should start now")
        }
        return AppLocalization.text("pour_timer_cue_finish", fallback: "Let it finish")
    }

    func tickBrewTimer() {
        guard isBrewTimerRunning else { return }
        guard let brewTimerEndUptime else { return }
        brewTimerRemainingSeconds = monotonicBrewTimerRemainingSeconds(
            endUptime: brewTimerEndUptime,
            nowUptime: ProcessInfo.processInfo.systemUptime
        )

        if brewTimerRemainingSeconds == 0 {
            isBrewTimerRunning = false
            self.brewTimerEndDate = nil
            self.brewTimerEndUptime = nil
            delightFeedbackTrigger += 1
            showToast(message: AppLocalization.text("brew_timer_done", fallback: "Brew timer done"))
        }
    }

    func startBrewTimer() {
        if brewTimerRemainingSeconds == 0 {
            cancelBrewTimerCompletionNotification()
            brewTimerRemainingSeconds = selectedBrewTimerSeconds
        }

        let runID = UUID()
        brewTimerRunID = runID
        isBrewTimerRunning = true
        brewTimerEndDate = Date().addingTimeInterval(TimeInterval(brewTimerRemainingSeconds))
        brewTimerEndUptime = ProcessInfo.processInfo.systemUptime + TimeInterval(brewTimerRemainingSeconds)
        delightFeedbackTrigger += 1

#if canImport(UserNotifications)
        let notificationTitle = AppLocalization.text("brew_timer_notification_title", fallback: "Brew complete")
        let notificationBody = AppLocalization.text("brew_timer_notification_body", fallback: "Your coffee is ready for the next step.")
        Task {
            await BrewTimerNotificationService.scheduleCompletion(
                runID: runID,
                after: brewTimerRemainingSeconds,
                title: notificationTitle,
                body: notificationBody
            )
            guard isBrewTimerRunning, brewTimerRunID == runID else {
                BrewTimerNotificationService.cancelCompletion(runID: runID)
                return
            }
        }
#endif

        Task { @MainActor in
            while isBrewTimerRunning && brewTimerRunID == runID && brewTimerRemainingSeconds > 0 {
                try? await Task.sleep(for: .seconds(1))
                guard isBrewTimerRunning, brewTimerRunID == runID else { return }
                tickBrewTimer()
            }
        }
    }

    func pauseBrewTimer() {
        synchronizeBrewTimerWithClock()
        cancelBrewTimerCompletionNotification()
        brewTimerRunID = UUID()
        isBrewTimerRunning = false
        brewTimerEndDate = nil
        brewTimerEndUptime = nil
    }

    func synchronizeBrewTimerWithClock() {
        guard isBrewTimerRunning, brewTimerEndUptime != nil else { return }
        tickBrewTimer()
    }

    func resetBrewTimer() {
        cancelBrewTimerCompletionNotification()
        brewTimerRunID = UUID()
        brewTimerRemainingSeconds = selectedBrewTimerSeconds
        isBrewTimerRunning = false
        brewTimerEndDate = nil
        brewTimerEndUptime = nil
    }

    func cancelBrewTimerCompletionNotification() {
#if canImport(UserNotifications)
        BrewTimerNotificationService.cancelCompletion(runID: brewTimerRunID)
#endif
    }

    func formattedTimerTime(_ seconds: Int) -> String {
        let hours = seconds / 3_600
        let minutes = (seconds % 3_600) / 60
        let remainingSeconds = seconds % 60

        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, remainingSeconds)
        }

        return String(format: "%d:%02d", minutes, remainingSeconds)
    }

    func persistCoffeeJournalEntries(_ entries: [BrewJournalEntry]) {
        guard let data = try? JSONEncoder().encode(entries),
              let objects = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else {
            return
        }
        try? coffeeData.replaceLegacyRecords(entityType: "brewSession", objects: objects)
    }

    @MainActor
    func synchronizeCustomerLibrary() async {
        guard let email = customerProfile?.email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(),
              !email.isEmpty else { return }

        let migratedEmails = Set(customerLibraryMigratedEmails.split(separator: ",").map(String.init))
        do {
            try coffeeData.associateLocalStorage(with: email)
            for object in coffeeData.legacyObjects(entityType: "recipe") {
                guard let rawID = object["id"] as? String, deletedBrewRecipeIDs.contains(rawID.lowercased()),
                      let id = UUID(uuidString: rawID) else { continue }
                try coffeeData.tombstone(entityType: "recipe", id: id)
            }
            let library: CustomerLibraryPayload
            if migratedEmails.contains(email) || (!customerLibraryCacheOwnerEmail.isEmpty && customerLibraryCacheOwnerEmail != email) {
                library = try await AccountService.fetchCustomerLibrary()
            } else {
                library = try await AccountService.mergeCustomerLibrary(
                    favorites: Array(favoriteProductIDs),
                    recentlyViewed: recentlyViewedProductIDs,
                    brewJournal: brewJournalEntries
                )
                customerLibraryMigratedEmails = (migratedEmails.union([email])).sorted().joined(separator: ",")
            }
            applyCustomerLibrary(library)
            let token = savedCustomerAccessToken.trimmingCharacters(in: .whitespacesAndNewlines)
            let baseURL = (Bundle.main.object(forInfoDictionaryKey: "BackendBaseURL") as? String).flatMap(URL.init(string:))
            if !token.isEmpty, let baseURL {
                try await coffeeData.synchronize(ownerID: email, bearerToken: token, baseURL: baseURL)
                mergeSyncedSavedCarts()
                restoreSyncedActiveCart()
            }
        } catch {
            // Keep the local cache available while offline and retry on the next activation.
        }
    }

    @MainActor
    func mergeSyncedSavedCarts() {
        let remote: [SavedCart] = coffeeData.records(SavedCart.self, entity: "savedCart")
        guard !remote.isEmpty else { return }
        var merged = Dictionary(uniqueKeysWithValues: savedCarts.map { ($0.id, $0) })
        remote.forEach { merged[$0.id] = $0 }
        persistSavedCarts(merged.values.sorted { $0.createdAt > $1.createdAt })
    }

    @MainActor
    func applyCustomerLibrary(_ library: CustomerLibraryPayload) {
        savedFavoriteProductIDs = Array(Set(library.favorites)).sorted().joined(separator: ",")
        savedRecentlyViewedProductIDs = Array(library.recentlyViewed.prefix(20)).joined(separator: ",")
        for entry in library.brewJournal where !brewJournalEntries.contains(where: { $0.id == entry.id })
            && !coffeeData.isDeleted(entityType: "brewSession", id: entry.id) {
            if let data = try? JSONEncoder().encode(entry), let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                try? coffeeData.saveEnvelope(entityType: "brewSession", id: entry.id, jsonObject: object)
            }
        }
        try? coffeeData.commitPendingCoffeeChanges()
        customerLibraryCacheOwnerEmail = customerProfile?.email.lowercased() ?? customerLibraryCacheOwnerEmail
    }

    func saveCoffeeJournalEntry() {
        let title = journalTitleInput.trimmingCharacters(in: .whitespacesAndNewlines)
        let method = journalMethodInput.trimmingCharacters(in: .whitespacesAndNewlines)
        let notes = journalNotesInput.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !title.isEmpty || !notes.isEmpty else {
            showToast(message: AppLocalization.text("journal_needs_note", fallback: "Add a coffee name or note first"))
            return
        }

        let entry = BrewJournalEntry(
            id: pendingBrewHealthID ?? UUID(),
            title: title.isEmpty ? defaultBrewRecipeName() : title,
            method: method.isEmpty ? selectedBrewTimerName : method,
            coffeeGrams: journalCoffeeGrams,
            ratio: journalRatio,
            waterGrams: journalWaterGrams,
            brewTimeSeconds: journalBrewTimeSeconds,
            rating: journalRating,
            notes: notes,
            createdAt: ISO8601DateFormatter().string(from: Date()),
            recipe: pendingJournalRecipe
        )

        persistCoffeeJournalEntries([entry] + brewJournalEntries)
        pendingJournalRecipe = nil
        try? coffeeData.recordCompletedBrew(
            id: pendingBrewHealthID ?? entry.id,
            title: entry.title,
            method: entry.method,
            coffeeGrams: entry.coffeeGrams,
            waterGrams: entry.waterGrams,
            durationSeconds: entry.brewTimeSeconds,
            rating: entry.rating,
            notes: entry.notes,
            feedbackTags: pendingBrewFeedbackTags,
            purchasedCoffeeID: selectedJournalCoffeeID,
            ownerID: customerProfile?.email.lowercased(),
            samples: pendingBrewSamples
        )
        if let coffeeID = selectedJournalCoffeeID,
           let coffee = coffeeData.inventory().first(where: { $0.id == coffeeID }) {
            Task { await CoffeeReorderNotificationService.scheduleIfLow(coffee: coffee, doseGrams: max(entry.coffeeGrams ?? 18, 1)) }
        }
        var brewTelemetry: [String: String] = [
            "method": entry.method,
            "rating": String(entry.rating)
        ]
        if let duration = entry.brewTimeSeconds {
            brewTelemetry["duration_seconds"] = String(duration)
        }
        TallaTelemetry.shared.track("brew_completed", properties: brewTelemetry)
        TallaTelemetry.shared.track("brew_rated", properties: ["rating": String(entry.rating)])
        if !UserDefaults.standard.bool(forKey: "talla.metrics.firstBrewRecorded.v1") {
            UserDefaults.standard.set(true, forKey: "talla.metrics.firstBrewRecorded.v1")
            let seconds = TallaTelemetry.shared.secondsSinceInstall
            TallaTelemetry.shared.track("first_brew_completed", properties: ["time_since_install_seconds": String(seconds), "within_ten_minutes": String(seconds <= 600)])
        }
        if UserDefaults.standard.bool(forKey: "talla.metrics.purchaseCompleted.v1") && !UserDefaults.standard.bool(forKey: "talla.metrics.firstBrewAfterPurchase.v1") {
            UserDefaults.standard.set(true, forKey: "talla.metrics.firstBrewAfterPurchase.v1")
            TallaTelemetry.shared.track("purchase_to_first_brew_completed")
        }
        if customerProfile != nil {
            let brewedCoffeeName = selectedJournalCoffeeID
                .flatMap { coffeeID in coffeeData.inventory().first(where: { coffee in coffee.id == coffeeID })?.productName }
                ?? entry.title
            let brewedFeedbackTags = pendingBrewFeedbackTags
            Task {
                _ = try? await AccountService.saveBrewJournal(entry)
                await loadLoyaltyAccount()
                if entry.rating >= 4 || entry.rating <= 2 {
                    let reaction = entry.rating >= 4 ? "loved" : "not-for-me"
                    _ = try? await AccountService.saveTasteMemory(
                        email: customerProfile?.email ?? "",
                        orderID: "brew-\(entry.id.uuidString.lowercased())",
                        productName: brewedCoffeeName,
                        reaction: reaction,
                        tags: brewedFeedbackTags
                    )
                }
            }
            if let communityRecipeID = UserDefaults.standard.string(forKey: "community.activeRecipeID"), !communityRecipeID.isEmpty {
                Task {
                    _ = try? await AccountService.recordCommunityRecipeBrew(id: communityRecipeID, successful: entry.rating >= 4)
                    UserDefaults.standard.removeObject(forKey: "community.activeRecipeID")
                }
            }
        }
        UserDefaults.standard.removeObject(forKey: "community.activeRecipeID")
        journalTitleInput = ""
        pendingBrewHealthID = nil
        selectedJournalCoffeeID = nil
        pendingBrewFeedbackTags = []
        journalNotesInput = ""
        clearJournalBrewDetails()
        showToast(message: AppLocalization.text("journal_saved_toast", fallback: "Coffee note saved"))
    }

    func recordCaffeineForCompletedBrew(
        method: BrewingMethod?,
        coffeeAmount: Double,
        brewTime: Int,
        purchasedCoffeeID: UUID?,
        samples: [CoffeeSampleInput]
    ) {
        let brewID = UUID()
        pendingBrewHealthID = brewID
        let methodName = method?.name ?? selectedBrewTimerName
        guard let caffeineMilligrams = TallaCaffeineEstimator.estimate(
            milligramsForDoseGrams: coffeeAmount,
            method: methodName
        ) else { return }

        Task { @MainActor in
            await TallaHealthKitService.shared.saveEstimatedCaffeine(
                forBrewID: brewID,
                milligrams: caffeineMilligrams,
                date: .now,
                title: methodName
            )
        }
    }

    func prepareJournalEntryFromGuidedBrew(method: BrewingMethod?, coffeeAmount: Double, ratio: Double, waterAmount: Double, brewTime: Int, purchasedCoffeeID: UUID?, samples: [CoffeeSampleInput], feedbackTags: [String] = [], feedbackNotes: String = "") {
        let methodName = method?.name ?? (activeBrewingCategory == "All" ? selectedBrewTimerName : activeBrewingCategory)
        let recipeName = methodName.isEmpty ? defaultBrewRecipeName() : methodName

        journalTitleInput = recipeName
        journalMethodInput = methodName
        journalCoffeeGrams = coffeeAmount
        journalRatio = ratio
        journalWaterGrams = waterAmount
        journalBrewTimeSeconds = brewTime
        selectedJournalCoffeeID = purchasedCoffeeID
        pendingBrewSamples = samples
        pendingBrewFeedbackTags = feedbackTags
        journalNotesInput = feedbackNotes
        brewRecipeName = recipeName
        showToast(message: AppLocalization.text("guided_brew_journal_ready", fallback: "Journal entry prepared"))
    }

    var journalBrewDetailLine: String? {
        guard let coffeeGrams = journalCoffeeGrams,
              let ratio = journalRatio,
              let waterGrams = journalWaterGrams,
              let brewTimeSeconds = journalBrewTimeSeconds else {
            return nil
        }

        return brewJournalDetailLine(
            coffeeGrams: coffeeGrams,
            ratio: ratio,
            waterGrams: waterGrams,
            brewTimeSeconds: brewTimeSeconds
        )
    }

    func brewJournalDetailLine(for entry: BrewJournalEntry) -> String? {
        guard let coffeeGrams = entry.coffeeGrams,
              let ratio = entry.ratio,
              let waterGrams = entry.waterGrams,
              let brewTimeSeconds = entry.brewTimeSeconds else {
            return nil
        }

        return brewJournalDetailLine(
            coffeeGrams: coffeeGrams,
            ratio: ratio,
            waterGrams: waterGrams,
            brewTimeSeconds: brewTimeSeconds
        )
    }

    func brewJournalDetailLine(coffeeGrams: Double, ratio: Double, waterGrams: Double, brewTimeSeconds: Int) -> String {
        [
            "\(formattedRatioValue(coffeeGrams)) g coffee",
            "1:\(formattedRatioValue(ratio))",
            "\(formattedRatioValue(waterGrams)) g water",
            formattedTimerTime(brewTimeSeconds)
        ].joined(separator: " - ")
    }

    func clearJournalBrewDetails() {
        journalCoffeeGrams = nil
        journalRatio = nil
        journalWaterGrams = nil
        journalBrewTimeSeconds = nil
        pendingBrewSamples = []
    }

    func deleteCoffeeJournalEntry(_ entry: BrewJournalEntry) {
        persistCoffeeJournalEntries(brewJournalEntries.filter { $0.id != entry.id })
        if customerProfile != nil {
            Task { _ = try? await AccountService.deleteBrewJournal(id: entry.id) }
        }
        showToast(message: AppLocalization.text("journal_deleted_toast", fallback: "Coffee note deleted"))
    }

    func saveCurrentBrewRecipe(_ record: BrewRecipeRecord) {
        guard let coffeeGrams = record.coffeeGrams,
              let ratio = record.ratio,
              coffeeGrams > 0,
              ratio > 0 else {
            showToast(message: AppLocalization.text("enter_valid_brew_recipe", fallback: "Enter a valid brew recipe first"))
            return
        }

        var record = record
        if deletedBrewRecipeIDs.contains(record.id.uuidString.lowercased()) || coffeeData.isDeleted(entityType: "recipe", id: record.id) {
            record.id = UUID()
        }
        let trimmedName = record.title.trimmingCharacters(in: .whitespacesAndNewlines)
        let recipe = BrewRecipe(
            id: record.id,
            coffeeID: record.coffeeID,
            name: trimmedName.isEmpty ? defaultBrewRecipeName() : trimmedName,
            coffeeGrams: coffeeGrams,
            ratio: ratio,
            waterGrams: record.totalWaterGrams ?? coffeeGrams * ratio,
            category: activeBrewingCategory == "All" ? "Custom Brew" : activeBrewingCategory,
            createdAt: ISO8601DateFormatter().string(from: Date()),
            brewingWaterGrams: record.brewingWaterGrams,
            iceGrams: record.iceGrams,
            methodID: record.methodID,
            brewerID: record.brewerID,
            brewMode: record.brewMode,
            bloomRatio: record.bloomRatio,
            pourCount: record.pourCount,
            grind: record.grind,
            temperatureC: record.temperatureC,
            controlMode: record.controlMode,
            process: record.process,
            roast: record.roast,
            grinder: record.grinder,
            grinderID: record.grinderID,
            waterProfileID: record.waterProfileID,
            temperaturePresetID: record.temperaturePresetID,
            filter: record.filter,
            altitudeMeters: record.altitudeMeters,
            tastingNotes: record.tastingNotes,
            targetTimeRange: record.targetTimeRange,
            temperatureReason: record.temperatureReason,
            expectedCup: record.expectedCup,
            approach: record.approach,
            steps: record.steps
        )

        if let data = try? JSONEncoder().encode(recipe),
           let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           coffeeData.containsRecipe(matching: object) {
            showToast(message: AppLocalization.text("recipe_already_saved", fallback: "This recipe is already saved"))
            return
        }
        persistBrewRecipes([recipe] + brewRecipes.filter { $0.id != recipe.id })
        showToast(message: AppLocalization.text("brew_recipe_saved_toast", fallback: "Brew recipe saved"))
    }

    func applyBrewRecipe(_ recipe: BrewRecipe) {
        pendingHomeBrewRecipe = recipe.brewRecord
        openBrewing()
    }

    func editBrewRecipe(_ recipe: BrewRecipe) {
        editingBrewRecipe = recipe
    }

    func deleteBrewRecipe(_ recipe: BrewRecipe) {
        var deletedIDs = deletedBrewRecipeIDs
        deletedIDs.insert(recipe.id.uuidString.lowercased())
        deletedBrewRecipeIDsPayload = deletedIDs.sorted().joined(separator: ",")
        persistBrewRecipes(brewRecipes.filter { $0.id != recipe.id })
        showToast(message: AppLocalization.text("brew_recipe_deleted_toast", fallback: "Brew recipe deleted"))
    }

    func defaultBrewRecipeName() -> String {
        let category = activeBrewingCategory == "All" ? "House Ratio" : activeBrewingCategory
        return "\(category) \(formattedRatioValue(ratioCoffeeAmount))g"
    }

}
