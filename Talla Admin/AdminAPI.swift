import Foundation

struct AdminAPI {
    let baseURL: URL

    static var configured: AdminAPI {
        #if DEBUG
        if let override = ProcessInfo.processInfo.environment["TALLA_ADMIN_BACKEND_URL"],
           let url = URL(string: override),
           !override.isEmpty {
            return AdminAPI(baseURL: url)
        }
        #endif
        let configuredValue = Bundle.main.object(forInfoDictionaryKey: "BackendBaseURL") as? String
        let fallback = "https://talla-backend.onrender.com"
        return AdminAPI(baseURL: URL(string: configuredValue ?? fallback)!)
    }

    private func url(_ path: String) -> URL {
        URL(string: path, relativeTo: baseURL)!.absoluteURL
    }

    func orderEventStream() async throws -> URLSession.AsyncBytes {
        var request = URLRequest(url: url("/admin/api/orders/stream"))
        request.httpMethod = "GET"
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.timeoutInterval = .infinity
        request.setValue("text/event-stream", forHTTPHeaderField: "Accept")
        let (bytes, response) = try await URLSession.shared.bytes(for: request)
        guard let http = response as? HTTPURLResponse else { throw AdminAPIError.invalidResponse }
        if http.statusCode == 401 { throw AdminAPIError.unauthorized }
        guard (200..<300).contains(http.statusCode) else { throw AdminAPIError.server("Live order updates are unavailable (" + String(http.statusCode) + ").") }
        return bytes
    }

    func orderPushConfiguration() async throws -> Bool {
        let data = try await request("/admin/api/notifications/order-push/config")
        let value = try JSONDecoder().decode(AdminValue.self, from: data)
        return value["configured"].flag
    }

    func webPushSubscriptions() async throws -> [AdminPushSubscription] {
        let data = try await request("/admin/api/notifications/order-push/subscriptions")
        struct Response: Decodable { let subscriptions: [AdminPushSubscription] }
        return try JSONDecoder().decode(Response.self, from: data).subscriptions
    }

    func removeWebPushSubscription(_ endpoint: String) async throws {
        _ = try await request("/admin/api/notifications/order-push/unsubscribe", method: "POST", body: ["endpoint": endpoint])
    }

    func request(
        _ path: String,
        method: String = "GET",
        body: [String: Any]? = nil
    ) async throws -> Data {
        var request = URLRequest(url: url(path))
        request.httpMethod = method
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.timeoutInterval = 30
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("no-cache", forHTTPHeaderField: "Cache-Control")
        if let body {
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw AdminAPIError.invalidResponse }
        if http.statusCode == 401 { throw AdminAPIError.unauthorized }
        guard (200..<300).contains(http.statusCode) else {
            let payload = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
            let message = payload?["error"] as? String ?? "Admin request failed (\(http.statusCode))."
            throw AdminAPIError.server(message)
        }
        return data
    }

    func restoreSession() async throws -> AdminLoginResponse {
        let data = try await request("/admin/api/session")
        return try JSONDecoder().decode(AdminLoginResponse.self, from: data)
    }

    func login(username: String, password: String) async throws -> AdminLoginResponse {
        let data: Data
        do {
            data = try await request("/admin/api/login", method: "POST", body: [
                "username": username,
                "password": password
            ])
        } catch AdminAPIError.unauthorized {
            throw AdminAPIError.server("Incorrect admin username or password.")
        }
        let response = try JSONDecoder().decode(AdminLoginResponse.self, from: data)
        return response
    }

    func logout() async throws {
        _ = try await request("/admin/api/logout", method: "POST")
    }

    func orders() async throws -> [AdminOrder] {
        let data = try await request("/admin/api/orders")
        return try JSONDecoder().decode(AdminOrdersResponse.self, from: data).orders
    }

    func orderDetail(id: String) async throws -> AdminOrder {
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-_"))
        guard let encodedID = id.addingPercentEncoding(withAllowedCharacters: allowed) else {
            throw AdminAPIError.invalidResponse
        }
        let data = try await request("/admin/api/orders/detail?orderID=\(encodedID)")
        return try JSONDecoder().decode(AdminOrderDetailResponse.self, from: data).order
    }

    func updateSupportCase(orderID: String, status: String, note: String, assignedTo: String) async throws -> AdminOrder {
        let data = try await request("/admin/api/orders/support-case", method: "POST", body: [
            "orderID": orderID,
            "status": status,
            "note": note,
            "assignedTo": assignedTo
        ])
        return try JSONDecoder().decode(AdminOrderDetailResponse.self, from: data).order
    }

    func updateOrder(id: String, status: String) async throws -> [AdminOrder] {
        let data = try await request("/admin/api/orders/status", method: "POST", body: [
            "orderID": id,
            "status": status
        ])
        let response = try JSONDecoder().decode(AdminStatusUpdateResponse.self, from: data)
        if let updatedOrders = response.orders { return updatedOrders }
        return try await orders()
    }

    func updateCoffeeClubShipment(
        id: String,
        action: String,
        reason: String? = nil,
        note: String? = nil,
        amount: Double? = nil,
        coffeeName: String? = nil,
        variantID: String? = nil,
        coffeeItems: [[String: Any]]? = nil,
        fulfillment: [String: Any]? = nil
    ) async throws -> [AdminOrder] {
        var payload: [String: Any] = [
            "orderID": id,
            "action": action
        ]
        if let reason { payload["reason"] = reason }
        if let note { payload["note"] = note }
        if let amount { payload["amount"] = amount }
        if let coffeeName { payload["coffeeName"] = coffeeName }
        if let variantID { payload["variantId"] = variantID }
        if let coffeeItems { payload["coffeeItems"] = coffeeItems }
        if let fulfillment { payload["fulfillment"] = fulfillment }
        let data = try await request("/admin/api/orders/coffee-club/shipment", method: "POST", body: payload)
        let response = try JSONDecoder().decode(AdminStatusUpdateResponse.self, from: data)
        if let updatedOrders = response.orders { return updatedOrders }
        return try await orders()
    }

    func redeemCafePass(orderID: String) async throws -> [AdminOrder] {
        let data = try await request("/admin/api/orders/cafe-pass/redeem", method: "POST", body: ["orderID": orderID])
        let response = try JSONDecoder().decode(AdminStatusUpdateResponse.self, from: data)
        if let updatedOrders = response.orders { return updatedOrders }
        return try await orders()
    }

    func notifyReady(orderID: String) async throws -> AdminPushDeliveryResult {
        let data = try await request("/admin/api/orders/notify-ready", method: "POST", body: ["orderID": orderID])
        return try JSONDecoder().decode(AdminNotifyReadyResponse.self, from: data).push
    }

    func refundOrder(orderID: String, email: String, amount: Double, note: String) async throws -> AdminRefundResult {
        let data = try await request("/admin/api/orders/refund", method: "POST", body: [
            "id": orderID,
            "email": email,
            "amount": amount,
            "note": note
        ])
        return try JSONDecoder().decode(AdminRefundResult.self, from: data)
    }

    func registerPushToken(_ token: String) async throws -> Bool {
        #if DEBUG
        let environment = "sandbox"
        #else
        let environment = "production"
        #endif
        let data = try await request("/admin/api/notifications/native/register", method: "POST", body: [
            "deviceToken": token,
            "platform": "ios",
            "environment": environment
        ])
        return try JSONDecoder().decode(AdminPushRegistrationResponse.self, from: data).configured ?? false
    }

    func unregisterPushToken(_ token: String) async throws {
        _ = try await request("/admin/api/notifications/native/unregister", method: "POST", body: ["deviceToken": token])
    }

}
