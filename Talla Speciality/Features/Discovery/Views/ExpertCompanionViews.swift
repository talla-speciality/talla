import SwiftUI

struct CuppingEntry: Codable, Identifiable, Hashable {
    var id = UUID()
    var name = ""
    var aroma = 3
    var acidity = 3
    var sweetness = 3
    var body = 3
    var clarity = 3
    var notes = ""
    var createdAt = Date()
}

struct CommunityRecipeEntry: Codable, Identifiable, Hashable {
    enum ModerationStatus: String, Codable { case pending, approved, rejected }
    var id = UUID().uuidString
    var title: String
    var method: String
    var detail: String
    var author: String
    var coffee: String? = nil
    var brewer: String? = nil
    var grinder: String? = nil
    var tasteGoal: String? = nil
    var coffeeGrams: Double? = nil
    var ratio: Double? = nil
    var successfulBrews: Int? = nil
    var totalBrews: Int? = nil
    var beginnerFriendly: Bool? = nil
    var roaster: String? = nil
    var barista: String? = nil
    var status: ModerationStatus = .pending
    var createdAt = Date()
    var canEdit = true
}

struct CuppingWorkspaceView: View {
    let isSignedIn: Bool
    let accent: Color
    let background: Color
    let surface: Color
    let primary: Color
    let secondary: Color
    @State private var entries: [CuppingEntry] = []
    @State private var name = ""
    @State private var notes = ""
    @State private var eventTitle = ""
    @State private var eventDate = Date().addingTimeInterval(86_400)
    @State private var showEventForm = false
    private let key = "talla.cupping.entries.v1"

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: TallaTheme.Page.spacing) {
                VStack(alignment: .leading, spacing: 6) {
                    Label(AppLocalization.text("cupping_mode", fallback: "CUPPING MODE"), systemImage: "wineglass")
                        .font(TallaTheme.Fonts.eyebrow).tracking(1.6).foregroundStyle(accent)
                    Text(AppLocalization.text("cupping_title", fallback: "Calibrate your palate"))
                        .font(TallaTheme.Page.heading)
                        .foregroundStyle(primary)
                    Text(AppLocalization.text("cupping_short_detail", fallback: "Score samples side by side."))
                        .font(TallaTheme.Fonts.body)
                        .foregroundStyle(secondary)
                }

                VStack(alignment: .leading, spacing: 12) {
                    Text(AppLocalization.text("cupping_new_sample", fallback: "New sample"))
                        .font(TallaTheme.Page.sectionHeading)
                        .foregroundStyle(primary)
                    TextField(AppLocalization.text("cupping_sample_name", fallback: "Coffee or sample name"), text: $name)
                        .textFieldStyle(.talla)
                        .padding(.vertical, 8)
                        .overlay(alignment: .bottom) { Divider().overlay(primary.opacity(0.14)) }
                    cuppingSlider("Aroma", value: $draftAroma)
                    cuppingSlider("Acidity", value: $draftAcidity)
                    cuppingSlider("Sweetness", value: $draftSweetness)
                    cuppingSlider("Body", value: $draftBody)
                    cuppingSlider("Clarity", value: $draftClarity)
                    TextField(AppLocalization.text("cupping_notes", fallback: "Sensory notes"), text: $notes, axis: .vertical)
                        .textFieldStyle(.talla)
                        .lineLimit(3...6)
                        .padding(.vertical, 8)
                        .overlay(alignment: .bottom) { Divider().overlay(primary.opacity(0.14)) }
                    Button {
                        let entry = CuppingEntry(name: name.isEmpty ? "Sample \(entries.count + 1)" : name, aroma: draftAroma, acidity: draftAcidity, sweetness: draftSweetness, body: draftBody, clarity: draftClarity, notes: notes)
                        entries.insert(entry, at: 0); save(); name = ""; notes = ""
                        if isSignedIn { Task { _ = try? await AccountService.saveCuppingEntry(entry) } }
                    } label: { Label(AppLocalization.text("save_cupping_sample", fallback: "Save sample"), systemImage: "plus.circle.fill").frame(maxWidth: .infinity).padding(12) }
                        .buttonStyle(.tallaPrimary).tint(accent)
                }
                .padding(TallaTheme.Page.inset)
                .tallaCard(cornerRadius: TallaTheme.Page.cardRadius)

                if entries.count >= 2 {
                    comparisonCard
                }
                if !entries.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(AppLocalization.text("cupping_history", fallback: "Cupping history")).font(.headline).foregroundStyle(primary)
                        ForEach(entries) { entry in
                            HStack { VStack(alignment: .leading) { Text(entry.name).font(.subheadline.weight(.semibold)).foregroundStyle(primary); Text(entry.notes.isEmpty ? "No notes" : entry.notes).font(.caption).foregroundStyle(secondary) }; Spacer(); Text("\(average(entry)) / 5").font(.headline.monospacedDigit()).foregroundStyle(accent) }
                                .padding(12).background(surface).clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                    }
                }

                Button { showEventForm = true } label: { Label(AppLocalization.text("cupping_event", fallback: "Plan a cupping event"), systemImage: "calendar.badge.plus") }
                    .buttonStyle(.tallaSecondary).tint(accent)
            }
            .padding(TallaTheme.Page.inset)
        }
        .background(background.ignoresSafeArea())
        .tint(accent)
        .navigationTitle(AppLocalization.text("cupping_mode", fallback: "Cupping"))
        .onAppear { load() }
        .sheet(isPresented: $showEventForm) {
            NavigationStack { Form { TextField("Event name", text: $eventTitle); DatePicker("Date", selection: $eventDate, in: Date()...) }.navigationTitle("Cupping event").toolbar { ToolbarItem(placement: .confirmationAction) { Button { showEventForm = false } label: { Label("Save", systemImage: "checkmark") } } } }
        }
    }

    @State private var draftAroma = 3
    @State private var draftAcidity = 3
    @State private var draftSweetness = 3
    @State private var draftBody = 3
    @State private var draftClarity = 3

    private func cuppingSlider(_ title: String, value: Binding<Int>) -> some View {
        HStack(spacing: 10) {
            Text(title)
                .frame(width: 94, alignment: .leading)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .layoutPriority(1)
                .foregroundStyle(primary)
            Slider(value: Binding(get: { Double(value.wrappedValue) }, set: { value.wrappedValue = Int($0.rounded()) }), in: 1...5, step: 1)
                .tint(accent)
            Text("\(value.wrappedValue)")
                .monospacedDigit()
                .foregroundStyle(secondary)
        }
    }
    private var comparisonCard: some View { VStack(alignment: .leading, spacing: 10) { Text(AppLocalization.text("cupping_comparison", fallback: "Comparison")).font(.headline).foregroundStyle(primary); ForEach(entries.prefix(2)) { entry in Text("\(entry.name) · \(average(entry))/5").font(.caption).foregroundStyle(secondary) } }.padding(16).background(accent.opacity(0.12)).clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous)) }
    private func average(_ entry: CuppingEntry) -> String { String(format: "%.1f", Double(entry.aroma + entry.acidity + entry.sweetness + entry.body + entry.clarity) / 5) }
    private func load() {
        if let data = UserDefaults.standard.data(forKey: key), let decoded = try? JSONDecoder().decode([CuppingEntry].self, from: data) { entries = decoded }
        guard isSignedIn else { return }
        Task {
            if let remote = try? await AccountService.fetchCuppingEntries() {
                await MainActor.run { entries = remote; save() }
            }
        }
    }
    private func save() { UserDefaults.standard.set(try? JSONEncoder().encode(entries), forKey: key) }
}

