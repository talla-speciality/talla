function createCustomerDirectoryService({ allAccounts, ensureLoyaltyAccount, ordersPayload, allVouchersFor, stockAlertsFor }) {
    async function adminCustomerDirectory() {
        const accounts = await allAccounts();
        const customers = await Promise.all(accounts.map(async (account) => {
            const [loyalty, orders, vouchers, alerts] = await Promise.all([
                ensureLoyaltyAccount(account.email),
                ordersPayload(account.email),
                allVouchersFor(account.email),
                stockAlertsFor(account.email)
            ]);
            return {
                id: account.id,
                email: account.email,
                firstName: account.firstName,
                lastName: account.lastName,
                createdAt: account.createdAt,
                isActive: account.isActive !== false,
                deactivatedAt: account.deactivatedAt || null,
                loyaltyTier: loyalty.tier,
                pointsBalance: loyalty.pointsBalance,
                hasActiveVoucher: vouchers.some((voucher) => voucher.status === "active"),
                hasOrders: orders.length > 0,
                hasStockAlerts: alerts.length > 0
            };
        }));
        return customers.sort((lhs, rhs) => new Date(rhs.createdAt).getTime() - new Date(lhs.createdAt).getTime());
    }
    return { adminCustomerDirectory };
}

function csvEscape(value) {
    const stringValue = String(value ?? "");
    return `"${stringValue.replace(/"/g, "\"\"")}"`;
}

function buildCustomerExportCSV(customers) {
    const headers = ["Email", "First Name", "Last Name", "Status", "Deactivated At", "Tier", "Beans", "Has Active Voucher", "Has Orders", "Has Stock Alerts", "Created At"];
    const rows = customers.map((customer) => ([
        customer.email,
        customer.firstName || "",
        customer.lastName || "",
        customer.isActive === false ? "Deactivated" : "Active",
        customer.deactivatedAt || "",
        customer.loyaltyTier || "",
        customer.pointsBalance || 0,
        customer.hasActiveVoucher ? "Yes" : "No",
        customer.hasOrders ? "Yes" : "No",
        customer.hasStockAlerts ? "Yes" : "No",
        customer.createdAt || ""
    ].map(csvEscape).join(",")));
    return [headers.map(csvEscape).join(","), ...rows].join("\n");
}

module.exports = { buildCustomerExportCSV, createCustomerDirectoryService, csvEscape };
