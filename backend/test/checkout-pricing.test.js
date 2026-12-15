const assert = require("node:assert/strict");
const test = require("node:test");

const {
    CheckoutPricingError,
    createCheckoutPricingService,
    weightInGrams
} = require("../modules/commerce/checkout-pricing");

const coffeeID = "gid://shopify/ProductVariant/101";
const drinkID = "gid://shopify/ProductVariant/202";

function settings() {
    return {
        fulfillment: {
            bahrainRate: 2,
            khaleejiCashOnDeliverySurcharge: 2,
            maximumKhaleejiWeightGrams: 4000,
            khaleejiTiers: [
                { maximumWeightGrams: 500, rate: 5.5 },
                { maximumWeightGrams: 1000, rate: 6.5 }
            ]
        }
    };
}

function node(id, price, overrides = {}) {
    return {
        id,
        displayName: id === drinkID ? "Iced Talla" : "Coffee Bag",
        price,
        availableForSale: true,
        inventoryPolicy: "DENY",
        inventoryQuantity: 20,
        inventoryItem: {
            requiresShipping: true,
            measurement: { weight: { value: id === drinkID ? 250 : 0.25, unit: id === drinkID ? "GRAMS" : "KILOGRAMS" } }
        },
        product: {
            productType: id === drinkID ? "Drinks" : "Coffee Beans",
            collections: { nodes: id === drinkID ? [{ handle: "ready-made-drinks" }] : [] }
        },
        ...overrides
    };
}

function service({ nodes, voucher = null, onConsume = () => {}, configuredSettings = settings() }) {
    return createCheckoutPricingService({
        shopifyAdminGraphQLRequest: async (query, variables) => {
            assert.match(query, /CheckoutVariants/);
            assert.deepEqual(variables.ids, nodes.map((entry) => entry.id));
            return { nodes };
        },
        appSettings: () => configuredSettings,
        previewVoucher: async () => voucher,
        consumeVoucher: async (code) => {
            onConsume(code);
            return voucher;
        }
    });
}

function body(items, total, overrides = {}) {
    return {
        pricingVersion: 2,
        items,
        total,
        fulfillmentMethod: "delivery",
        fulfillment: { countryCode: "BH" },
        paymentMethod: "card",
        ...overrides
    };
}

test("delivery packing policy comes from merchant settings, never the customer", async () => {
    const configuredSettings = settings();
    configuredSettings.fulfillment.gulfMarkets = { BH: {
        verified: true, heatSafePackaging: true,
        deliveryEN: "Confirmed service window", deliveryAR: "موعد توصيل مؤكد",
        packagingEN: "Use the validated insulated liner", packagingAR: "استخدم البطانة العازلة المعتمدة"
    } };
    const verify = service({ nodes: [node(coffeeID, "4.500")], configuredSettings });
    const result = await verify(body([{ variantId: coffeeID, quantity: 1 }], 6.5, {
        regionalPolicy: { heatSafePackaging: false }
    }), "customer@example.com");
    assert.equal(result.regionalPolicy.heatSafePackaging, true);
    assert.equal(result.regionalPolicy.packagingEN, "Use the validated insulated liner");
    const pickup = await verify(body([{ variantId: coffeeID, quantity: 1 }], 4.5, { fulfillmentMethod: "pickup" }), "customer@example.com");
    assert.equal(pickup.regionalPolicy, null);
});

test("verified checkout uses Shopify prices and backend Bahrain delivery", async () => {
    const verify = service({ nodes: [node(coffeeID, "4.500")] });
    const result = await verify(body([{ variantId: coffeeID, quantity: 2 }], 11), "customer@example.com");

    assert.equal(result.subtotal, 9);
    assert.equal(result.shipping, 2);
    assert.equal(result.total, 11);
    assert.deepEqual(result.items, [{
        name: "Coffee Bag",
        quantity: 2,
        variantId: coffeeID,
        unitPrice: "BHD 4.500"
    }]);
});

test("coffee bean bundle discounts the added bag by reached tier", async () => {
    const verify = service({ nodes: [node(coffeeID, "4.000")] });
    const result = await verify(body([{ variantId: coffeeID, quantity: 3 }], 12 - 0.4, { fulfillmentMethod: "pickup" }));
    assert.equal(result.subtotal, 12);
    assert.equal(result.discount, 0.4);
    assert.equal(result.total, 11.6);
});

