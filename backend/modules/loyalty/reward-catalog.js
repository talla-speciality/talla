function rewardDetailsFor(reward) {
    const normalized = String(reward || "").trim().toLowerCase();
    const catalog = {
        "free drink": { detail: "One eligible drink of your choice", expiresInDays: 30 },
        "espresso pour": { detail: "Complimentary espresso or batch brew", expiresInDays: 30 },
        "pastry pairing": { detail: "One pastry on the house", expiresInDays: 21 },
        "crmb pairing": { detail: "One CRMB treat on the house", expiresInDays: 21 },
        "signature sip": { detail: "One signature drink on the house", expiresInDays: 30 },
        "eid majlis reward": { detail: "Limited Eid reward for coffee, sweets, or gift boxes", expiresInDays: 14 },
        "coffee bag credit": { detail: "BHD 4.000 off one coffee bag", expiresInDays: 30 },
        "talla box treat": { detail: "Curated reward on a Talla Box", expiresInDays: 45 },
        "gold club gift": { detail: "Premium Gold-tier Talla Club gift", expiresInDays: 60 }
    };
    return catalog[normalized] || { detail: reward || "Reward voucher", expiresInDays: 30 };
}

function tierMeetsMinimum(customerTier, minimumTier) {
    const rank = { Bronze: 0, Silver: 1, Gold: 2, Reserve: 3 };
    return (rank[String(customerTier)] ?? 0) >= (rank[String(minimumTier || "Bronze")] ?? 0);
}

module.exports = { rewardDetailsFor, tierMeetsMinimum };
