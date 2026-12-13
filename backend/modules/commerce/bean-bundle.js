const defaultBeanBundlePromotion = Object.freeze({
    enabled: true,
    discount2Plus1: 10,
    discount3Plus1: 15,
    discount4Plus1: 20,
    discount5Plus1: 25
});

function boundedNumber(value, fallback, minimum, maximum) {
    const number = Number(value);
    return Number.isFinite(number) ? Math.min(maximum, Math.max(minimum, number)) : fallback;
}

function normalizeBeanBundlePromotion(value = {}, fallback = defaultBeanBundlePromotion) {
    return {
        enabled: value.enabled === undefined ? fallback.enabled : Boolean(value.enabled),
        discount2Plus1: Math.round(boundedNumber(value.discount2Plus1, fallback.discount2Plus1, 0, 100)),
        discount3Plus1: Math.round(boundedNumber(value.discount3Plus1, fallback.discount3Plus1, 0, 100)),
        discount4Plus1: Math.round(boundedNumber(value.discount4Plus1, fallback.discount4Plus1, 0, 100)),
        discount5Plus1: Math.round(boundedNumber(value.discount5Plus1, fallback.discount5Plus1, 0, 100))
    };
}

function beanBundleAnalytics(telemetryEvents) {
    const count = (name) => telemetryEvents.filter((event) => event.eventName === name).length;
    const purchases = telemetryEvents.filter((event) => event.eventName === "purchase_completed" && String(event.properties?.bean_bundle) === "true").length;
    const checkoutStarts = count("bean_bundle_checkout_started");
    return {
        beanBundlePromotionTaps: count("bean_bundle_promotion_tapped"),
        beanBundleCheckoutStarts: checkoutStarts,
        beanBundlePurchases: purchases,
        beanBundleConversionPercent: checkoutStarts > 0 ? Math.round((purchases / checkoutStarts) * 100) : 0
    };
}

module.exports = { beanBundleAnalytics, defaultBeanBundlePromotion, normalizeBeanBundlePromotion };