test("coffee bean bundle does not stack with a voucher or prepaid plan", async () => {
    const voucher = { code: "BAG10", discountType: "percentage", discountValue: 10, productSelectors: [] };
    const verify = service({ nodes: [node(coffeeID, "4.000")], voucher });
    const voucherResult = await verify(body([{ variantId: coffeeID, quantity: 3 }], 10.8, {
        fulfillmentMethod: "pickup",
        voucherCode: voucher.code
    }));
    assert.equal(voucherResult.discount, 1.2);

    const clubResult = await service({ nodes: [node(coffeeID, "4.000")] })(body(
        [{ variantId: coffeeID, quantity: 3 }],
        32.4,
        { fulfillmentMethod: "pickup", coffeeClub: { shipmentCount: 3, intervalWeeks: 4, termsAccepted: true } }
    ));
    assert.equal(clubResult.discount, 3.6);
});

test("coffee bean bundle excludes capsules and equipment", async () => {
    const capsules = node(coffeeID, "4.000", {
        displayName: "Coffee Capsules",
        product: { title: "Coffee Capsules", productType: "Coffee capsules", collections: { nodes: [{ handle: "coffee-capsules" }] } }
    });
    const result = await service({ nodes: [capsules] })(body(
        [{ variantId: coffeeID, quantity: 3 }],
        12,
        { fulfillmentMethod: "pickup" }
    ));
    assert.equal(result.discount, 0);
    assert.equal(result.total, 12);
});

test("coffee bean bundle uses admin-configured tier percentages", async () => {
    const configuredSettings = { ...settings(), beanBundle: {
        enabled: true,
        discount2Plus1: 5,
        discount3Plus1: 12,
        discount4Plus1: 18,
        discount5Plus1: 30
    } };
    const result = await service({ nodes: [node(coffeeID, "4.000")], configuredSettings })(body(
        [{ variantId: coffeeID, quantity: 5 }],
        19.28,
        { fulfillmentMethod: "pickup" }
    ));
    assert.equal(result.discount, 0.72);
    assert.equal(result.total, 19.28);
});

test("automatic promotion applies a configured percentage without a voucher", async () => {
    const configuredSettings = {
        ...settings(),
        automaticPromotion: {
            enabled: true,
            discountType: "percentage",
            discountValue: 10,
            minimumSubtotal: 0,
            scope: "all",
            stacksWithBeanBundle: false
        }
    };
    const verify = service({ nodes: [node(coffeeID, "4.000"), node(drinkID, "3.000")], configuredSettings });
    const result = await verify(body([
        { variantId: coffeeID, quantity: 1 },
        { variantId: drinkID, quantity: 1 }
    ], 6.3, { fulfillmentMethod: "pickup" }));
    assert.equal(result.subtotal, 7);
    assert.equal(result.discount, 0.7);
    assert.equal(result.total, 6.3);
});

test("automatic fixed promotion respects its minimum subtotal and can stack with bean bundles", async () => {
    const configuredSettings = {
        ...settings(),
        beanBundle: { enabled: true, discount2Plus1: 10, discount3Plus1: 10, discount4Plus1: 10, discount5Plus1: 10 },
        automaticPromotion: {
            enabled: true,
            discountType: "fixed",
            discountValue: 1,
            minimumSubtotal: 10,
            scope: "all",
            stacksWithBeanBundle: true
        }
    };
    const verify = service({ nodes: [node(coffeeID, "4.000")], configuredSettings });
    const result = await verify(body([{ variantId: coffeeID, quantity: 3 }], 10.6, { fulfillmentMethod: "pickup" }));
    assert.equal(result.subtotal, 12);
    assert.equal(result.discount, 1.4);
    assert.equal(result.total, 10.6);
});

test("automatic promotion can target selected catalog products", async () => {
    const coffee = node(coffeeID, "4.000", {
        product: { id: "gid://shopify/Product/coffee", handle: "house-blend", productType: "Coffee Beans", collections: { nodes: [] } }
    });
    const drink = node(drinkID, "3.000", {
        product: { id: "gid://shopify/Product/drink", handle: "iced-talla", productType: "Drinks", collections: { nodes: [{ handle: "ready-made-drinks" }] } }
    });
    const configuredSettings = {
        ...settings(),
        automaticPromotion: {
            enabled: true,
            discountType: "percentage",
            discountValue: 25,
            minimumSubtotal: 0,
            scope: "selected-products",
            productIDs: [coffee.product.id],
            stacksWithBeanBundle: false
        }
    };
    const verify = service({ nodes: [coffee, drink], configuredSettings });
    const result = await verify(body([
        { variantId: coffeeID, quantity: 1 },
        { variantId: drinkID, quantity: 1 }
    ], 6, { fulfillmentMethod: "pickup" }));
    assert.equal(result.subtotal, 7);
    assert.equal(result.discount, 1);
    assert.equal(result.total, 6);
});

