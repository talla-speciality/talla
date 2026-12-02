import SwiftUI
import Combine
#if canImport(WatchKit)
import WatchKit
#endif
#if canImport(WatchConnectivity)
import WatchConnectivity
#endif

private func watchText(_ english: String, arabic: String) -> String {
    guard Locale.current.language.languageCode?.identifier == "ar" else { return english }
    return ["Talla", "تالا", "تالة", "طلا", "طلّة"].reduce(arabic) { text, spelling in
        text.replacingOccurrences(of: spelling, with: "تله")
    }
}

struct WatchBrewStep: Identifiable, Equatable {
    let id: Int
    let time: Int
    let title: String
    let detail: String
    let waterTarget: Int?
}

struct WatchBrewRecipe {
    var methodName = "Solo Dripper"
    var coffeeAmount = 20
    var ratio = 16
    var totalWater = 320
    var totalSeconds = 210
    var grind = "Medium-fine"
    var temperature = "93 °C"
    var syncedSteps: [WatchBrewStep]?

    var steps: [WatchBrewStep] {
        if let syncedSteps { return syncedSteps }
        return [
            WatchBrewStep(
                id: 0,
                time: 0,
                title: watchText("Prepare your bed", arabic: "جهّز سطح القهوة"),
                detail: watchText("Level the coffee, start the timer, and get ready to bloom.", arabic: "سوِّ سطح القهوة، ابدأ المؤقت، واستعد للتفتح."),
                waterTarget: nil
            ),
            WatchBrewStep(
                id: 1,
                time: 10,
                title: watchText("Pour to 60 g", arabic: "اسكب حتى 60 غ"),
                detail: watchText("Bloom evenly and let the coffee open.", arabic: "بلّل القهوة بالتساوي واتركها تتفتح."),
                waterTarget: 60
            ),
            WatchBrewStep(
                id: 2,
                time: 45,
                title: watchText("Continue to 180 g", arabic: "تابع حتى 180 غ"),
                detail: watchText("Pour slowly from the centre outward.", arabic: "اسكب ببطء من الوسط إلى الخارج."),
                waterTarget: 180
            ),
            WatchBrewStep(
                id: 3,
                time: 90,
                title: watchText("Finish at 320 g", arabic: "أنهِ عند 320 غ"),
                detail: watchText("Keep the stream steady and avoid the paper edge.", arabic: "حافظ على تدفق ثابت وتجنب حافة الورق."),
                waterTarget: 320
            ),
            WatchBrewStep(
                id: 4,
                time: 150,
                title: watchText("Drawdown", arabic: "التصفية"),
                detail: watchText("Let the bed drain flat and clean.", arabic: "اترك سطح القهوة يصفّي بشكل متساوٍ ونظيف."),
                waterTarget: 320
            ),
            WatchBrewStep(
                id: 5,
                time: 210,
                title: watchText("Brew ready", arabic: "التحضير جاهز"),
                detail: watchText("Your brew is ready. Enjoy it slowly.", arabic: "قهوتك جاهزة. استمتع بها على مهل."),
                waterTarget: 320
            )
        ]
    }
}

struct WatchEspressoState: Equatable {
    var elapsed = 0
    var weight = 0.0
    var ratio = 0.0
    var flow = 0.0
    var targetYield = 36.0
    var isRunning = false
}

struct TallaWatchSnapshot {
    var email: String = ""
    var points: Int = 0
    var tier: String = "Bronze"
    var nextReward: String = watchText("Open Talla on iPhone to check rewards", arabic: "افتح Talla على iPhone لعرض المكافآت")
    var memberID: String = ""
    var favoriteCount: Int = 0
    var recentCount: Int = 0
    var savedCartCount: Int = 0
    var lastUpdated: Date?

    var isSignedIn: Bool {
        !email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var displayEmail: String {
        guard isSignedIn else { return watchText("Connect Talla", arabic: "اربط Talla") }
        return email
    }

    var progressTarget: Int {
        max(((points / 50) + 1) * 50, 50)
    }

    var progressValue: Double {
        min(Double(points % 50) / 50, 1)
    }

    var beansToNextReward: Int {
        let remainder = points % 50
        return remainder == 0 && points > 0 ? 0 : 50 - remainder
    }
}

@MainActor
final class TallaWatchStore: NSObject, ObservableObject {
    @Published var snapshot = TallaWatchSnapshot()
    @Published var selectedRecipe = WatchBrewRecipe()
    @Published var espressoState = WatchEspressoState()
    @Published var statusText = watchText("Open Talla on your iPhone and sign in to sync.", arabic: "افتح Talla على iPhone وسجّل الدخول للمزامنة.")
    @Published var isSyncing = false
    @Published var lastActionText = watchText("Ready", arabic: "جاهز")

#if canImport(WatchConnectivity)
    private var session: WCSession? {
        WCSession.isSupported() ? WCSession.default : nil
    }
#endif

    override init() {
        super.init()
        activate()
    }