struct CommunityRecipesView: View {
    let isSignedIn: Bool
    let accent: Color
    let background: Color
    let surface: Color
    let primary: Color
    let secondary: Color
    let onImportRecipe: (CommunityRecipeEntry) -> Void
    @State private var recipes: [CommunityRecipeEntry] = []
    @State private var title = ""
    @State private var method = ""
    @State private var detail = ""
    @State private var coffee = ""
    @State private var brewer = ""
    @State private var grinder = ""
    @State private var tasteGoal = "balanced"
    @State private var coffeeGrams = "20"
    @State private var ratio = "16"
    @State private var successfulBrews = "0"
    @State private var totalBrews = "0"
    @State private var beginnerFriendly = false
    @State private var roaster = ""
    @State private var barista = ""
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var editingRecipe: CommunityRecipeEntry?
    @State private var isShareFormExpanded = false
    @State private var coffeeFilter = ""
    @State private var brewerFilter = "All"
    @State private var grinderFilter = "All"
    @State private var tasteGoalFilter = "All"
    @State private var sortMode = "Reliable"
    @AppStorage("community.activeRecipeID") private var activeRecipeID = ""
    @AppStorage("privacy.community.sharing.optOut") private var communitySharingOptOut = false
    private let key = "talla.community.recipes.v1"

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("COMMUNITY RECIPES")
                        .font(TallaTheme.Fonts.eyebrow)
                        .tracking(1.8)
                        .foregroundStyle(accent)
                    Text("Community recipes")
                        .font(TallaTheme.Page.heading)
                        .foregroundStyle(primary)
                    Text("Find reliable recipes for your coffee and setup.")
                        .font(TallaTheme.Fonts.body)
                        .foregroundStyle(secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                discoveryControls

                if isShareFormExpanded {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("Share a recipe").font(.headline).foregroundStyle(primary)
                            Spacer()
                            Button("Close") { isShareFormExpanded = false }
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(accent)
                        }
                        TextField("Title", text: $title)
                        TextField("Method", text: $method)
                        TextField("Coffee / bean", text: $coffee)
                        TextField("Brewer (V60, AeroPress…)", text: $brewer)
                        TextField("Grinder", text: $grinder)
                        TextField("Roaster (optional)", text: $roaster)
                        TextField("Barista / author profile (optional)", text: $barista)
                        HStack { TextField("Dose g", text: $coffeeGrams).keyboardType(.decimalPad); TextField("Ratio", text: $ratio).keyboardType(.decimalPad) }
                        TextField("Successful brews", text: $successfulBrews).keyboardType(.numberPad)
                        TextField("Total brews", text: $totalBrews).keyboardType(.numberPad)
                        Toggle("Best for beginners", isOn: $beginnerFriendly).tint(accent)
                        TextField("Recipe and notes", text: $detail, axis: .vertical).lineLimit(3...7)
                        Button(communitySharingOptOut ? "Community sharing is off" : "Submit for review") {
                            submit()
                            isShareFormExpanded = false
                        }
                            .buttonStyle(.tallaPrimary).tint(accent)
                            .disabled(communitySharingOptOut || title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || detail.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        if let errorMessage { Text(errorMessage).font(.footnote).foregroundStyle(TallaTheme.Colors.destructive) }
                    }
                    .textFieldStyle(.talla)
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(surface)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                } else {
                    Button { isShareFormExpanded = true } label: {
                        Label("Share a recipe", systemImage: "square.and.pencil")
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .buttonStyle(.tallaSecondary).tint(accent)
                }

                recipeSection("Recipes that work", filteredRecipes.filter { $0.status == .approved }, showStatus: false)
                recipeSection("Your submissions", recipes.filter { $0.status != .approved }, showStatus: true)
        }
        .textFieldStyle(.talla)
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        }.background(background.ignoresSafeArea()).navigationTitle("Community recipes").onAppear { load() }
        .sheet(item: $editingRecipe) { recipe in
            NavigationStack { CommunityRecipeEditorView(recipe: recipe, accent: accent, background: background, primary: primary, secondary: secondary) { updated in
                if let index = recipes.firstIndex(where: { $0.id == updated.id }) { recipes[index] = updated; persistLocal() }
            } }
        }
    }
    private var filteredRecipes: [CommunityRecipeEntry] {
        let filtered = recipes.filter { recipe in
            let coffeeMatches = coffeeFilter.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || [recipe.coffee, recipe.roaster, recipe.title].compactMap { $0 }.joined(separator: " ").localizedCaseInsensitiveContains(coffeeFilter)
            let brewerMatches = brewerFilter == "All" || recipe.brewer == brewerFilter
            let grinderMatches = grinderFilter == "All" || recipe.grinder == grinderFilter
            let goalMatches = tasteGoalFilter == "All" || recipe.tasteGoal == tasteGoalFilter
            return coffeeMatches && brewerMatches && grinderMatches && goalMatches
        }
        return filtered.sorted { lhs, rhs in
            if sortMode == "Beginner" { return (lhs.beginnerFriendly ?? false) && !(rhs.beginnerFriendly ?? false) }
            if sortMode == "Bean" {
                let query = coffeeFilter.trimmingCharacters(in: .whitespacesAndNewlines)
                let leftMatches = !query.isEmpty && (lhs.coffee ?? "").localizedCaseInsensitiveContains(query)
                let rightMatches = !query.isEmpty && (rhs.coffee ?? "").localizedCaseInsensitiveContains(query)
                if leftMatches != rightMatches { return leftMatches }
            }
            let left = reliability(for: lhs); let right = reliability(for: rhs)
            return left == right ? (lhs.totalBrews ?? 0) > (rhs.totalBrews ?? 0) : left > right
        }
    }
    private func reliability(for recipe: CommunityRecipeEntry) -> Double { guard let total = recipe.totalBrews, total > 0 else { return 0 }; return Double(recipe.successfulBrews ?? 0) / Double(total) }
    private var discoveryControls: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Find your next brew").font(.headline).foregroundStyle(primary)
            TextField("Search bean or roaster", text: $coffeeFilter)
                .textFieldStyle(.plain)
                .padding(.vertical, 8)
                .overlay(alignment: .bottom) { Divider().overlay(primary.opacity(0.14)) }

            // Keep each menu on its own row. Three menu pickers in a compact
            // horizontal stack wrap their labels and collide with the sort
            // control on smaller iPhones.
            VStack(spacing: 6) {
                recipeFilterRow("Brew method", selection: $brewerFilter) {
                    Text("All brewers").tag("All")
                    ForEach(Array(Set(recipes.compactMap(\.brewer))).sorted(), id: \.self) { Text($0).tag($0) }
                }
                recipeFilterRow("Grinder", selection: $grinderFilter) {
                    Text("All grinders").tag("All")
                    ForEach(Array(Set(recipes.compactMap(\.grinder))).sorted(), id: \.self) { Text($0).tag($0) }
                }
                recipeFilterRow("Taste", selection: $tasteGoalFilter) {
                    Text("Any taste").tag("All")
                    ForEach(["bright", "sweet", "balanced", "rich"], id: \.self) { Text($0.capitalized).tag($0) }
                }
            }

            Picker("Sort", selection: $sortMode) {
                Text("Reliable").tag("Reliable")
                Text("Beginners").tag("Beginner")
                Text("This bean").tag("Bean")
            }
            .pickerStyle(.segmented)
            .frame(maxWidth: .infinity)
        }.padding(14).background(surface).clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func recipeFilterRow<Content: View>(_ title: String, selection: Binding<String>, @ViewBuilder content: () -> Content) -> some View {
        HStack(spacing: 8) {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
            Picker(title, selection: selection, content: content)
                .pickerStyle(.menu)
                .font(.subheadline.weight(.medium))
                .tint(primary)
        }
        .frame(minHeight: 36)
        .padding(.horizontal, 10)
        .background(primary.opacity(0.045), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
    private func recipeRow(_ recipe: CommunityRecipeEntry, showStatus: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) { HStack { VStack(alignment: .leading) { Text(recipe.title).font(.headline); Text("\(recipe.method) · \(recipe.coffee ?? "Coffee not specified")").font(.caption).foregroundStyle(secondary); if let roaster = recipe.roaster, !roaster.isEmpty { Text("From \(roaster) · \(recipe.barista ?? recipe.author)").font(.caption2).foregroundStyle(secondary) } }; Spacer(); Text(reliability(for: recipe) > 0 ? "\(Int(reliability(for: recipe) * 100))% reliable" : "New").font(.caption.weight(.semibold)).foregroundStyle(accent) }; Text(recipe.detail).font(.caption).foregroundStyle(secondary).lineLimit(2); HStack { if recipe.beginnerFriendly == true { Label("Beginner friendly", systemImage: "graduationcap") }; if let total = recipe.totalBrews, total > 0 { Label("\(recipe.successfulBrews ?? 0)/\(total) successful brews", systemImage: "checkmark.seal") }; Spacer(); Button("Brew this") { activeRecipeID = recipe.id; onImportRecipe(recipe) }.buttonStyle(.tallaPrimary).tint(accent); if showStatus { Text(recipe.status.rawValue.capitalized).font(.caption.weight(.semibold)).foregroundStyle(accent) }; if recipe.canEdit { Button("Edit") { editingRecipe = recipe }.buttonStyle(.tallaSecondary).tint(accent) } }.font(.caption) }
    }
    @ViewBuilder private func recipeSection(_ title: String, _ recipes: [CommunityRecipeEntry], showStatus: Bool) -> some View {
        if !recipes.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text(title).font(.headline).foregroundStyle(primary)
                ForEach(recipes) { recipe in recipeRow(recipe, showStatus: showStatus).padding(12).frame(maxWidth: .infinity, alignment: .leading).background(surface).clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous)) }
            }
        }
    }
    private func submit() {
        let local = CommunityRecipeEntry(title: title, method: method, detail: detail, author: "You", coffee: coffee, brewer: brewer, grinder: grinder, tasteGoal: tasteGoal, coffeeGrams: Double(coffeeGrams), ratio: Double(ratio), successfulBrews: Int(successfulBrews), totalBrews: Int(totalBrews), beginnerFriendly: beginnerFriendly, roaster: roaster, barista: barista)
        recipes.insert(local, at: 0); persistLocal(); title = ""; method = ""; detail = ""
        guard isSignedIn else { return }
        isLoading = true
        Task {
            do {
                _ = try await AccountService.submitCommunityRecipe(title: local.title, method: local.method, detail: local.detail, coffee: local.coffee ?? "", brewer: local.brewer ?? "", grinder: local.grinder ?? "", tasteGoal: local.tasteGoal ?? "", coffeeGrams: local.coffeeGrams, ratio: local.ratio, successfulBrews: local.successfulBrews ?? 0, totalBrews: local.totalBrews ?? 0, beginnerFriendly: local.beginnerFriendly ?? false, roaster: local.roaster ?? "", barista: local.barista ?? "")
                await loadFromServer()
            } catch { await MainActor.run { errorMessage = "Saved offline; it will sync when the community service is available." } }
            await MainActor.run { isLoading = false }
        }
    }
    private func load() {
        if let data = UserDefaults.standard.data(forKey: key), let decoded = try? JSONDecoder().decode([CommunityRecipeEntry].self, from: data) { recipes = decoded }
        guard isSignedIn else { return }
        Task { await loadFromServer() }
    }
    private func loadFromServer() async {
        do {
            let remote = try await AccountService.fetchCommunityRecipes()
            let mapped = remote.map { CommunityRecipeEntry(id: $0.id, title: $0.title, method: $0.method, detail: $0.detail, author: $0.author, coffee: $0.coffee, brewer: $0.brewer, grinder: $0.grinder, tasteGoal: $0.tasteGoal, coffeeGrams: $0.coffeeGrams, ratio: $0.ratio, successfulBrews: $0.successfulBrews, totalBrews: $0.totalBrews, beginnerFriendly: $0.beginnerFriendly, roaster: $0.roaster, barista: $0.barista, status: CommunityRecipeEntry.ModerationStatus(rawValue: $0.status) ?? .pending, canEdit: $0.canEdit ?? false) }
            await MainActor.run { recipes = mapped; persistLocal() }
        } catch { }
    }
    private func persistLocal() { UserDefaults.standard.set(try? JSONEncoder().encode(recipes), forKey: key) }
}