test("product-scoped promo discounts only matching products", async () => {
    const coffee = node(coffeeID, "4.000", {
        product: { id: "gid://shopify/Product/coffee", handle: "house-blend", productType: "Coffee Beans", collections: { nodes: [] } }
    });
    const drink = node(drinkID, "3.000", {
        product: { id: "gid://shopify/Product/drink", handle: "iced-talla", productType: "Drinks", collections: { nodes: [{ handle: "ready-made-drinks" }] } }
    });
    const voucher = { code: "COFFEE10", discountType: "percentage", discountValue: 10, productSelectors: ["house-blend"] };
    const verify = service({ nodes: [coffee, drink], voucher });
    const result = await verify(body([
        { variantId: coffeeID, quantity: 1 },
        { variantId: drinkID, quantity: 1 }
    ], 6.6, { voucherCode: voucher.code, fulfillmentMethod: "pickup" }));
    assert.equal(result.subtotal, 7);
    assert.equal(result.discount, 0.4);
    assert.equal(result.total, 6.6);
});

test("Reserve tier receives free delivery at its configured threshold", async () => {
    const configuredSettings = {
        ...settings(),
        loyalty: { freeDeliveryThresholds: { Silver: 20, Gold: 15, Reserve: 0 } }
    };
    const verify = service({ nodes: [node(coffeeID, "8.000")], configuredSettings });
    const result = await verify(body([{ variantId: coffeeID, quantity: 2 }], 16), "customer@example.com", {
        tier: "Reserve"
    });

    assert.equal(result.subtotal, 16);
    assert.equal(result.shipping, 0);
    assert.equal(result.total, 16);
});

test("limited lots require the configured early-access tier", async () => {
    const limited = node(coffeeID, "8.000", { product: { ...node(coffeeID, "8.000").product, tags: ["LIMITED"] } });
    const verify = service({ nodes: [limited], configuredSettings: { ...settings(), loyalty: { earlyAccessEnabled: true, earlyAccessMinimumTier: "Gold" } } });
    await assert.rejects(
        verify(body([{ variantId: coffeeID, quantity: 1 }], 10), "customer@example.com", { tier: "Silver" }),
        (error) => error instanceof CheckoutPricingError && error.code === "LIMITED_LOT_EARLY_ACCESS"
    );
    const allowed = await verify(body([{ variantId: coffeeID, quantity: 1 }], 10), "customer@example.com", { tier: "Gold" });
    assert.equal(allowed.subtotal, 8);
});

test("prepaid Coffee Club prices three shipments with a 10 percent saving and paid delivery each time", async () => {
    const verify = service({ nodes: [node(coffeeID, "4.000")] });
    const result = await verify(body(
        [{ variantId: coffeeID, quantity: 1 }],
        16.8,
        { coffeeClub: { shipmentCount: 3, intervalWeeks: 4, termsAccepted: true } }
    ), "customer@example.com");

    assert.equal(result.subtotal, 12);
    assert.equal(result.discount, 1.2);
    assert.equal(result.shipping, 6);
    assert.equal(result.total, 16.8);
    assert.deepEqual(result.coffeeClub, { shipmentCount: 3, intervalWeeks: 4, discountPercent: 10 });
    assert.equal(result.items[0].quantity, 3);
});

test("Coffee Club accepts coffee products identified by the catalog title or tags", async () => {
    const titleIdentifiedCoffee = node(coffeeID, "4.000", {
        displayName: "Ethiopia Hambela",
        product: {
            title: "Ethiopia Hambela",
            productType: "Coffee",
            tags: ["single-origin"],
            collections: { nodes: [] }
        }
    });
    const verify = service({ nodes: [titleIdentifiedCoffee] });
    const result = await verify(body(
        [{ variantId: coffeeID, quantity: 1 }],
        16.8,
        { coffeeClub: { shipmentCount: 3, intervalWeeks: 4, termsAccepted: true } }
    ), "customer@example.com");

    assert.equal(result.coffeeClub.shipmentCount, 3);
});