    var canReachPhone: Bool {
#if canImport(WatchConnectivity)
        session?.isReachable == true
#else
        false
#endif
    }

    func activate() {
#if canImport(WatchConnectivity)
        guard let session else { return }
        session.delegate = self
        session.activate()
#endif
    }

    func refresh() {
#if canImport(WatchConnectivity)
        guard let session else {
            statusText = watchText("Watch sync is unavailable.", arabic: "مزامنة الساعة غير متاحة.")
            return
        }

        isSyncing = true
        lastActionText = watchText("Syncing", arabic: "جارٍ المزامنة")

        guard session.isReachable else {
            isSyncing = false
            statusText = watchText("Open Talla on your iPhone and sign in to sync.", arabic: "افتح Talla على iPhone وسجّل الدخول للمزامنة.")
            lastActionText = watchText("Connect Talla", arabic: "اربط Talla")
            return
        }

        session.sendMessage(["request": "snapshot"], replyHandler: { [weak self] reply in
            Task { @MainActor in
                self?.apply(reply)
                self?.isSyncing = false
                self?.statusText = watchText("Synced from iPhone.", arabic: "تمت المزامنة من iPhone.")
                self?.lastActionText = watchText("Synced", arabic: "تمت المزامنة")
            }
        }, errorHandler: { [weak self] _ in
            Task { @MainActor in
                self?.isSyncing = false
                self?.statusText = watchText("Could not reach iPhone.", arabic: "تعذر الاتصال بـ iPhone.")
                self?.lastActionText = watchText("Sync failed", arabic: "فشلت المزامنة")
            }
        })
#else
        statusText = watchText("Watch sync is unavailable.", arabic: "مزامنة الساعة غير متاحة.")
#endif
    }

    func openOnPhone(_ destination: String) {
#if canImport(WatchConnectivity)
        guard let session, session.isReachable else {
            statusText = watchText("Open Talla on your iPhone and sign in to sync.", arabic: "افتح Talla على iPhone وسجّل الدخول للمزامنة.")
            lastActionText = watchText("Connect Talla", arabic: "اربط Talla")
            return
        }

        lastActionText = watchText("Opening", arabic: "جارٍ الفتح")
        session.sendMessage(["open": destination], replyHandler: { [weak self] reply in
            Task { @MainActor in
                self?.apply(reply)
                self?.statusText = watchText("Sent to iPhone.", arabic: "تم الإرسال إلى iPhone.")
                self?.lastActionText = watchText("Sent", arabic: "تم الإرسال")
            }
        }, errorHandler: { [weak self] _ in
            Task { @MainActor in
                self?.statusText = watchText("Could not open iPhone app.", arabic: "تعذر فتح التطبيق على iPhone.")
                self?.lastActionText = watchText("Failed", arabic: "فشل")
            }
        })
#else
        statusText = watchText("Watch sync is unavailable.", arabic: "مزامنة الساعة غير متاحة.")
#endif
    }

    func sendBrewActivity(
        action: String,
        recipe: WatchBrewRecipe,
        elapsedSeconds: Int,
        currentStep: WatchBrewStep,
        nextStep: WatchBrewStep?,
        currentWaterGrams: Int,
        isPaused: Bool
    ) {
#if canImport(WatchConnectivity)
        guard let session, session.isReachable else {
            statusText = watchText("Open Talla on iPhone to show this brew as a Live Activity.", arabic: "افتح Talla على iPhone لعرض التحضير كنشاط مباشر.")
            lastActionText = watchText("Live Activity waiting", arabic: "بانتظار النشاط المباشر")
            return
        }

        let payload: [String: Any] = [
            "brewActivity": action,
            "methodName": recipe.methodName,
            "coffeeGrams": Double(recipe.coffeeAmount),
            "ratio": Double(recipe.ratio),
            "totalWaterGrams": Double(recipe.totalWater),
            "totalSeconds": recipe.totalSeconds,
            "elapsedSeconds": elapsedSeconds,
            "currentStep": currentStep.title,
            "nextStep": nextStep?.title ?? watchText("Your brew is ready. Enjoy it slowly.", arabic: "قهوتك جاهزة. استمتع بها على مهل."),
            "currentWaterGrams": Double(currentWaterGrams),
            "isPaused": isPaused,
            "stepTimes": recipe.steps.map(\.time),
            "stepTitles": recipe.steps.map(\.title),
            "stepWaterTargets": recipe.steps.map { Double($0.waterTarget ?? -1) }
        ]

        session.sendMessage(payload, replyHandler: { [weak self] reply in
            Task { @MainActor in
                self?.apply(reply)
                if let status = reply["brewActivityStatus"] as? String {
                    self?.statusText = status == "started" || status == "updated"
                        ? watchText("Brew Live Activity is running on iPhone.", arabic: "نشاط التحضير المباشر يعمل على iPhone.")
                        : watchText("Brew Live Activity status: \(status).", arabic: "حالة نشاط التحضير المباشر: \(status).")
                    self?.lastActionText = watchText("Live Activity", arabic: "نشاط مباشر")
                }
            }
        }, errorHandler: { [weak self] _ in
            Task { @MainActor in
                self?.statusText = watchText("Open Talla on iPhone to show this brew as a Live Activity.", arabic: "افتح Talla على iPhone لعرض التحضير كنشاط مباشر.")
                self?.lastActionText = watchText("Live Activity waiting", arabic: "بانتظار النشاط المباشر")
            }
        })
#else
        statusText = watchText("Watch sync is unavailable.", arabic: "مزامنة الساعة غير متاحة.")
#endif
    }

