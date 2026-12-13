//
//  Talla_SpecialityUITests.swift
//  Talla SpecialityUITests
//
//  Created by Ahmad AlBuainain on 15/3/26.
//

import Network
import XCTest
import UIKit

final class Talla_SpecialityUITests: XCTestCase {
    private let launchTimeout: TimeInterval = 20

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testInstalledAppVisualSweepWithoutChangingAccount() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 15))
        let close = app.buttons["Close"].firstMatch
        if close.waitForExistence(timeout: 5) { close.tap() }
        for title in ["Home", "Shop", "Brew", "Discover", "Account"] {
            let tab = app.buttons[title].firstMatch
            if !tab.isHittable { app.swipeDown() }
            XCTAssertTrue(tab.waitForExistence(timeout: 8), title)
            tab.tap()
            let scroll = app.scrollViews.firstMatch
            for _ in 0..<3 { scroll.swipeDown() }
            let top = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            top.name = "sweep-\(title)-top"
            top.lifetime = .keepAlways
            add(top)
            if title != "Home" && title != "Shop" { XCTAssertFalse(app.buttons["navigation.bag"].exists) }
            for _ in 0..<2 { scroll.swipeUp() }
            let lower = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            lower.name = "sweep-\(title)-lower"
            lower.lifetime = .keepAlways
            add(lower)
            for _ in 0..<3 { scroll.swipeDown() }
        }
        let archive = app.buttons["account.navigation.brewArchive"]
        let scroll = app.scrollViews.firstMatch
        for _ in 0..<8 where !archive.isHittable { scroll.swipeUp() }
        XCTAssertTrue(archive.isHittable)
        archive.tap()
        XCTAssertTrue(element("account.detail.brewArchive", in: app).waitForExistence(timeout: 5))
        let capture = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        capture.name = "sweep-archive"
        capture.lifetime = .keepAlways
        add(capture)
    }

    func testInstalledPhoneNavigationAndMissionWithoutChangingAccount() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 15))
        let close = app.buttons["Close"].firstMatch
        if close.waitForExistence(timeout: 8) { close.tap() }
        let discover = app.buttons["Discover"].firstMatch
        XCTAssertTrue(discover.waitForExistence(timeout: 12))
        discover.tap()
        XCTAssertFalse(app.buttons["navigation.bag"].exists)
        if app.navigationBars["Rewards & Club"].exists {
            app.navigationBars.buttons["Back"].firstMatch.tap()
        }
        let club = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Rewards & Club'")).firstMatch
        XCTAssertTrue(club.waitForExistence(timeout: 5))
        club.tap()
        let rewards = app.buttons["club.section.rewards"]
        XCTAssertTrue(rewards.waitForExistence(timeout: 5))
        for _ in 0..<12 where !rewards.isHittable { app.scrollViews.firstMatch.swipeDown() }
        XCTAssertFalse(app.buttons["club.section.coffeeSchool"].exists)
        XCTAssertFalse(app.buttons["club.section.community"].exists)
        rewards.tap()
        let mission = app.buttons["mission.progress"]
        let scroll = app.scrollViews.firstMatch
        for _ in 0..<12 where !mission.isHittable { scroll.swipeUp() }
        XCTAssertTrue(mission.isHittable)
        mission.tap()
        XCTAssertTrue(element("mission.count", in: app).waitForExistence(timeout: 5))
        let capture = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        capture.name = "installed-phone-monthly-mission"
        capture.lifetime = .keepAlways
        add(capture)
        XCTAssertTrue(app.buttons["mission.chooseMethod"].exists)
        app.buttons["Done"].firstMatch.tap()
        app.scrollViews.firstMatch.swipeDown()
        app.buttons["Home"].firstMatch.tap()
        let brewAgain = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Brew Again'")).firstMatch
        for _ in 0..<6 where !brewAgain.isHittable { app.scrollViews.firstMatch.swipeDown() }
        XCTAssertTrue(brewAgain.waitForExistence(timeout: 5))
        let expectedV60 = brewAgain.label.contains("V60")
        brewAgain.tap()
        XCTAssertTrue(app.navigationBars["Brew Timer"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.buttons["Done"].firstMatch.exists)
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Method:'")).firstMatch.exists)
        if expectedV60 {
            XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Using V60'")).firstMatch.exists)
        }
        let brewCapture = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        brewCapture.name = "installed-phone-restored-brew"
        brewCapture.lifetime = .keepAlways
        add(brewCapture)
    }

    func testInstalledArchiveReplayDismissesAccountAndOpensSavedBrew() {
        let app = XCUIApplication()
        app.launch()
        let close = app.buttons["Close"].firstMatch
        if close.waitForExistence(timeout: 4) { close.tap() }
        app.buttons["Account"].firstMatch.tap()
        let archive = app.buttons["account.navigation.brewArchive"]
        let scroll = app.scrollViews.firstMatch
        for _ in 0..<8 where !archive.isHittable { scroll.swipeUp() }
        XCTAssertTrue(archive.isHittable)
        archive.tap()
        let replay = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'archive.brew.'")).firstMatch
        XCTAssertTrue(replay.waitForExistence(timeout: 5))
        XCTAssertGreaterThanOrEqual(replay.frame.height, 44)
        let archiveCapture = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        archiveCapture.name = "improved-brew-archive"
        archiveCapture.lifetime = .keepAlways
        add(archiveCapture)
        replay.tap()
        XCTAssertTrue(app.navigationBars["Brew Timer"].waitForExistence(timeout: 10))
        XCTAssertFalse(element("account.detail.brewArchive", in: app).exists)
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Method:'")).firstMatch.exists)
        let brewCapture = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        brewCapture.name = "archive-replay-destination"
        brewCapture.lifetime = .keepAlways
        add(brewCapture)
    }

    func testAuditNavigationAndPassportInRunningApp() throws {
        let app = launchApp(scenario: "audit")
        XCTAssertTrue(app.buttons["navigation.bag"].waitForExistence(timeout: 10))
        let favorite = app.buttons["product.favorite.gid://shopify/Product/release-test"]
        XCTAssertTrue(favorite.waitForExistence(timeout: 5))
        XCTAssertGreaterThanOrEqual(favorite.frame.width, 44)
        XCTAssertGreaterThanOrEqual(favorite.frame.height, 44)
        app.tabBars.buttons["Discover"].tap()
        XCTAssertTrue(app.staticTexts["Discover"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["navigation.bag"].exists)
        XCTAssertTrue(app.staticTexts["0 / 4 origins"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["Passport complete. Your reward is ready."].exists)
        XCTAssertFalse(app.buttons["club.section.coffeeSchool"].exists)
        XCTAssertFalse(app.buttons["club.section.community"].exists)
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "audit-discover-light"
        screenshot.lifetime = .keepAlways
        add(screenshot)
        app.tabBars.buttons["Account"].tap()
        XCTAssertFalse(app.buttons["navigation.bag"].exists)
    }

    func testAuditDarkProductDetails() throws {
        let app = launchApp(scenario: "audit-dark")
        let product = app.staticTexts["Release Test Coffee"].firstMatch
        XCTAssertTrue(product.waitForExistence(timeout: 10))
        product.tap()
        XCTAssertTrue(app.descendants(matching: .any)["product.beanBundleOffer"].waitForExistence(timeout: 5))
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "audit-product-dark"
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }

    func testCheckoutReachesAuthenticatedOrderAndPaymentServices() throws {
        let server = try TallaUITestServer()
        defer { server.stop() }
        let app = launchApp(scenario: "checkout", backendURL: server.baseURL)
        XCTAssertTrue(element("checkout.screen", in: app).waitForExistence(timeout: 8))
        XCTAssertTrue(element("checkout.summary", in: app).waitForExistence(timeout: 5))

        let submit = element("checkout.submit", in: app)
        XCTAssertTrue(submit.waitForExistence(timeout: 5))
        XCTAssertTrue(submit.isEnabled)
        tapWhenHittable(submit, in: app)

        let orderRequest = try XCTUnwrap(server.waitForRequest(path: "/orders/checkout-started", timeout: 15))
        XCTAssertEqual(orderRequest.method, "POST")
        XCTAssertEqual(orderRequest.authorization, "Bearer ui-test-access-token")
        let paymentRequest = try XCTUnwrap(server.waitForRequest(path: "/api/payments/benefit/create", timeout: 15))
        XCTAssertEqual(paymentRequest.method, "POST")
        XCTAssertEqual(paymentRequest.authorization, "Bearer ui-test-access-token")
    }

    func testArabicCheckoutUsesRightToLeftLocalizedContent() throws {
        let server = try TallaUITestServer()
        defer { server.stop() }
        let app = launchApp(scenario: "arabic", backendURL: server.baseURL)
        XCTAssertTrue(element("checkout.screen", in: app).waitForExistence(timeout: 8))
        XCTAssertTrue(app.staticTexts["ملخص الطلب"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["الإجمالي"].waitForExistence(timeout: 5))
        XCTAssertTrue(element("checkout.summary", in: app).exists)

        let submit = element("checkout.submit", in: app)
        tapWhenHittable(submit, in: app)
        XCTAssertNotNil(server.waitForRequest(path: "/orders/checkout-started", timeout: 15))
        XCTAssertNotNil(server.waitForRequest(path: "/api/payments/benefit/create", timeout: 15))
    }

    func testAccountDeletionRequiresConfirmationAndClearsIdentity() throws {
        let server = try TallaUITestServer()
        defer { server.stop() }
        let app = launchApp(scenario: "account-deletion", backendURL: server.baseURL)
        let openDelete = app.buttons["account.navigation.deleteAccount"].firstMatch
        XCTAssertTrue(openDelete.waitForExistence(timeout: 8))
        openDelete.tap()
        let delete = app.buttons["account.delete"]
        XCTAssertTrue(delete.waitForExistence(timeout: 5))
        delete.tap()
        XCTAssertTrue(app.alerts["Delete Account Permanently?"].waitForExistence(timeout: 5))
        app.buttons["account.delete.confirm"].firstMatch.tap()
        let request = try XCTUnwrap(server.waitForRequest(path: "/accounts/delete", timeout: 15))
        XCTAssertEqual(request.authorization, "Bearer ui-test-access-token")
        XCTAssertFalse(element("toast.banner", in: app).waitForExistence(timeout: 2))
    }

    func testAccountTabDoesNotReplayConsumedOrdersRequest() {
        let app = launchApp(scenario: "account-orders-replay")
        let orders = element("account.detail.orders", in: app)
        XCTAssertTrue(orders.waitForExistence(timeout: 8))

        let close = app.buttons["Close"].firstMatch
        XCTAssertTrue(close.waitForExistence(timeout: 5))
        close.tap()
        XCTAssertFalse(orders.waitForExistence(timeout: 2))

        let home = app.buttons["Home"].firstMatch
        XCTAssertTrue(home.waitForExistence(timeout: 5))
        home.tap()
        let account = app.buttons["Account"].firstMatch
        XCTAssertTrue(account.waitForExistence(timeout: 5))
        account.tap()

        XCTAssertFalse(orders.waitForExistence(timeout: 2), "A consumed Orders request must not reopen when Account is opened again")
    }

    func testHomeOrderCardOpensTheExactOrderDetail() {
        let app = launchApp(scenario: "home-order")
        let card = element("home.activeOrder.ui-order-active", in: app)
        XCTAssertTrue(card.waitForExistence(timeout: 8))
        tapWhenHittable(card, in: app)
        XCTAssertTrue(element("account.order.detail.ui-order-active", in: app).waitForExistence(timeout: 8))
        XCTAssertTrue(app.staticTexts["Active pickup"].firstMatch.exists)
        XCTAssertFalse(app.staticTexts["Old order"].firstMatch.exists)
    }

    func testOrderDeepLinkOpensTheExactOrderDetail() throws {
        let server = try TallaUITestServer()
        defer { server.stop() }
        let app = launchApp(scenario: "order-deep-link", backendURL: server.baseURL)
        XCTAssertTrue(element("account.order.detail.ui-order-active", in: app).waitForExistence(timeout: 8))
        XCTAssertTrue(app.staticTexts["Active pickup"].firstMatch.exists)
        let request = try XCTUnwrap(server.waitForRequest(path: "/orders", timeout: 5))
        XCTAssertEqual(request.method, "GET")
        XCTAssertEqual(request.authorization, "Bearer ui-test-access-token")
    }

    func testCoffeeClubIntroductionExplainsThePlanBeforeCheckout() {
        let app = launchApp(scenario: "coffee-club-intro")
        let introduction = element("shop.coffeeClub.introduction", in: app)
        XCTAssertTrue(introduction.waitForExistence(timeout: 8))
        XCTAssertTrue(app.staticTexts["Your coffee, already planned"].exists)
        app.buttons["Talla Coffee Club"].firstMatch.tap()
        XCTAssertTrue(element("shop.coffeeClub.prepaid", in: app).waitForExistence(timeout: 5))
        XCTAssertTrue(element("shop.coffeeClub.noRenewal", in: app).waitForExistence(timeout: 5))

        let chooseCoffee = app.buttons["shop.coffeeClub.chooseCoffee"]
        XCTAssertTrue(chooseCoffee.waitForExistence(timeout: 5))
        tapWhenHittable(chooseCoffee, in: app)
        XCTAssertTrue(app.textFields["shop.search"].exists)
    }

    func testOfflineCacheRemainsVisibleAndRetryRecovers() throws {
        let server = try TallaUITestServer()
        defer { server.stop() }
        let app = launchApp(scenario: "offline-recovery", backendURL: server.baseURL)
        XCTAssertTrue(app.staticTexts["offline.cached-brew"].waitForExistence(timeout: 5))
        let status = element("offline.status", in: app)
        XCTAssertTrue(status.waitForExistence(timeout: 8))
        let retry = app.buttons["offline.retry"]
        XCTAssertTrue(retry.waitForExistence(timeout: 5))
        tapWhenHittable(retry, in: app)
        let request = try XCTUnwrap(server.waitForRequest(path: "/coffee-data/sync", timeout: 15))
        XCTAssertEqual(request.authorization, "Bearer ui-test-access-token")
        XCTAssertTrue(waitForLabel(status, containing: "Back online"))
    }

    func testBluetoothInterruptionOffersRecovery() throws {
        let app = launchApp(scenario: "bluetooth-interruption")
        XCTAssertTrue(app.buttons["bluetooth.interrupt"].waitForExistence(timeout: 8))
        app.buttons["bluetooth.interrupt"].tap()
        XCTAssertTrue(waitForLabel(element("bluetooth.status", in: app), containing: "Scale connection interrupted"))
        XCTAssertTrue(app.buttons["bluetooth.reconnect"].waitForExistence(timeout: 5))
        app.buttons["bluetooth.reconnect"].tap()
        XCTAssertTrue(waitForLabel(element("bluetooth.status", in: app), containing: "Connected and ready for your next brew"))
    }

    func testStartupDoesNotWaitForNetworkBootstrap() throws {
        let server = try TallaUITestServer(stallResponses: true)
        defer { server.stop() }
        let app = launchApp(scenario: "startup-network-stall", backendURL: server.baseURL)

        let splash = element("launch.splash", in: app)
        let splashGone = NSPredicate(format: "exists == false")
        let expectation = XCTNSPredicateExpectation(predicate: splashGone, object: splash)
        XCTAssertEqual(XCTWaiter.wait(for: [expectation], timeout: 5), .completed)
        XCTAssertTrue(element("tab.home", in: app).waitForExistence(timeout: 2))
    }

    private func launchApp(scenario: String, backendURL: URL? = nil) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment["TALLA_UI_TEST_SCENARIO"] = scenario
        app.launchEnvironment["TALLA_UI_TEST_ACCESS_TOKEN"] = "ui-test-access-token"
        app.launchEnvironment["TALLA_UI_TEST_REFRESH_TOKEN"] = "ui-test-refresh-token"
        if let backendURL {
            app.launchEnvironment["TALLA_BACKEND_BASE_URL"] = backendURL.absoluteString
        }
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: launchTimeout))
        return app
    }

    private func dismissHostedCheckout(in app: XCUIApplication) {
        for title in ["Done", "تم"] {
            let button = app.buttons[title].firstMatch
            if button.waitForExistence(timeout: 2) {
                button.tap()
                return
            }
        }
    }

    private func element(_ identifier: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any)[identifier].firstMatch
    }

    private func tapWhenHittable(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<3 where !element.isHittable {
            app.swipeUp()
        }
        XCTAssertTrue(element.isHittable, "Expected \(element.identifier) to be hittable")
        element.tap()
    }

    private func waitForLabel(_ element: XCUIElement, containing expected: String, timeout: TimeInterval = 5) -> Bool {
        let predicate = NSPredicate(format: "label CONTAINS %@", expected)
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: element)
        return XCTWaiter.wait(for: [expectation], timeout: timeout) == .completed
    }
}