test("Coffee Club accepts coffee capsules while excluding coffee equipment", async () => {
    const capsules = node(coffeeID, "4.000", {
        displayName: "Coffee Capsules",
        product: {
            title: "Coffee Capsules",
            productType: "Coffee capsules",
            collections: { nodes: [{ handle: "coffee-capsules" }] }
        }
    });
    const verify = service({ nodes: [capsules] });
    const result = await verify(body(
        [{ variantId: coffeeID, quantity: 1 }],
        16.8,
        { coffeeClub: { shipmentCount: 3, intervalWeeks: 4, termsAccepted: true } }
    ), "customer@example.com");

    assert.equal(result.coffeeClub.shipmentCount, 3);

    const equipment = node(coffeeID, "4.000", {
        displayName: "Coffee Scale",
        product: {
            title: "Coffee Scale",
            productType: "Coffee Equipment",
            collections: { nodes: [{ handle: "coffee-equipment" }] }
        }
    });
    await assert.rejects(
        service({ nodes: [equipment] })(body(
            [{ variantId: coffeeID, quantity: 1 }],
            16.8,
            { coffeeClub: { shipmentCount: 3, intervalWeeks: 4, termsAccepted: true } }
        ), "customer@example.com"),
        (error) => error.code === "COFFEE_CLUB_ITEMS_INVALID"
    );
});

test("Coffee Club checkout requires explicit prepaid terms acceptance", async () => {
    const verify = service({ nodes: [node(coffeeID, "4.000")] });
    await assert.rejects(
        verify(body(
            [{ variantId: coffeeID, quantity: 1 }],
            16.8,
            { coffeeClub: { shipmentCount: 3, intervalWeeks: 4 } }
        ), "customer@example.com"),
        (error) => error.code === "COFFEE_CLUB_TERMS_REQUIRED"
    );
});

test("office coffee plan accepts prepaid multi-bag bean shipments", async () => {
    const verify = service({ nodes: [node(coffeeID, "4.000", {
        product: {
            title: "Bahrain Office Coffee Beans",
            productType: "Coffee Beans",
            collections: { nodes: [{ handle: "coffee-beans" }] }
        }
    })] });
    const result = await verify(body(
        [{ variantId: coffeeID, quantity: 4 }],
        49.2,
        { coffeeClub: { planType: "office", shipmentCount: 3, intervalWeeks: 4, termsAccepted: true, officeDetails: { companyName: "Talla" } } }
    ), "office@example.com");

    assert.equal(result.coffeeClub.planType, "office");
    assert.equal(result.items[0].quantity, 12);

    await assert.rejects(
        verify(body(
            [{ variantId: coffeeID, quantity: 1 }],
            16.8,
            { coffeeClub: { planType: "office", shipmentCount: 3, intervalWeeks: 4, termsAccepted: true, officeDetails: { companyName: "Talla" } } }
        ), "office@example.com"),
        (error) => error.code === "COFFEE_CLUB_ITEMS_INVALID"
    );
});

test("office plan requires and safely bounds business order details", async () => {
    const verify = service({ nodes: [node(coffeeID, "4.000", {
        product: { title: "Bahrain Office Coffee Beans", productType: "Coffee Beans", collections: { nodes: [{ handle: "coffee-beans" }] } }
    })] });
    const request = { planType: "office", shipmentCount: 3, intervalWeeks: 4, termsAccepted: true };
    await assert.rejects(
        verify(body([{ variantId: coffeeID, quantity: 2 }], 25.2, { coffeeClub: request }), "office@example.com"),
        (error) => error.code === "COFFEE_CLUB_OFFICE_DETAILS_REQUIRED"
    );
    const result = await verify(body([{ variantId: coffeeID, quantity: 2 }], 27.6, {
        coffeeClub: { ...request, officeDetails: {
            companyName: "  Talla   Office  ",
            vatRegistrationNumber: "V".repeat(100),
            commercialRegistrationNumber: "CR-22",
            purchaseOrderReference: "PO-12"
        } }
    }), "office@example.com");
    assert.deepEqual(result.coffeeClub.officeDetails, {
        companyName: "Talla Office",
        vatRegistrationNumber: "V".repeat(80),
        commercialRegistrationNumber: "CR-22",
        purchaseOrderReference: "PO-12"
    });
});