    func sendEspressoAction(action: String, targetYield: Double) {
#if canImport(WatchConnectivity)
        guard let session, session.isReachable else { lastActionText = "Connect Talla"; return }
        session.sendMessage(["espressoAction": action, "targetYield": targetYield], replyHandler: { [weak self] reply in
            Task { @MainActor in self?.lastActionText = reply["espressoStatus"] as? String ?? "Sent" }
        }, errorHandler: { [weak self] _ in Task { @MainActor in self?.lastActionText = "Failed" } })
#else
        lastActionText = "Unavailable"
#endif
    }

    private func apply(_ payload: [String: Any]) {
        snapshot = TallaWatchSnapshot(
            email: payload["email"] as? String ?? "",
            points: payload["points"] as? Int ?? 0,
            tier: payload["tier"] as? String ?? "Bronze",
            nextReward: payload["nextReward"] as? String ?? watchText("Open Talla on iPhone to check rewards", arabic: "افتح Talla على iPhone لعرض المكافآت"),
            memberID: payload["memberID"] as? String ?? "",
            favoriteCount: payload["favoriteCount"] as? Int ?? 0,
            recentCount: payload["recentCount"] as? Int ?? 0,
            savedCartCount: payload["savedCartCount"] as? Int ?? 0,
            lastUpdated: (payload["lastUpdated"] as? Double).flatMap { $0 > 0 ? Date(timeIntervalSince1970: $0) : nil }
        )

        if let name = payload["methodName"] as? String { selectedRecipe.methodName = name }
        if let value = payload["coffeeGrams"] as? Double { selectedRecipe.coffeeAmount = Int(value.rounded()) }
        if let value = payload["ratio"] as? Double { selectedRecipe.ratio = Int(value.rounded()) }
        if let value = payload["totalWaterGrams"] as? Double { selectedRecipe.totalWater = Int(value.rounded()) }
        if let value = payload["totalSeconds"] as? Int { selectedRecipe.totalSeconds = value }
        if let value = payload["grind"] as? String { selectedRecipe.grind = value }
        if let value = payload["temperature"] as? String { selectedRecipe.temperature = value }
        if let titles = payload["stepTitles"] as? [String],
           let times = payload["stepTimes"] as? [Int],
           let targets = payload["stepWaterTargets"] as? [Double] {
            selectedRecipe.syncedSteps = titles.enumerated().map { index, title in
                WatchBrewStep(
                    id: index,
                    time: times.indices.contains(index) ? times[index] : 0,
                    title: title,
                    detail: watchText("Follow the phone recipe and keep the bed even.", arabic: "اتبع وصفة الهاتف وحافظ على توازن سطح القهوة."),
                    waterTarget: targets.indices.contains(index) && targets[index] >= 0 ? Int(targets[index].rounded()) : nil
                )
            }
        }
        if payload["espressoState"] != nil {
            espressoState = WatchEspressoState(
                elapsed: payload["espressoElapsed"] as? Int ?? espressoState.elapsed,
                weight: payload["espressoWeight"] as? Double ?? espressoState.weight,
                ratio: payload["espressoRatio"] as? Double ?? espressoState.ratio,
                flow: payload["espressoFlow"] as? Double ?? espressoState.flow,
                targetYield: payload["espressoTargetYield"] as? Double ?? espressoState.targetYield,
                isRunning: payload["espressoIsRunning"] as? Bool ?? espressoState.isRunning
            )
        }
    }
}

@MainActor
private final class WatchPresentationState: ObservableObject {
    @Published var isBrewPresented = false
    @Published var isEspressoPresented = false
    @Published var isMilkPresented = false
}

@MainActor
private final class WatchBrewSessionState: ObservableObject {
    @Published var isRunning = true
    @Published var startDate = Date()
    @Published var elapsedWhenPaused = 0
    @Published var lastHapticStepID: Int?
}

@MainActor
private final class WatchMilkSteamingState: ObservableObject {
    @Published var isRunning = false
    @Published var elapsed = 0
    @Published var targetTemperature = 60.0
    @Published var scale = 1.0
}

#if canImport(WatchConnectivity)
extension TallaWatchStore: WCSessionDelegate {
    nonisolated func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        Task { @MainActor in
            apply(message)
            if message["brewActivity"] != nil { lastActionText = watchText("Live brew received", arabic: "تم استلام التحضير المباشر") }
            if message["espressoState"] != nil { lastActionText = watchText("Espresso live", arabic: "الإسبريسو مباشر") }
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) {
        Task { @MainActor in apply(userInfo) }
    }
    nonisolated func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: (any Error)?
    ) {
        Task { @MainActor in
            if error != nil {
                statusText = watchText("Open Talla on your iPhone and sign in to sync.", arabic: "افتح Talla على iPhone وسجّل الدخول للمزامنة.")
                lastActionText = watchText("Connect Talla", arabic: "اربط Talla")
            } else {
                refresh()
            }
        }
    }

#if os(iOS)
    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}

    nonisolated func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }
#endif
}
#endif

struct ContentView: View {
    @StateObject private var store = TallaWatchStore()
    @StateObject private var presentation = WatchPresentationState()

    private let accent = Color(red: 0.79, green: 0.59, blue: 0.35)

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    header
                    if store.snapshot.isSignedIn {
                        rewardHero
                        continueBrewCard
                        espressoCard
                        milkCard
                        watchPrimaryActions
                        secondaryRowAction(watchText("Open Talla on iPhone", arabic: "افتح Talla على iPhone"), icon: "iphone", destination: "home")
                        syncFooter
                    } else {
                        continueBrewCard
                        connectTallaCard
                    }
                }
                .padding(.vertical, 8)
            }
            .navigationTitle(watchText("Talla", arabic: "تله"))
            .fullScreenCover(isPresented: $presentation.isBrewPresented) {
                WatchBrewSessionView(recipe: store.selectedRecipe) { action, elapsedSeconds, currentStep, nextStep, currentWaterGrams, isPaused in
                    store.sendBrewActivity(
                        action: action,
                        recipe: store.selectedRecipe,
                        elapsedSeconds: elapsedSeconds,
                        currentStep: currentStep,
                        nextStep: nextStep,
                        currentWaterGrams: currentWaterGrams,
                        isPaused: isPaused
                    )
                }
            }
            .fullScreenCover(isPresented: $presentation.isEspressoPresented) {
                WatchEspressoSessionView(state: $store.espressoState) { action, targetYield in
                    store.sendEspressoAction(action: action, targetYield: targetYield)
                }
            }
            .fullScreenCover(isPresented: $presentation.isMilkPresented) {
                WatchMilkSteamingView()
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        store.refresh()
                    } label: {
                        if store.isSyncing {
                            ProgressView()
                        } else {
                            Image(systemName: "arrow.clockwise")
                        }
                    }
                    .disabled(store.isSyncing)
                    .accessibilityLabel(watchText("Refresh", arabic: "تحديث"))
                }
            }
        }
    }

    private var continueBrewCard: some View {
        Button {
            presentation.isBrewPresented = true
        } label: {
            HStack(spacing: 9) {
                Image(systemName: "timer")
                    .font(.system(size: 14, weight: .black))
                    .foregroundStyle(accent)
                    .frame(width: 30, height: 30)
                    .background(Color.white.opacity(0.08), in: Circle())

                VStack(alignment: .leading, spacing: 2) {
                    Text(watchText("Continue Last Brew", arabic: "تابع آخر تحضير"))
                        .font(.system(size: 12, weight: .black))
                        .foregroundStyle(.primary)
                        Text("\(store.selectedRecipe.methodName) · \(store.selectedRecipe.coffeeAmount) g · 1:\(store.selectedRecipe.ratio)")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer(minLength: 0)

                Image(systemName: "chevron.right")
                    .font(.system(size: 9, weight: .black))
                    .foregroundStyle(.secondary)
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var espressoCard: some View {
        Button { presentation.isEspressoPresented = true } label: {
            HStack(spacing: 9) {
                Image(systemName: "dial.medium").foregroundStyle(accent).frame(width: 30, height: 30).background(Color.white.opacity(0.08), in: Circle())
                VStack(alignment: .leading, spacing: 2) { Text(watchText("Espresso Dial-In", arabic: "ضبط الإسبريسو")).font(.system(size: 12, weight: .black)); Text(watchText("Start, stop, and hit yield from Watch", arabic: "بدء الاستخلاص وإيقافه وتسجيل الناتج من Watch")).font(.system(size: 10, weight: .semibold)).foregroundStyle(.secondary) }
                Spacer(); Image(systemName: "chevron.right").font(.system(size: 9, weight: .black)).foregroundStyle(.secondary)
            }.padding(10).frame(maxWidth: .infinity, alignment: .leading).background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }.buttonStyle(.plain)
    }

    private var milkCard: some View {
        Button { presentation.isMilkPresented = true } label: {
            HStack(spacing: 9) {
                Image(systemName: "thermometer.medium").foregroundStyle(accent).frame(width: 30, height: 30).background(Color.white.opacity(0.08), in: Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text(watchText("Milk Steaming", arabic: "تبخير الحليب")).font(.system(size: 12, weight: .black))
                    Text(watchText("Timer · target temperature · drink scale", arabic: "المؤقت · درجة الحرارة المستهدفة · نسبة المشروب")).font(.system(size: 10, weight: .semibold)).foregroundStyle(.secondary)
                }
                Spacer(); Image(systemName: "chevron.right").font(.system(size: 9, weight: .black)).foregroundStyle(.secondary)
            }.padding(10).frame(maxWidth: .infinity, alignment: .leading).background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }.buttonStyle(.plain)
    }

    private var header: some View {
        HStack(spacing: 9) {
            Image(systemName: "cup.and.saucer.fill")
                .font(.system(size: 15, weight: .black))
                .foregroundStyle(.black)
                .frame(width: 32, height: 32)
                .background(accent, in: Circle())

            VStack(alignment: .leading, spacing: 1) {
                Text("TALLA")
                    .font(.system(size: 18, weight: .black, design: .serif))
                Text(store.snapshot.isSignedIn ? store.snapshot.tier : watchText("Connect Talla", arabic: "اربط Talla"))
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 0)

            statusPill
        }
    }

    private var statusPill: some View {
        HStack(spacing: 4) {
            Circle()
                .fill(store.canReachPhone ? .green : .orange)
                .frame(width: 6, height: 6)
            Text(store.snapshot.isSignedIn
                ? (store.canReachPhone ? watchText("Live", arabic: "مباشر") : watchText("Phone", arabic: "الهاتف"))
                : watchText("Connect", arabic: "اتصال"))
                .font(.system(size: 9, weight: .bold))
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 5)
        .background(Color.white.opacity(0.09), in: Capsule())
    }

    private var rewardHero: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(alignment: .center, spacing: 10) {
                ZStack {
                    Circle()
                        .stroke(accent.opacity(0.20), lineWidth: 6)
                    Circle()
                        .trim(from: 0, to: store.snapshot.progressValue)
                        .stroke(accent, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Text("\(store.snapshot.points)")
                        .font(.system(size: 20, weight: .black, design: .serif))
                        .minimumScaleFactor(0.75)
                }
                .frame(width: 66, height: 66)

                VStack(alignment: .leading, spacing: 3) {
                    Text(watchText("The Talla Club", arabic: "نادي Talla"))
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(accent)
                    Text(watchText("\(store.snapshot.points) Beans", arabic: "\(store.snapshot.points) حبة"))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.primary)
                        .lineLimit(3)
                    Text(store.snapshot.beansToNextReward == 0
                        ? watchText("Reward ready", arabic: "المكافأة جاهزة")
                        : watchText("\(store.snapshot.beansToNextReward) Beans to your next reward", arabic: "\(store.snapshot.beansToNextReward) حبة حتى مكافأتك التالية"))
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(
                colors: [accent.opacity(0.22), Color.white.opacity(0.08)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 18, style: .continuous)
        )
    }

    private var connectTallaCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "iphone")
                    .font(.system(size: 15, weight: .black))
                    .foregroundStyle(.black)
                    .frame(width: 32, height: 32)
                    .background(accent, in: Circle())

                Text(watchText("Connect Talla", arabic: "اربط Talla"))
                    .font(.system(size: 15, weight: .black, design: .serif))
                    .lineLimit(1)
            }

            Text(watchText(
                "Open Talla on your iPhone and sign in to sync rewards, saved items, and orders.",
                arabic: "افتح Talla على iPhone وسجّل الدخول لمزامنة المكافآت والعناصر المحفوظة والطلبات."
            ))
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Button {
                store.openOnPhone("account")
            } label: {
                HStack(spacing: 6) {
                    Text(watchText("Open on iPhone", arabic: "افتح على iPhone"))
                    Spacer(minLength: 0)
                    Image(systemName: "arrow.up.forward")
                }
                .font(.system(size: 12, weight: .bold))
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.borderedProminent)
            .tint(accent)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(
                colors: [accent.opacity(0.20), Color.white.opacity(0.08)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 18, style: .continuous)
        )
    }

    private var watchPrimaryActions: some View {
        HStack(spacing: 7) {
            localCompactAction(watchText("Brew", arabic: "تحضير"), icon: "drop.fill") {
                presentation.isBrewPresented = true
            }
            compactAction(watchText("Shelf", arabic: "المحفوظات"), icon: "books.vertical.fill", destination: "shelf")
        }
    }

    private func localCompactAction(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .bold))
                Text(title)
                    .font(.system(size: 10, weight: .bold))
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, minHeight: 46)
        }
        .buttonStyle(.borderedProminent)
        .tint(accent)
    }

    private func compactAction(_ title: String, icon: String, destination: String) -> some View {
        Button {
            store.openOnPhone(destination)
        } label: {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .bold))
                Text(title)
                    .font(.system(size: 10, weight: .bold))
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, minHeight: 46)
        }
        .buttonStyle(.borderedProminent)
        .tint(accent)
    }

    private func secondaryRowAction(_ title: String, icon: String, destination: String) -> some View {
        Button {
            store.openOnPhone(destination)
        } label: {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(accent)
                Text(title)
                    .font(.system(size: 11, weight: .bold))
                    .lineLimit(1)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.system(size: 9, weight: .black))
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var syncFooter: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Image(systemName: store.isSyncing ? "arrow.triangle.2.circlepath" : "checkmark.seal.fill")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(accent)
                Text(store.lastActionText)
                    .font(.system(size: 10, weight: .bold))
            }

            Text(store.statusText)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(.secondary)
                .lineLimit(2)

            if let lastUpdated = store.snapshot.lastUpdated {
                Text(lastUpdated, style: .relative)
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.top, 2)
    }
}