private struct CommunityRecipeEditorView: View {
    let recipe: CommunityRecipeEntry
    let accent: Color
    let background: Color
    let primary: Color
    let secondary: Color
    let onSaved: (CommunityRecipeEntry) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var title: String
    @State private var method: String
    @State private var detail: String
    @State private var coffee: String
    @State private var brewer: String
    @State private var grinder: String
    @State private var tasteGoal: String
    @State private var coffeeGrams: String
    @State private var ratio: String
    @State private var successfulBrews: String
    @State private var totalBrews: String
    @State private var beginnerFriendly: Bool
    @State private var roaster: String
    @State private var barista: String
    @State private var saving = false
    @State private var errorMessage: String?

    init(recipe: CommunityRecipeEntry, accent: Color, background: Color, primary: Color, secondary: Color, onSaved: @escaping (CommunityRecipeEntry) -> Void) {
        self.recipe = recipe; self.accent = accent; self.background = background; self.primary = primary; self.secondary = secondary; self.onSaved = onSaved
        _title = State(initialValue: recipe.title); _method = State(initialValue: recipe.method); _detail = State(initialValue: recipe.detail)
        _coffee = State(initialValue: recipe.coffee ?? ""); _brewer = State(initialValue: recipe.brewer ?? ""); _grinder = State(initialValue: recipe.grinder ?? ""); _tasteGoal = State(initialValue: recipe.tasteGoal ?? "balanced")
        _coffeeGrams = State(initialValue: recipe.coffeeGrams.map { String($0) } ?? "20")
        _ratio = State(initialValue: recipe.ratio.map { String($0) } ?? "16")
        _successfulBrews = State(initialValue: String(recipe.successfulBrews ?? 0)); _totalBrews = State(initialValue: String(recipe.totalBrews ?? 0)); _beginnerFriendly = State(initialValue: recipe.beginnerFriendly ?? false)
        _roaster = State(initialValue: recipe.roaster ?? ""); _barista = State(initialValue: recipe.barista ?? "")
    }