private final class TallaUITestServer: @unchecked Sendable {
    struct Request {
        let method: String
        let path: String
        let authorization: String?
    }

    private let listener: NWListener
    private let queue = DispatchQueue(label: "TallaUITestServer")
    private let lock = NSLock()
    private var capturedRequests: [Request] = []
    private var stalledConnections: [NWConnection] = []
    private var startupError: Error?
    private let ready = DispatchSemaphore(value: 0)
    private let stallResponses: Bool
    private(set) var baseURL: URL!

    init(stallResponses: Bool = false) throws {
        self.stallResponses = stallResponses
        listener = try NWListener(using: .tcp, on: .any)
        listener.stateUpdateHandler = { [weak self] state in
            guard let self else { return }
            switch state {
            case .ready:
                ready.signal()
            case .failed(let error):
                startupError = error
                ready.signal()
            default:
                break
            }
        }
        listener.newConnectionHandler = { [weak self] connection in
            self?.accept(connection)
        }
        listener.start(queue: queue)

        guard ready.wait(timeout: .now() + 5) == .success else {
            throw NSError(domain: "TallaUITestServer", code: 1, userInfo: [NSLocalizedDescriptionKey: "Mock service did not start."])
        }
        if let startupError { throw startupError }
        guard let port = listener.port,
              let url = URL(string: "http://127.0.0.1:\(port.rawValue)") else {
            throw NSError(domain: "TallaUITestServer", code: 2, userInfo: [NSLocalizedDescriptionKey: "Mock service has no port."])
        }
        baseURL = url
    }

