const test = require("node:test");
const assert = require("node:assert/strict");

const { normalizeAppSettings } = require("../server");

test("remote UI controls normalize Home layout, visibility, and navigation labels", () => {
    const settings = normalizeAppSettings({
        ui: {
            homeSectionOrder: ["winter", "bad-section", "winter", "coffeeShelf"],
            hiddenHomeSections: ["announcement", "bad-section", "announcement"],
            tabLabels: { home: "Today", shop: "", account: "Profile" }
        }
    });

    assert.deepEqual(settings.ui.homeSectionOrder, ["winter", "coffeeShelf"]);
    assert.deepEqual(settings.ui.hiddenHomeSections, ["announcement"]);
    assert.equal(settings.ui.tabLabels.home, "Today");
    assert.equal(settings.ui.tabLabels.shop, "Shop");
    assert.equal(settings.ui.tabLabels.account, "Profile");
});

test("Click to Pay has an independent switch and preserves legacy availability", () => {
    assert.equal(normalizeAppSettings({}).payments.clickToPayEnabled, true);
    assert.equal(normalizeAppSettings({ payments: { cardEnabled: false } }).payments.clickToPayEnabled, false);
    for (const cardEnabled of [true, false]) {
        for (const clickToPayEnabled of [true, false]) {
            const settings = normalizeAppSettings({ payments: { cardEnabled, clickToPayEnabled } });
            assert.equal(settings.payments.cardEnabled, cardEnabled);
            assert.equal(settings.payments.clickToPayEnabled, clickToPayEnabled);
            assert.equal(normalizeAppSettings(JSON.parse(JSON.stringify(settings))).payments.clickToPayEnabled, clickToPayEnabled);
        }
    }
});

test("production app controls preserve safe defaults and validate operational values", () => {
    const settings = normalizeAppSettings({
        payments: { benefitPayEnabled: false, cardEnabled: false },
        fulfillment: {
            deliveryEnabled: true,
            pickupEnabled: false,
            bahrainRate: 2.75,
            maximumKhaleejiWeightGrams: 4500,
            khaleejiTiers: [
                { maximumWeightGrams: 1000, rate: 6.5 },
                { maximumWeightGrams: 500, rate: 5.5 }
            ]
        },
        release: { maintenanceEnabled: true, minimumSupportedVersion: "2.4.0" },
        loyalty: {
            pointsPerBHD: 8,
            silverThreshold: 200,
            goldThreshold: 400,
            rewardStep: 75,
            rewards: [{ id: "drink", enabled: true, titleEN: "Drink", points: 75, reward: "Free Drink" }]
        }
    });

    assert.equal(settings.payments.applePayEnabled, true);
    assert.equal(settings.payments.benefitPayEnabled, false);
    assert.equal(settings.coffeeClub.enabled, false);
    assert.equal(settings.coffeeClub.shipmentCount, 3);
    assert.equal(settings.coffeeClub.intervalWeeks, 4);
    assert.equal(settings.coffeeClub.discountPercent, 10);
    assert.deepEqual(settings.coffeeClub.productIDs, []);
    assert.ok(settings.coffeeClub.plans.some((plan) => plan.id === "seasonal-box"));
    assert.equal(settings.fulfillment.bahrainRate, 2.75);
    assert.deepEqual(settings.fulfillment.khaleejiTiers.map((tier) => tier.maximumWeightGrams), [500, 1000]);
    assert.equal(settings.release.maintenanceEnabled, true);
    assert.equal(settings.release.minimumSupportedVersion, "2.4.0");
    assert.equal(settings.loyalty.pointsPerBHD, 8);
    assert.equal(settings.loyalty.rewards[0].points, 75);
});

test("Coffee Club product curation keeps unique product IDs and ignores blank values", () => {
    const settings = normalizeAppSettings({
        coffeeClub: { productIDs: ["coffee-1", " coffee-1 ", "", null, "coffee-2"] }
    });
    assert.deepEqual(settings.coffeeClub.productIDs, ["coffee-1", "coffee-2"]);
});

test("Coffee Club controls are bounded and survive normalization", () => {
    const settings = normalizeAppSettings({ coffeeClub: {
        enabled: false,
        shipmentCount: 99,
        intervalWeeks: 0,
        discountPercent: 80
    } });
    assert.equal(settings.coffeeClub.enabled, false);
    assert.equal(settings.coffeeClub.shipmentCount, 12);
    assert.equal(settings.coffeeClub.intervalWeeks, 1);
    assert.equal(settings.coffeeClub.discountPercent, 30);
    assert.deepEqual(settings.coffeeClub.productIDs, []);
    assert.equal(settings.coffeeClub.plans.length, 7);
});