test("Arabic coffee replenishment is distinct from the general bean plan", async () => {
    const qahwa = node(coffeeID, "4.000", {
        displayName: "Bahrain Qahwa",
        product: {
            title: "Bahrain Qahwa",
            productType: "Arabic Coffee",
            collections: { nodes: [{ handle: "arabic-coffee-beans" }] }
        }
    });
    const plan = { planType: "arabic-coffee", shipmentCount: 3, intervalWeeks: 4, termsAccepted: true };
    const result = await service({ nodes: [qahwa] })(body(
        [{ variantId: coffeeID, quantity: 1 }], 16.8,
        { coffeeClub: plan }
    ), "qahwa@example.com");
    assert.equal(result.coffeeClub.planType, "arabic-coffee");

    await assert.rejects(
        service({ nodes: [qahwa] })(body(
            [{ variantId: coffeeID, quantity: 1 }], 16.8,
            { coffeeClub: { ...plan, planType: "beans" } }
        ), "qahwa@example.com"),
        (error) => error.code === "COFFEE_CLUB_ITEMS_INVALID"
    );
});

test("equipment replenishment accepts consumables and rejects durable gear", async () => {
    const cleaner = node(coffeeID, "4.000", {
        displayName: "Espresso Machine Descaler",
        product: {
            title: "Espresso Machine Descaler",
            productType: "Coffee Equipment Consumable",
            collections: { nodes: [{ handle: "coffee-equipment" }] }
        }
    });
    const plan = { planType: "equipment", shipmentCount: 3, intervalWeeks: 12, termsAccepted: true };
    const valid = await service({ nodes: [cleaner] })(body(
        [{ variantId: coffeeID, quantity: 1 }], 16.8,
        { coffeeClub: plan }
    ), "equipment@example.com");
    assert.equal(valid.coffeeClub.planType, "equipment");

    const grinder = node(coffeeID, "4.000", {
        displayName: "Coffee Grinder",
        product: {
            title: "Coffee Grinder",
            productType: "Coffee Equipment",
            collections: { nodes: [{ handle: "coffee-equipment" }] }
        }
    });
    await assert.rejects(
        service({ nodes: [grinder] })(body(
            [{ variantId: coffeeID, quantity: 1 }], 16.8,
            { coffeeClub: plan }
        ), "equipment@example.com"),
        (error) => error.code === "COFFEE_CLUB_ITEMS_INVALID"
    );
});

test("dedicated filter replenishment accepts compatible coffee filter packs", async () => {
    const filterPack = node(coffeeID, "4.000", {
        displayName: "V60 Paper Filters",
        product: {
            title: "V60 Paper Filters",
            productType: "Coffee Equipment",
            collections: { nodes: [{ handle: "coffee-equipment" }] }
        }
    });
    const result = await service({ nodes: [filterPack] })(body(
        [{ variantId: coffeeID, quantity: 1 }],
        16.8,
        { coffeeClub: { planType: "filters", shipmentCount: 3, intervalWeeks: 12, termsAccepted: true } }
    ), "filters@example.com");

    assert.equal(result.coffeeClub.planType, "filters");
    assert.equal(result.items[0].quantity, 3);
});

test("Coffee Club uses admin-controlled plan values and can be switched off", async () => {
    const configuredSettings = {
        ...settings(),
        coffeeClub: { enabled: true, shipmentCount: 4, intervalWeeks: 3, discountPercent: 15 }
    };
    const result = await service({ nodes: [node(coffeeID, "4.000")], configuredSettings })(body(
        [{ variantId: coffeeID, quantity: 1 }],
        21.6,
        { coffeeClub: { shipmentCount: 4, intervalWeeks: 3, termsAccepted: true } }
    ), "customer@example.com");
    assert.deepEqual(result.coffeeClub, { shipmentCount: 4, intervalWeeks: 3, discountPercent: 15 });
    assert.equal(result.shipping, 8);
    assert.equal(result.total, 21.6);

    configuredSettings.coffeeClub.enabled = false;
    await assert.rejects(
        service({ nodes: [node(coffeeID, "4.000")], configuredSettings })(body(
            [{ variantId: coffeeID, quantity: 1 }],
            21.6,
            { coffeeClub: { shipmentCount: 4, intervalWeeks: 3, termsAccepted: true } }
        ), "customer@example.com"),
        (error) => error.code === "COFFEE_CLUB_UNAVAILABLE"
    );
});