    var body: some View {
        Form {
            Section("Recipe") { TextField("Title", text: $title); TextField("Method", text: $method); TextField("Coffee / bean", text: $coffee); TextField("Brewer", text: $brewer); TextField("Grinder", text: $grinder); TextField("Taste goal", text: $tasteGoal); TextField("Dose g", text: $coffeeGrams); TextField("Ratio", text: $ratio); TextField("Successful brews", text: $successfulBrews); TextField("Total brews", text: $totalBrews); Toggle("Best for beginners", isOn: $beginnerFriendly); TextField("Roaster", text: $roaster); TextField("Barista / author", text: $barista); TextField("Recipe and notes", text: $detail, axis: .vertical).lineLimit(4...10) }
            if let errorMessage { Text(errorMessage).foregroundStyle(TallaTheme.Colors.destructive) }
            Section { Button(saving ? "Saving…" : "Save changes") { save() }.disabled(saving || title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || detail.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) }
            Section { Text("Editing sends the recipe back for review before it appears publicly again.").font(.footnote).foregroundStyle(secondary) }
        }
        .textFieldStyle(.talla)
        .scrollContentBackground(.hidden)
        .background(background)
        .navigationTitle("Edit recipe")
        .toolbar { ToolbarItem(placement: .cancellationAction) { Button { dismiss() } label: { Label("Cancel", systemImage: "xmark") } } }
    }