struct WatchBrewSessionView: View {
    @Environment(\.dismiss) private var dismiss

    let recipe: WatchBrewRecipe
    let liveActivityHandler: (String, Int, WatchBrewStep, WatchBrewStep?, Int, Bool) -> Void

    @StateObject private var session = WatchBrewSessionState()

    private var isRunning: Bool {
        get { session.isRunning }
        set { session.isRunning = newValue }
    }

    private var startDate: Date {
        get { session.startDate }
        set { session.startDate = newValue }
    }

    private var elapsedWhenPaused: Int {
        get { session.elapsedWhenPaused }
        set { session.elapsedWhenPaused = newValue }
    }

    private var lastHapticStepID: Int? {
        get { session.lastHapticStepID }
        set { session.lastHapticStepID = newValue }
    }

    private let accent = Color(red: 0.79, green: 0.59, blue: 0.35)

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let elapsed = elapsedSeconds(at: context.date)
            let currentStep = currentStep(for: elapsed)
            let nextStep = nextStep(after: elapsed)
            let progress = Double(elapsed) / Double(recipe.totalSeconds)
            let waterTarget = currentWaterTarget(for: elapsed)

            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    sessionHeader(elapsed: elapsed)

                    VStack(alignment: .leading, spacing: 8) {
                        Text(currentStep.title)
                            .font(.system(size: 22, weight: .black, design: .serif))
                            .lineLimit(2)
                            .minimumScaleFactor(0.8)

                        Text(currentStep.detail)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    progressTimer(elapsed: elapsed, progress: progress)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(watchText("Water target", arabic: "هدف الماء"))
                            .font(.system(size: 9, weight: .black))
                            .foregroundStyle(accent)
                        Text("\(waterTarget) / \(recipe.totalWater) g")
                            .font(.system(size: 18, weight: .black))
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                    if let nextStep {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(watchText("Next", arabic: "التالي"))
                                .font(.system(size: 9, weight: .black))
                                .foregroundStyle(accent)
                            Text("\(nextStep.title) at \(formattedTime(nextStep.time))")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(.secondary)
                                .lineLimit(2)
                        }
                    }