test("Coffee Club rejects non-coffee products, vouchers, cash on delivery, and insufficient inventory", async () => {
    const coffee = node(coffeeID, "4.000");
    const drink = node(drinkID, "2.200");
    const coffeeClub = { shipmentCount: 3, intervalWeeks: 4, termsAccepted: true };

    await assert.rejects(
        service({ nodes: [drink] })(body([{ variantId: drinkID, quantity: 1 }], 11.94, { coffeeClub }), "customer@example.com"),
        (error) => error.code === "COFFEE_CLUB_ITEMS_INVALID"
    );
    await assert.rejects(
        service({ nodes: [coffee], voucher: { code: "BAG", reward: "Bag Discount" } })(body(
            [{ variantId: coffeeID, quantity: 1 }],
            16.8,
            { coffeeClub, voucherCode: "BAG" }
        ), "customer@example.com"),
        (error) => error.code === "PREPAID_VOUCHER_UNSUPPORTED"
    );
    await assert.rejects(
        service({ nodes: [coffee] })(body(
            [{ variantId: coffeeID, quantity: 1 }],
            16.8,
            { coffeeClub, paymentMethod: "cashOnDelivery" }
        ), "customer@example.com"),
        (error) => error.code === "COFFEE_CLUB_PREPAYMENT_REQUIRED"
    );
    await assert.rejects(
        service({ nodes: [node(coffeeID, "4.000", { inventoryQuantity: 2 })] })(body(
            [{ variantId: coffeeID, quantity: 1 }],
            16.8,
            { coffeeClub }
        ), "customer@example.com"),
        (error) => error.code === "CHECKOUT_PRODUCT_UNAVAILABLE"
    );
});

test("suspended coffees price as undiscounted, prepaid café-pass credits", async () => {
    const sponsoredPass = {
        creditCount: 3,
        termsAccepted: true
    };
    const verify = service({ nodes: [node(drinkID, "2.200")] });
    const result = await verify(body(
        [{ variantId: drinkID, quantity: 1 }],
        6.6,
        {
            fulfillmentMethod: "pickup",
            paymentMethod: "card",
            cafePass: sponsoredPass,
            suspendedCoffeePass: true
        }
    ), "sponsor@example.com");

    assert.equal(result.cafePass.creditCount, 3);
    assert.equal(result.cafePass.suspendedCoffee, true);
    assert.equal(result.items[0].quantity, 3);
    assert.equal(result.total, 6.6);
});

test("a named coffee gift charges for one drink and creates one redeemable credit", async () => {
    const verify = service({ nodes: [node(drinkID, "2.200")] });
    const result = await verify(body(
        [{ variantId: drinkID, quantity: 1 }],
        2.2,
        {
            fulfillmentMethod: "pickup",
            paymentMethod: "card",
            cafePass: { creditCount: 1, termsAccepted: true },
            suspendedCoffeePass: true,
            gift: { recipientName: "Mariam", message: "Coffee on me" }
        }
    ), "sender@example.com");

    assert.equal(result.cafePass.creditCount, 1);
    assert.equal(result.cafePass.giftedCoffee, true);
    assert.equal(result.items[0].quantity, 1);
    assert.equal(result.total, 2.2);
});

test("a named coffee gift cannot be expanded into a multi-credit pass", async () => {
    const verify = service({ nodes: [node(drinkID, "2.200")] });
    await assert.rejects(
        verify(body(
            [{ variantId: drinkID, quantity: 1 }],
            4.4,
            {
                fulfillmentMethod: "pickup",
                cafePass: { creditCount: 2, termsAccepted: true },
                suspendedCoffeePass: true,
                gift: { recipientName: "Mariam" }
            }
        ), "sender@example.com"),
        (error) => error instanceof CheckoutPricingError && error.code === "COFFEE_GIFT_INVALID"
    );
});

test("suspended coffees reject more credits than the supported pass limit", async () => {
    const verify = service({ nodes: [node(drinkID, "2.200")] });
    await assert.rejects(
        verify(body(
            [{ variantId: drinkID, quantity: 1 }],
            46.2,
            {
                fulfillmentMethod: "pickup",
                paymentMethod: "card",
                cafePass: { creditCount: 21, termsAccepted: true },
                suspendedCoffeePass: true
            }
        ), "sponsor@example.com"),
        (error) => error instanceof CheckoutPricingError && error.code === "CAFE_PASS_INVALID"
    );
});