    private func save() {
        saving = true; errorMessage = nil
        Task {
            do {
                let updated = try await AccountService.updateCommunityRecipe(id: recipe.id, title: title.trimmingCharacters(in: .whitespacesAndNewlines), method: method.trimmingCharacters(in: .whitespacesAndNewlines), detail: detail.trimmingCharacters(in: .whitespacesAndNewlines), coffee: coffee, brewer: brewer, grinder: grinder, tasteGoal: tasteGoal, coffeeGrams: Double(coffeeGrams), ratio: Double(ratio), successfulBrews: Int(successfulBrews) ?? 0, totalBrews: Int(totalBrews) ?? 0, beginnerFriendly: beginnerFriendly, roaster: roaster, barista: barista)
                let entry = CommunityRecipeEntry(id: updated.id, title: updated.title, method: updated.method, detail: updated.detail, author: updated.author, coffee: updated.coffee, brewer: updated.brewer, grinder: updated.grinder, tasteGoal: updated.tasteGoal, coffeeGrams: updated.coffeeGrams, ratio: updated.ratio, successfulBrews: updated.successfulBrews, totalBrews: updated.totalBrews, beginnerFriendly: updated.beginnerFriendly, roaster: updated.roaster, barista: updated.barista, status: CommunityRecipeEntry.ModerationStatus(rawValue: updated.status) ?? .pending, canEdit: updated.canEdit ?? true)
                await MainActor.run { onSaved(entry); dismiss() }
            } catch {
                await MainActor.run {
                    errorMessage = "Could not save changes. Please try again."
                    saving = false
                }
            }
        }
    }
}