    func stop() {
        listener.cancel()
        lock.lock()
        let connections = stalledConnections
        stalledConnections.removeAll()
        lock.unlock()
        connections.forEach { $0.cancel() }
    }

    func waitForRequest(path: String, timeout: TimeInterval) -> Request? {
        let deadline = Date().addingTimeInterval(timeout)
        repeat {
            lock.lock()
            let request = capturedRequests.last { $0.path == path }
            lock.unlock()
            if let request { return request }
            Thread.sleep(forTimeInterval: 0.02)
        } while Date() < deadline
        return nil
    }

    private func accept(_ connection: NWConnection) {
        connection.start(queue: queue)
        receive(on: connection, accumulated: Data())
    }

    private func receive(on connection: NWConnection, accumulated: Data) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 65_536) { [weak self] data, _, complete, error in
            guard let self else { return }
            var requestData = accumulated
            if let data { requestData.append(data) }
            if requestIsComplete(requestData) || complete {
                respond(to: requestData, on: connection)
            } else if error == nil {
                receive(on: connection, accumulated: requestData)
            } else {
                connection.cancel()
            }
        }
    }

    private func requestIsComplete(_ data: Data) -> Bool {
        let marker = Data("\r\n\r\n".utf8)
        guard let headerEnd = data.range(of: marker),
              let headers = String(data: data[..<headerEnd.lowerBound], encoding: .utf8) else { return false }
        let contentLength = headers.components(separatedBy: "\r\n")
            .first { $0.lowercased().hasPrefix("content-length:") }
            .flatMap { Int($0.split(separator: ":", maxSplits: 1).last?.trimmingCharacters(in: .whitespaces) ?? "") } ?? 0
        return data.count >= headerEnd.upperBound + contentLength
    }

    private func respond(to data: Data, on connection: NWConnection) {
        guard let raw = String(data: data, encoding: .utf8),
              let firstLine = raw.components(separatedBy: "\r\n").first else {
            connection.cancel()
            return
        }
        let parts = firstLine.split(separator: " ")
        let method = parts.first.map(String.init) ?? ""
        let target = parts.count > 1 ? String(parts[1]) : "/"
        let path = target.split(separator: "?", maxSplits: 1).first.map(String.init) ?? target
        let authorization = raw.components(separatedBy: "\r\n")
            .first { $0.lowercased().hasPrefix("authorization:") }
            .map { String($0.dropFirst("authorization:".count)).trimmingCharacters(in: .whitespaces) }

        lock.lock()
        capturedRequests.append(Request(method: method, path: path, authorization: authorization))
        if stallResponses {
            stalledConnections.append(connection)
        }
        lock.unlock()

        guard !stallResponses else { return }

        let contentType: String
        let body: String
        switch path {
        case "/orders":
            contentType = "application/json"
            body = #"[{"id":"ui-order-active","title":"Active pickup","total":"8.500","status":"pending","items":[{"name":"Release Test Coffee","quantity":1}],"createdAt":"2026-11-06T10:00:00Z"},{"id":"ui-order-old","title":"Old order","total":"4.000","status":"completed","items":[{"name":"Other Coffee","quantity":1}],"createdAt":"2026-10-01T10:00:00Z"}]"#
        case "/orders/checkout-started":
            contentType = "application/json"
            body = #"{"orderID":"ui-order-1","orders":[{"id":"ui-order-1","title":"Pickup order","total":"8.500","status":"pending","items":[{"name":"Release Test Coffee","quantity":1}],"createdAt":"2026-09-07T00:00:00Z","beansAwarded":false,"pointsAwarded":0}],"pricingVersion":2}"#
        case "/api/payments/benefit/create":
            contentType = "application/json"
            body = #"{"paymentUrl":"\#(baseURL.absoluteString)/hosted-payment","trackId":"ui-track-1"}"#
        case "/coffee-data/sync":
            contentType = "application/json"
            body = #"{"records":[],"conflicts":[],"cursor":"0","hasMore":false}"#
        case "/hosted-payment":
            contentType = "text/html; charset=utf-8"
            body = "<html><body><h1>Secure payment handoff</h1></body></html>"
        default:
            contentType = "application/json"
            body = "{}"
        }
        let bodyData = Data(body.utf8)
        let headers = "HTTP/1.1 200 OK\r\nContent-Type: \(contentType)\r\nContent-Length: \(bodyData.count)\r\nConnection: close\r\n\r\n"
        var response = Data(headers.utf8)
        response.append(bodyData)
        connection.send(content: response, completion: .contentProcessed { _ in connection.cancel() })
    }
}

