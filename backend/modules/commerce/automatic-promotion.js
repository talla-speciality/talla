const defaultAutomaticPromotion = Object.freeze({
    enabled: false,
    discountType: "percentage",
    discountValue: 10,
    minimumSubtotal: 0,
    scope: "all",
    productIDs: [],
    stacksWithBeanBundle: false,
    startsAt: null,
    endsAt: null,
    titleEN: "Automatic offer"
});

function boundedNumber(value, fallback, minimum, maximum) {
    const number = Number(value);
    return Number.isFinite(number) ? Math.min(maximum, Math.max(minimum, number)) : fallback;
}

function normalizedDate(value) {
    if (value === null || value === undefined || value === "") return null;
    const date = new Date(value);
    return Number.isNaN(date.getTime()) ? null : date.toISOString();
}

function normalizeAutomaticPromotion(value = {}, fallback = defaultAutomaticPromotion) {
    const discountType = ["percentage", "fixed"].includes(String(value.discountType || ""))
        ? String(value.discountType)
        : fallback.discountType;
    const startsAt = value.startsAt === null || value.startsAt === ""
        ? null
        : normalizedDate(value.startsAt) || fallback.startsAt;
    const endsAt = value.endsAt === null || value.endsAt === ""
        ? null
        : normalizedDate(value.endsAt) || fallback.endsAt;
    return {
        enabled: value.enabled === undefined ? fallback.enabled : Boolean(value.enabled),
        discountType,
        discountValue: discountType === "percentage"
            ? Math.round(boundedNumber(value.discountValue, fallback.discountValue, 0, 100))
            : Math.round(boundedNumber(value.discountValue, fallback.discountValue, 0, 10_000) * 1000) / 1000,
        minimumSubtotal: Math.round(boundedNumber(value.minimumSubtotal, fallback.minimumSubtotal, 0, 10_000) * 1000) / 1000,
        scope: ["all", "coffee-beans", "selected-products"].includes(String(value.scope || "")) ? String(value.scope) : fallback.scope,
        productIDs: Array.isArray(value.productIDs)
            ? [...new Set(value.productIDs.map((productID) => String(productID || "").trim()).filter(Boolean))].slice(0, 250)
            : fallback.productIDs,
        stacksWithBeanBundle: value.stacksWithBeanBundle === undefined
            ? fallback.stacksWithBeanBundle
            : Boolean(value.stacksWithBeanBundle),
        startsAt,
        endsAt,
        titleEN: String(value.titleEN || fallback.titleEN).trim().slice(0, 80) || fallback.titleEN
    };
}

function automaticPromotionIsActive(promotion = {}, now = new Date()) {
    if (promotion.enabled !== true) return false;
    const time = now.getTime();
    const startsAt = promotion.startsAt ? new Date(promotion.startsAt).getTime() : Number.NaN;
    const endsAt = promotion.endsAt ? new Date(promotion.endsAt).getTime() : Number.NaN;
    return (!Number.isFinite(startsAt) || time >= startsAt)
        && (!Number.isFinite(endsAt) || time <= endsAt);
}

function automaticPromotionDiscountFils(lines, promotion = {}, subtotalFils, now = new Date()) {
    if (!automaticPromotionIsActive(promotion, now)) return 0;
    const productIDs = new Set(Array.isArray(promotion.productIDs) ? promotion.productIDs.map((id) => String(id).trim().toLowerCase()) : []);
    const eligibleLines = promotion.scope === "coffee-beans"
        ? lines.filter((line) => line.beanBundleProduct && !line.dripBag)
        : promotion.scope === "selected-products"
            ? lines.filter((line) => productIDs.has(String(line.productId || "").trim().toLowerCase()))
            : lines;
    const eligibleSubtotalFils = eligibleLines.reduce((total, line) => total + line.unitPriceFils * line.quantity, 0);
    if (eligibleSubtotalFils <= 0 || eligibleSubtotalFils < Math.round(Number(promotion.minimumSubtotal || 0) * 1000)) return 0;
    const value = Number(promotion.discountValue);
    if (!Number.isFinite(value) || value <= 0) return 0;
    if (promotion.discountType === "fixed") return Math.min(eligibleSubtotalFils, Math.round(value * 1000));
    return Math.min(eligibleSubtotalFils, Math.round(eligibleSubtotalFils * value / 100));
}

module.exports = {
    automaticPromotionDiscountFils,
    automaticPromotionIsActive,
    defaultAutomaticPromotion,
    normalizeAutomaticPromotion
};