                    controls(elapsed: elapsed)
                }
                .padding(.vertical, 10)
            }
            .onChange(of: currentStep.id) { _, newStepID in
                guard lastHapticStepID != newStepID else { return }
                session.lastHapticStepID = newStepID
                playStepHaptic()
                sendLiveActivityUpdate(
                    action: elapsed >= recipe.totalSeconds ? "end" : "update",
                    elapsedSeconds: elapsed,
                    currentStep: currentStep,
                    nextStep: nextStep,
                    currentWaterGrams: waterTarget,
                    isPaused: !isRunning || elapsed >= recipe.totalSeconds
                )
            }
        }
        .onAppear {
            session.startDate = .now
            session.elapsedWhenPaused = 0
            session.isRunning = true
            session.lastHapticStepID = currentStep(for: 0).id
            sendLiveActivityUpdate(
                action: "start",
                elapsedSeconds: 0,
                currentStep: currentStep(for: 0),
                nextStep: nextStep(after: 0),
                currentWaterGrams: 0,
                isPaused: false
            )
        }
    }

    private func sessionHeader(elapsed: Int) -> some View {
        HStack(alignment: .top, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(watchText("Guided Brew", arabic: "تحضير موجّه"))
                    .font(.system(size: 10, weight: .black))
                    .foregroundStyle(accent)
                Text(recipe.methodName)
                    .font(.system(size: 16, weight: .black))
                    .lineLimit(1)
                Text("\(recipe.coffeeAmount) g · 1:\(recipe.ratio)")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 0)

            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 11, weight: .black))
            }
            .buttonStyle(.bordered)
            .tint(.secondary)
            .disabled(isRunning && elapsed < recipe.totalSeconds)
            .accessibilityLabel(watchText("Close brew", arabic: "إغلاق التحضير"))
        }
    }

    private func progressTimer(elapsed: Int, progress: Double) -> some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .stroke(accent.opacity(0.20), lineWidth: 7)
                Circle()
                    .trim(from: 0, to: min(progress, 1))
                    .stroke(accent, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Text(formattedTime(elapsed))
                    .font(.system(size: 22, weight: .black, design: .rounded))
                    .minimumScaleFactor(0.8)
            }
            .frame(width: 86, height: 86)

            VStack(alignment: .leading, spacing: 4) {
                Text(elapsed >= recipe.totalSeconds
                    ? watchText("Done", arabic: "اكتمل")
                    : (isRunning ? watchText("Brewing", arabic: "جارٍ التحضير") : watchText("Paused", arabic: "متوقف مؤقتاً")))
                    .font(.system(size: 12, weight: .black))
                Text(watchText(
                    "\(formattedTime(recipe.totalSeconds - min(elapsed, recipe.totalSeconds))) remaining",
                    arabic: "متبقي \(formattedTime(recipe.totalSeconds - min(elapsed, recipe.totalSeconds)))"
                ))
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func controls(elapsed: Int) -> some View {
        VStack(spacing: 8) {
            HStack(spacing: 7) {
                Button {
                    togglePause(elapsed: elapsed)
                } label: {
                    Label(
                        isRunning ? watchText("Pause", arabic: "إيقاف مؤقت") : watchText("Resume", arabic: "متابعة"),
                        systemImage: isRunning ? "pause.fill" : "play.fill"
                    )
                        .font(.system(size: 11, weight: .bold))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(accent)
                .disabled(elapsed >= recipe.totalSeconds)

                Button {
                    skip(elapsed: elapsed)
                } label: {
                    Image(systemName: "forward.fill")
                        .font(.system(size: 11, weight: .bold))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .tint(accent)
                .disabled(elapsed >= recipe.totalSeconds)
                .accessibilityLabel(watchText("Skip step", arabic: "تخطي الخطوة"))
            }

            HStack(spacing: 7) {
                Button {
                    restart()
                } label: {
                    Label(watchText("Restart", arabic: "إعادة البدء"), systemImage: "arrow.counterclockwise")
                        .font(.system(size: 10, weight: .bold))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .tint(accent)

                Button(role: .destructive) {
                    let elapsed = elapsedSeconds(at: .now)
                    sendLiveActivityUpdate(
                        action: "end",
                        elapsedSeconds: elapsed,
                        currentStep: currentStep(for: elapsed),
                        nextStep: nextStep(after: elapsed),
                        currentWaterGrams: currentWaterTarget(for: elapsed),
                        isPaused: true
                    )
                    dismiss()
                } label: {
                    Text(watchText("End", arabic: "إنهاء"))
                        .font(.system(size: 10, weight: .bold))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
        }
    }

    private func elapsedSeconds(at date: Date) -> Int {
        guard isRunning else {
            return min(elapsedWhenPaused, recipe.totalSeconds)
        }
        return min(elapsedWhenPaused + Int(date.timeIntervalSince(startDate)), recipe.totalSeconds)
    }

    private func currentStep(for elapsed: Int) -> WatchBrewStep {
        recipe.steps.last(where: { $0.time <= elapsed }) ?? recipe.steps[0]
    }

    private func nextStep(after elapsed: Int) -> WatchBrewStep? {
        recipe.steps.first(where: { $0.time > elapsed })
    }

    private func currentWaterTarget(for elapsed: Int) -> Int {
        recipe.steps
            .filter { $0.time <= elapsed }
            .compactMap(\.waterTarget)
            .last ?? 0
    }

    private func togglePause(elapsed: Int) {
        if isRunning {
            session.elapsedWhenPaused = elapsed
            session.isRunning = false
        } else {
            session.startDate = .now
            session.isRunning = true
        }
        sendLiveActivityUpdate(
            action: "update",
            elapsedSeconds: elapsed,
            currentStep: currentStep(for: elapsed),
            nextStep: nextStep(after: elapsed),
            currentWaterGrams: currentWaterTarget(for: elapsed),
            isPaused: !isRunning
        )
    }

    private func skip(elapsed: Int) {
        session.elapsedWhenPaused = nextStep(after: elapsed)?.time ?? recipe.totalSeconds
        session.startDate = .now
        if session.elapsedWhenPaused >= recipe.totalSeconds {
            session.isRunning = false
        }
        playStepHaptic()
        sendLiveActivityUpdate(
            action: session.elapsedWhenPaused >= recipe.totalSeconds ? "end" : "update",
            elapsedSeconds: session.elapsedWhenPaused,
            currentStep: currentStep(for: session.elapsedWhenPaused),
            nextStep: nextStep(after: session.elapsedWhenPaused),
            currentWaterGrams: currentWaterTarget(for: session.elapsedWhenPaused),
            isPaused: !session.isRunning
        )
    }

    private func restart() {
        session.elapsedWhenPaused = 0
        session.startDate = .now
        session.isRunning = true
        session.lastHapticStepID = currentStep(for: 0).id
        playStepHaptic()
        sendLiveActivityUpdate(
            action: "start",
            elapsedSeconds: 0,
            currentStep: currentStep(for: 0),
            nextStep: nextStep(after: 0),
            currentWaterGrams: 0,
            isPaused: false
        )
    }

    private func formattedTime(_ seconds: Int) -> String {
        let clampedSeconds = max(seconds, 0)
        return "\(clampedSeconds / 60):\(String(format: "%02d", clampedSeconds % 60))"
    }

    private func playStepHaptic() {
#if canImport(WatchKit)
        WKInterfaceDevice.current().play(.notification)
#endif
    }

    private func sendLiveActivityUpdate(
        action: String,
        elapsedSeconds: Int,
        currentStep: WatchBrewStep,
        nextStep: WatchBrewStep?,
        currentWaterGrams: Int,
        isPaused: Bool
    ) {
        liveActivityHandler(action, elapsedSeconds, currentStep, nextStep, currentWaterGrams, isPaused)
    }
}

struct WatchEspressoSessionView: View {
    @Binding var state: WatchEspressoState
    let onAction: (String, Double) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                HStack { Text(watchText("ESPRESSO", arabic: "إسبريسو")).font(.system(size: 12, weight: .black)); Spacer(); Button(watchText("Done", arabic: "تم")) { dismiss() }.font(.caption) }
                Text(String(format: "%02d:%02d", state.elapsed / 60, state.elapsed % 60)).font(.system(size: 38, weight: .black, design: .rounded)).monospacedDigit()
                HStack(spacing: 6) {
                    espressoMetric(watchText("Weight", arabic: "الوزن"), String(format: "%.1f g", state.weight))
                    espressoMetric(watchText("Ratio", arabic: "النسبة"), String(format: "1:%.2f", state.ratio))
                }
                HStack(spacing: 6) {
                    espressoMetric(watchText("Flow", arabic: "التدفق"), String(format: "%.1f g/s", state.flow))
                    espressoMetric(watchText("Target", arabic: "الهدف"), String(format: "%.0f g", state.targetYield))
                }
                Stepper(watchText("Yield", arabic: "الناتج"), value: $state.targetYield, in: 15...80, step: 1).font(.caption)
                Button { state.isRunning.toggle(); onAction(state.isRunning ? "start" : "stop", state.targetYield) } label: { Label(state.isRunning ? watchText("Stop Shot", arabic: "إيقاف الاستخلاص") : watchText("Start Shot", arabic: "بدء الاستخلاص"), systemImage: state.isRunning ? "stop.fill" : "play.fill").frame(maxWidth: .infinity).padding(10) }.buttonStyle(.borderedProminent)
            }
        }.padding()
    }

    private func espressoMetric(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) { Text(title).font(.system(size: 9, weight: .bold)).foregroundStyle(.secondary); Text(value).font(.system(size: 15, weight: .black)).monospacedDigit() }
            .frame(maxWidth: .infinity, alignment: .leading).padding(8).background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))
    }
}