test("tampered or stale client totals are rejected before payment", async () => {
    const verify = service({ nodes: [node(coffeeID, "4.500")] });
    await assert.rejects(
        verify(body([{ variantId: coffeeID, quantity: 2 }], 0.1), "customer@example.com"),
        (error) => error instanceof CheckoutPricingError
            && error.code === "CHECKOUT_TOTAL_CHANGED"
            && error.statusCode === 409
    );
});

test("a free-drink voucher discounts one eligible drink and is consumed after validation", async () => {
    let consumedCode = null;
    const voucher = { code: "FREE-DRINK", reward: "Free Drink" };
    const verify = service({
        nodes: [node(coffeeID, "4.500"), node(drinkID, "2.200")],
        voucher,
        onConsume: (code) => { consumedCode = code; }
    });
    const result = await verify(body([
        { variantId: coffeeID, quantity: 1 },
        { variantId: drinkID, quantity: 2 }
    ], 6.7, { voucherCode: voucher.code, fulfillmentMethod: "pickup", fulfillment: {} }), "customer@example.com");

    assert.equal(result.subtotal, 8.9);
    assert.equal(result.discount, 2.2);
    assert.equal(result.shipping, 0);
    assert.equal(result.total, 6.7);
    assert.equal(consumedCode, voucher.code);
});

test("GCC delivery uses verified Shopify weights and the configured tier", async () => {
    const verify = service({ nodes: [node(coffeeID, "4.500")] });
    const result = await verify(body(
        [{ variantId: coffeeID, quantity: 3 }],
        20.855,
        { fulfillment: { countryCode: "SA" } }
    ), "customer@example.com");

    assert.equal(result.subtotal, 14.85);
    assert.equal(result.discount, 0.495);
    assert.equal(result.shipping, 6.5);
    assert.equal(result.total, 20.855);
});

test("unavailable inventory is rejected", async () => {
    const verify = service({
        nodes: [node(coffeeID, "4.500", { inventoryQuantity: 1 })]
    });
    await assert.rejects(
        verify(body([{ variantId: coffeeID, quantity: 2 }], 11), "customer@example.com"),
        (error) => error.code === "CHECKOUT_PRODUCT_UNAVAILABLE" && error.statusCode === 409
    );
});

test("Shopify weight units are normalized to grams", () => {
    assert.equal(weightInGrams({ value: 0.5, unit: "KILOGRAMS" }), 500);
    assert.equal(Math.round(weightInGrams({ value: 1, unit: "POUNDS" })), 454);
    assert.equal(weightInGrams(null), null);
});

test("checkout records authoritative purchased options instead of client-supplied labels", async () => {
    const verify = service({ nodes: [node(coffeeID, "4.500", {
        title: "250g / Whole Bean",
        selectedOptions: [{ name: "Weight", value: "250g" }, { name: "Grind", value: "Whole Bean" }],
        product: { title: "Ethiopia Guji", productType: "Coffee Beans" }
    })] });
    const result = await verify(body([{ variantId: coffeeID, quantity: 1, variantTitle: "Fake size" }], 6.5), "customer@example.com");
    assert.equal(result.items[0].productTitle, "Ethiopia Guji");
    assert.equal(result.items[0].variantTitle, "250g / Whole Bean");
    assert.deepEqual(result.items[0].selectedOptions, [{ name: "Weight", value: "250g" }, { name: "Grind", value: "Whole Bean" }]);
    assert.equal(result.items[0].unitPrice, "BHD 4.500");
});


test("ineligible free-drink vouchers are rejected without consuming the reward", async () => {
    let consumed = false;
    const verify = service({
        nodes: [node(coffeeID, "4.500")],
        voucher: { code: "FREE-DRINK", reward: "Free Drink" },
        onConsume: () => { consumed = true; }
    });
    await assert.rejects(
        verify(body([{ variantId: coffeeID, quantity: 1 }], 6.5, { voucherCode: "FREE-DRINK" }), "customer@example.com"),
        (error) => error.code === "VOUCHER_NOT_APPLICABLE" && error.statusCode === 409
    );
    assert.equal(consumed, false);
});