struct PrivacyControlsView: View {
    let accent: Color
    let background: Color
    let primary: Color
    let secondary: Color
    @AppStorage("privacy.analytics.optOut") private var analyticsOptOut = false
    @AppStorage("privacy.personalization.optOut") private var personalizationOptOut = false
    @AppStorage("privacy.community.sharing.optOut") private var communitySharingOptOut = false

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 6) {
                Text("PRIVACY")
                    .font(TallaTheme.Fonts.eyebrow)
                    .tracking(1.8)
                    .foregroundStyle(accent)
                Text("Privacy & explanations")
                    .font(TallaTheme.Page.heading)
                    .foregroundStyle(primary)
            }

            privacySection("Controls") {
                Toggle("Anonymous product analytics", isOn: Binding(get: { !analyticsOptOut }, set: { analyticsOptOut = !$0 })).tint(accent)
                Toggle("Use taste profile for recommendations", isOn: Binding(get: { !personalizationOptOut }, set: { personalizationOptOut = !$0 })).tint(accent)
                Toggle("Allow community recipe sharing", isOn: Binding(get: { !communitySharingOptOut }, set: { communitySharingOptOut = !$0 })).tint(accent)
            }

            privacySection("How recommendations work") {
                Text("Talla ranks available products using your saved taste preferences, favorites, recent orders, coffee library matches, and availability. Turning off personalization removes taste-profile weighting from new recommendations.")
                    .foregroundStyle(secondary)
            }

            privacySection("Your data") {
                Text("Brew sessions, cupping notes, and taste preferences remain local unless you are signed in and choose to sync them.")
                    .foregroundStyle(secondary)
                Button("Delete local expert data", role: .destructive) {
                    UserDefaults.standard.removeObject(forKey: "talla.cupping.entries.v1")
                    UserDefaults.standard.removeObject(forKey: "talla.community.recipes.v1")
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.bottom, 12)
        .background(background)
        .navigationTitle("Privacy & explanations")
    }

    @ViewBuilder
    private func privacySection<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.headline)
                .foregroundStyle(primary)
            VStack(alignment: .leading, spacing: 12, content: content)
                .padding(TallaTheme.Page.inset)
                .frame(maxWidth: .infinity, alignment: .leading)
                .tallaCard(cornerRadius: TallaTheme.Page.cardRadius)
        }
    }
}