struct WatchMilkSteamingView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var session = WatchMilkSteamingState()

    private var isRunning: Bool {
        get { session.isRunning }
        set { session.isRunning = newValue }
    }

    private var elapsed: Int {
        get { session.elapsed }
        set { session.elapsed = newValue }
    }

    private var targetTemperature: Double {
        get { session.targetTemperature }
        set { session.targetTemperature = newValue }
    }

    private var scale: Double {
        get { session.scale }
        set { session.scale = newValue }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack { Text(watchText("MILK", arabic: "الحليب")).font(.system(size: 12, weight: .black)); Spacer(); Button(watchText("Done", arabic: "تم")) { dismiss() }.font(.caption) }
            Text(String(format: "%02d:%02d", elapsed / 60, elapsed % 60)).font(.system(size: 36, weight: .black, design: .rounded)).monospacedDigit()
            Stepper(watchText("Target \(Int(targetTemperature)) °C", arabic: "الدرجة المستهدفة: \(Int(targetTemperature)) °م"), value: $session.targetTemperature, in: 50...75, step: 1).font(.caption)
            Stepper(watchText(String(format: "Drink scale %.1fx", scale), arabic: String(format: "نسبة المشروب %.1fx", scale)), value: $session.scale, in: 0.5...2.0, step: 0.1).font(.caption)
            Button { session.isRunning.toggle() } label: {
                Label(isRunning ? watchText("Pause steaming", arabic: "إيقاف التبخير مؤقتًا") : watchText("Start steaming", arabic: "بدء التبخير"), systemImage: isRunning ? "pause.fill" : "play.fill")
                    .frame(maxWidth: .infinity).padding(10)
            }.buttonStyle(.borderedProminent)
            Text(watchText("Stop at the target temperature for a glossy texture. Scale the milk drink to the finished espresso yield.", arabic: "أوقف التبخير عند درجة الحرارة المستهدفة للحصول على قوام لامع. اضبط كمية مشروب الحليب بما يتناسب مع ناتج الإسبريسو النهائي.")).font(.caption).foregroundStyle(.secondary)
        }.padding()
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                if session.isRunning { session.elapsed += 1 }
            }
        }
    }
}

#if false // Preview macro is unavailable in headless CI/Xcode plugin environments.
#Preview {
    ContentView()
}
#endif