test("automatic promotions default off and normalize percentage or fixed controls safely", () => {
    const defaults = normalizeAppSettings({});
    assert.equal(defaults.automaticPromotion.enabled, false);
    assert.equal(defaults.automaticPromotion.discountType, "percentage");

    const percentage = normalizeAppSettings({ automaticPromotion: {
        enabled: true,
        discountType: "percentage",
        discountValue: 250,
        minimumSubtotal: -4,
        scope: "unsupported",
        productIDs: ["ignored"],
        startsAt: "2026-12-15T10:00:00Z",
        endsAt: "2026-12-16T10:00:00Z"
    } }).automaticPromotion;
    assert.equal(percentage.discountValue, 100);
    assert.equal(percentage.minimumSubtotal, 0);
    assert.equal(percentage.scope, "all");
    assert.deepEqual(percentage.productIDs, ["ignored"]);
    assert.equal(percentage.startsAt, "2026-12-15T10:00:00.000Z");

    const fixed = normalizeAppSettings({ automaticPromotion: {
        enabled: true,
        discountType: "fixed",
        discountValue: 12.3456,
        minimumSubtotal: 20,
        scope: "coffee-beans",
        productIDs: ["product-1", "product-1", ""],
        stacksWithBeanBundle: true
    } }).automaticPromotion;
    assert.equal(fixed.discountValue, 12.346);
    assert.equal(fixed.minimumSubtotal, 20);
    assert.equal(fixed.scope, "coffee-beans");
    assert.deepEqual(fixed.productIDs, ["product-1"]);
    assert.equal(fixed.stacksWithBeanBundle, true);
});

test("unsafe links, invalid rates, and malformed rewards cannot reach the public settings", () => {
    const settings = normalizeAppSettings({
        fulfillment: {
            pickupMapsURL: "javascript:alert(1)",
            bahrainRate: -20,
            khaleejiTiers: [{ maximumWeightGrams: -1, rate: -9 }]
        },
        release: { appStoreURL: "file:///tmp/app" },
        loyalty: { rewards: [{ id: "bad", titleEN: "", points: -1, reward: "" }] }
    });

    assert.equal(settings.fulfillment.pickupMapsURL, "");
    assert.equal(settings.fulfillment.bahrainRate, 0);
    assert.equal(settings.fulfillment.khaleejiTiers.length, 8);
    assert.equal(settings.release.appStoreURL, "");
    assert.equal(settings.loyalty.rewards.length, 3);
});


test("only supported rewards remain redeemable from a previously saved mixed catalog", () => {
    const settings = normalizeAppSettings({ loyalty: { rewards: [
        { id: "espresso-pour", enabled: true, titleEN: "Drink of Your Choice", points: 50, reward: "Free Drink" },
        { id: "brew-bar-credit", enabled: true, titleEN: "Brew Bar Credit", points: 100, reward: "Brew Bar Credit" },
        { id: "pastry-pairing", enabled: true, titleEN: "Pastry Pairing", points: 75, reward: "Pastry pairing" },
        { id: "signature-sip", enabled: true, titleEN: "Signature Sip", points: 100, reward: "Signature sip" },
        { id: "coffee-bag-credit", enabled: true, titleEN: "Coffee Bag Credit", points: 150, reward: "Coffee bag credit" }
    ] } });
    assert.deepEqual(settings.loyalty.rewards.map(({ reward, points }) => ({ reward, points })), [
        { reward: "Free Drink", points: 50 },
        { reward: "Pastry pairing", points: 75 },
        { reward: "Coffee bag credit", points: 150 }
    ]);
    assert.equal(settings.loyalty.rewardStep, 50);
    assert.equal(settings.loyalty.pointsPerBHD, 5);
});

test("a catalog containing only retired rewards falls back to the supported defaults", () => {
    const settings = normalizeAppSettings({ loyalty: { rewards: [
        { id: "gift", enabled: true, titleEN: "Gift", points: 250, reward: "Gold club gift" }
    ] } });
    assert.equal(settings.loyalty.rewards.length, 3);
    assert.deepEqual(settings.loyalty.rewards.map((reward) => reward.reward), ["Free Drink", "Pastry Pairing", "Coffee Bag Credit"]);
});