/// Run on every destination in tools/check-ios-device-matrix.py.
final class TallaDeviceLayoutTests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
    }

    override func tearDownWithError() throws {
        XCUIDevice.shared.orientation = .portrait
    }

    func testHomeActionsSurviveRotation() throws {
        let server = try TallaUITestServer()
        defer { server.stop() }
        let app = XCUIApplication()
        app.launchEnvironment["TALLA_UI_TEST_SCENARIO"] = "layout"
        app.launchEnvironment["TALLA_UI_TEST_ACCESS_TOKEN"] = "ui-test-access-token"
        app.launchEnvironment["TALLA_UI_TEST_REFRESH_TOKEN"] = "ui-test-refresh-token"
        app.launchEnvironment["TALLA_BACKEND_BASE_URL"] = server.baseURL.absoluteString
        app.launch()
        XCTAssertTrue(app.buttons["Home"].firstMatch.waitForExistence(timeout: 20))
        XCTAssertTrue(app.descendants(matching: .any)["home.todayCard"].waitForExistence(timeout: 5))
        let homeScrollView = app.scrollViews.firstMatch
        let moreFromTalla = app.descendants(matching: .any)["home.more"].firstMatch
        for _ in 0..<6 where !moreFromTalla.isHittable {
            homeScrollView.swipeUp()
        }
        XCTAssertTrue(moreFromTalla.exists)
        for orientation: UIDeviceOrientation in [.portrait, .landscapeLeft, .portrait] {
            XCUIDevice.shared.orientation = orientation
            let rotatedMoreFromTalla = app.descendants(matching: .any)["home.more"].firstMatch
            for _ in 0..<6 where !rotatedMoreFromTalla.isHittable {
                homeScrollView.swipeUp()
            }
            XCTAssertTrue(rotatedMoreFromTalla.isHittable, "Home's expandable action must remain reachable")
            XCTAssertGreaterThanOrEqual(rotatedMoreFromTalla.frame.height, 44)
            XCTAssertTrue(app.frame.contains(rotatedMoreFromTalla.frame), "The action must stay inside the window")
            let capture = XCTAttachment(screenshot: app.screenshot())
            capture.name = "home-\(orientation.rawValue)"
            capture.lifetime = .keepAlways
            add(capture)
        }
        moreFromTalla.tap()
        XCTAssertEqual(moreFromTalla.value as? String, "Expanded")
        app.terminate()
    }

    func testCheckoutSurvivesRotation() throws {
        try verifyCheckout(scenario: "checkout", largeText: false)
    }

    func testArabicCheckoutWithLargestTextSurvivesRotation() throws {
        try verifyCheckout(scenario: "arabic", largeText: true)
    }

    func testNavigationAndSearchSurviveRotation() throws {
        let server = try TallaUITestServer()
        defer { server.stop() }
        let app = XCUIApplication()
        app.launchEnvironment["TALLA_UI_TEST_SCENARIO"] = "layout"
        app.launchEnvironment["TALLA_UI_TEST_ACCESS_TOKEN"] = "ui-test-access-token"
        app.launchEnvironment["TALLA_UI_TEST_REFRESH_TOKEN"] = "ui-test-refresh-token"
        app.launchEnvironment["TALLA_BACKEND_BASE_URL"] = server.baseURL.absoluteString
        app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryL"]
        app.launch()
        let shop = app.buttons["Shop"].firstMatch
        XCTAssertTrue(shop.waitForExistence(timeout: 20))
        shop.tap()
        let search = app.textFields["shop.search"]
        XCTAssertTrue(search.waitForExistence(timeout: 8))
        search.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 8), "Tapping search must open the keyboard")
        search.typeText("Release\n")
        XCUIDevice.shared.orientation = .landscapeLeft
        XCTAssertEqual(search.value as? String, "Release", "Search must survive rotation")
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "shop-landscape"
        screenshot.lifetime = .keepAlways
        add(screenshot)
        for title in ["Brew", "Discover", "Account", "Home", "Shop"] {
            let tab = app.buttons[title].firstMatch
            XCTAssertTrue(tab.waitForExistence(timeout: 8))
            tab.tap()
        }
        XCTAssertEqual(search.value as? String, "Release", "Search must survive tab navigation")
        XCUIDevice.shared.orientation = .portrait
        XCTAssertTrue(search.isHittable)
        app.terminate()
    }

    func testOpeningBagDismissesSearchKeyboardAndKeepsItemsVisible() throws {
        let server = try TallaUITestServer()
        defer { server.stop() }
        let app = XCUIApplication()
        app.launchEnvironment["TALLA_UI_TEST_SCENARIO"] = "layout"
        app.launchEnvironment["TALLA_UI_TEST_ACCESS_TOKEN"] = "ui-test-access-token"
        app.launchEnvironment["TALLA_UI_TEST_REFRESH_TOKEN"] = "ui-test-refresh-token"
        app.launchEnvironment["TALLA_BACKEND_BASE_URL"] = server.baseURL.absoluteString
        app.launch()
        let shop = app.buttons["Shop"].firstMatch
        XCTAssertTrue(shop.waitForExistence(timeout: 8))
        shop.tap()

        let search = app.textFields["shop.search"]
        XCTAssertTrue(search.waitForExistence(timeout: 8))
        search.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 8))

        let systemBag = app.descendants(matching: .any)["navigation.bag"].firstMatch
        let legacyBag = app.buttons["Open bag"].firstMatch
        let openBag = systemBag.waitForExistence(timeout: 5) ? systemBag : legacyBag
        XCTAssertTrue(openBag.waitForExistence(timeout: 5))
        openBag.tap()

        let keyboardDismissed = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "exists == false"),
            object: app.keyboards.firstMatch
        )
        XCTAssertEqual(XCTWaiter.wait(for: [keyboardDismissed], timeout: 5), .completed)
        let item = app.staticTexts["Release Test Coffee"].firstMatch
        XCTAssertTrue(item.waitForExistence(timeout: 5))
        XCTAssertTrue(item.isHittable, "Bag items must remain visible above the subtotal")
        XCTAssertTrue(app.buttons["cart.checkout"].firstMatch.isHittable)
    }

    private func verifyCheckout(scenario: String, largeText: Bool) throws {
        let server = try TallaUITestServer()
        defer { server.stop() }
        let app = XCUIApplication()
        app.launchEnvironment["TALLA_UI_TEST_SCENARIO"] = scenario
        app.launchEnvironment["TALLA_UI_TEST_ACCESS_TOKEN"] = "ui-test-access-token"
        app.launchEnvironment["TALLA_UI_TEST_REFRESH_TOKEN"] = "ui-test-refresh-token"
        app.launchEnvironment["TALLA_BACKEND_BASE_URL"] = server.baseURL.absoluteString
        app.launchArguments += ["-UIPreferredContentSizeCategoryName", largeText ? "UICTContentSizeCategoryAccessibilityXXXL" : "UICTContentSizeCategoryL"]
        app.launch()
        let screen = app.descendants(matching: .any)["checkout.screen"].firstMatch
        XCTAssertTrue(screen.waitForExistence(timeout: 20))
        for (name, orientation) in [("portrait", UIDeviceOrientation.portrait), ("landscape", .landscapeLeft), ("portrait-return", .portrait)] {
            XCUIDevice.shared.orientation = orientation
            let submit = app.buttons["checkout.submit"]
            XCTAssertTrue(submit.waitForExistence(timeout: 8))
            for _ in 0..<12 {
                if submit.isHittable && app.windows.firstMatch.frame.contains(submit.frame) { break }
                app.swipeUp()
            }
            XCTAssertTrue(submit.isHittable, "Checkout must remain reachable in \(name)")
            XCTAssertTrue(submit.isEnabled, "Rotation must preserve the cart and selected payment method")
            let bounds = app.windows.firstMatch.frame
            XCTAssertTrue(bounds.insetBy(dx: -1, dy: -1).contains(submit.frame), "Payment action must fit inside the window")
            let screenshot = XCTAttachment(screenshot: app.screenshot())
            screenshot.name = "\(scenario)-\(largeText ? "AX5" : "default")-\(name)"
            screenshot.lifetime = .keepAlways
            add(screenshot)
        }
        // Service handoff is covered by
        // testCheckoutReachesAuthenticatedOrderAndPaymentServices. This test
        // remains focused on preserving state and reachability through rotation.
        app.terminate()
    }
}
