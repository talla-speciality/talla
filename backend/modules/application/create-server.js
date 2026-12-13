const { snapshotCheckoutOptions } = require("../commerce/order-item-options");
const { isEligibleDrink } = require("../commerce/checkout-pricing");
const { coffeeClubProductEligible } = require("../commerce/coffee-club-products");
const { validGiftToken } = require("../commerce/social-coffee-gifts");
const { createSocialCoffeeStore } = require("../commerce/social-coffee-store");
const { createEducationContentStore } = require("./education-content");
const { createEducationActivityService } = require("../loyalty/education-activity");
const { refundAmountForOrder, refundSettled } = require("../commerce/order-refund");
const { educationProgressComplete } = require("../loyalty/education-claim");
const { normalizeProfile, normalizeRoasterRecipe } = require("../brewing/espresso-community");
const { espressoMachineCatalog } = require("../brewing/espresso-machine-catalog");
const { recommendNextCup } = require("../discovery/next-cup-recommendations");
const { buildCoffeeInsights } = require("../discovery/coffee-insights");
const { createCoffeeConcierge } = require("../ai/coffee-concierge");
const path = require("path");

const loyaltyMutationLocks = new Map();
async function withLoyaltyMutationLock(key, work) {
    const previous = loyaltyMutationLocks.get(key) || Promise.resolve();
    let release;
    const current = new Promise((resolve) => { release = resolve; });
    const chain = previous.then(() => current);
    loyaltyMutationLocks.set(key, chain);
    await previous;
    try {
        return await work();
    } finally {
        release();
        if (loyaltyMutationLocks.get(key) === chain) loyaltyMutationLocks.delete(key);
    }
}

module.exports = function createServer(dependencies) {
    const {
        URL,
        accountRecordFromRow,
        accountsStorePath,
        activeCustomerSessionsForEmail,
        activeEventSettings,
        activeVouchersFor,
        addShopifyProductImage,
        addressRowToRecord,
        addressesFor,
        addressesStorePath,
        adminAnalyticsSummary,
        adminAppEmails,
        adminAuditLogsFor,
        adminAuditRowToRecord,
        adminCredentialsConfigured,
        adminCustomerDirectory,
        adminCoffeeMemorySummary,
        adminCustomerSummary,
        adminDirectory,
        adminNativePushDevices,
        adminOperationsSummary,
        adminOrderDetailPayload,
        adminOrderNotificationPayload,
        adminOrderStreamClients,
        adminPassword,
        adminPushDevicesStorePath,
        adminPushSubscriptions,
        adminPushSubscriptionsStorePath,
        adminSessionCookieAttributes,
        adminSessionCookieName,
        adminSessionHours,
        adminSessionSecret,
        adminSessions,
        adminUsername,
        adminUsers,
        adminUsersStorePath,
        alertInboxFor,
        alertInboxRowToRecord,
        alertInboxStorePath,
        alertsStorePath,
        allAccounts,
        allOrdersPayload,
        allPushDevices,
        allTasteMemoryPayload,
        allVouchersFor,
        allPromoCodes,
        allowedOrderStatuses,
        allowedTasteMemoryTags,
        announceNewAdminOrder,
        announcedAdminOrderIDs,
        apnsAdminBundleID,
        apnsBearerToken,
        apnsBearerTokenCache,
        apnsBearerTokenExpiresAt,
        apnsBundleID,
        apnsKeyID,
        apnsPrivateKeyBase64,
        apnsPrivateKeyCache,
        apnsPrivateKeyPath,
        apnsTeamID,
        apnsUseSandbox,
        appAttest,
        appAttestStorePath,
        appSettingsStorePath,
        applePaySettlementConfigured,
        applePaySettlementProvider,
        appleSignInClientID,
        appleSigningKeys,
        appleSigningKeysCache,
        appleSigningKeysFetchedAt,
        applyBenefitNotification,
        applyConfirmedMpgsPayment,
        applyRateLimit,
        applyShopifyEazyLocalEffects,
        approvedProductTypes,
        assertShopifyUserErrors,
        authenticateAdmin,
        authenticateCustomer,
        awardOrderBeans,
        awardOrderBeansWithClient,
        base64URLDecode,
        base64URLEncode,
        benefitAPIEndpoint,
        benefitClientPaymentStatus,
        benefitConfigured,
        benefitErrorURL,
        benefitGateway,
        benefitGatewayHostEnvironment,
        benefitNotificationStatus,
        benefitNotificationURL,
        benefitPathMatches,
        benefitPayConfiguration,
        benefitPayConfigured,
        benefitPayQueryErrorDetails,
        benefitPayTransactionIsPending,
        benefitPaymentError,
        benefitPaymentLocks,
        benefitPaymentRowToRecord,
        benefitPaymentsStorePath,
        benefitPublicError,
        benefitResourceKey,
        benefitResultPageHeaders,
        benefitResultState,
        benefitResultURL,
        benefitSuccessURL,
        benefitTranportalID,
        benefitTranportalPassword,
        bhdFils,
        buildCustomerExportCSV,
        buildCustomerTimeline,
        buildPasswordResetLink,
        buildVoucherRecord,
        redeemLoyaltyVoucher,
        reverseOrderBeans,
        campaignSettingsStorePath,
        cardPaymentLocks,
        cardPaymentRowToRecord,
        cardPaymentsStorePath,
        clearAdminSessionCookie,
        clientIPAddress,
        completedOrderStatuses,
        config,
        configureWebPush,
        confirmShopifyEazyPayment,
        consumePasswordResetTokenRecord,
        consumeVoucher,
        createAccountRecord,
        createAdminAuditLog,
        createCustomerOrderAction,
        birthdayProfileFor,
        saveBirthdayProfile,
        awardMonthlyMissionIfComplete,
        reservePickupSlot,
        executeShopifyOrderRefund,
        createAdminSession,
        createAdminVoucherRecord,
        createAdminPromoCode,
        createBenefitPayCheckStatusSignature,
        createBenefitPayReferenceID,
        createBenefitPendingPayment,
        createCustomerAccessToken,
        createCustomerSession,
        createMpgsTransactionID,
        createPasswordResetToken,
        createPasswordResetTokenRecord,
        createShopifyAdminProduct,
        createShopifyAppOrder,
        crypto,
        customerLibraryPayload,
        customerLibraryStorePath,
        communityRecipesStorePath,
        espressoCommunityStorePath,
        cuppingRecordsStorePath,
        socialCoffeeStorePath,
        customerPhoneForShopifyOrder,
        customerTokenHours,
        customerTokenSecret,
        customerTokensConfigured,
        dataDirectory,
        database,
        educationActivityStorePath,
        decodeBase64URL,
        defaultAppSettings,
        defaultCampaignSettings,
        defaultEventSettings,
        defaultHomeSettings,
        defaultLoyaltyPerks,
        defaultPassportSettings,
        deleteAccountRecord,
        deleteAdminCoffeeMemoryRecord,
        deleteAddress,
        deleteMatchingPendingCheckout,
        deleteShopifyAdminProduct,
        eazyConfiguration,
        eazyPay,
        emailFromAddress,
        emptyCustomerLibrary,
        encodeBase64URL,
        ensureAdminAccess,
        ensureLoyaltyAccount,
        ensureMobileAdminAccess,
        ensurePassSigningFiles,
        ensureShopifyEazyInvoice,
        ensureStoreFile,
        ensureWalletPassRecord,
        escapeHTML,
        escapeShellArgument,
        eventSettingsFromLegacyEid,
        eventsStorePath,
        execFileSync,
        exportCompletedOrderToShopify,
        exportWWDRCertificate,
        finalizeVerifiedShopifyEazyPayment,
        findBenefitPaymentByOrderID,
        findBenefitPaymentByResultToken,
        findBenefitPaymentByTrackID,
        findBenefitPaymentForBrowserReturn,
        findCardPayment,
        findCardPaymentByID,
        findCardPaymentByResultToken,
        findOrderByID,
        findPendingCardPayment,
        findShopifyEazyPayment,
        findShopifyEazyPaymentByGlobalTransactionID,
        findShopifyOrderByExportTag,
        findShopifyOrderExport,
        fs,
        gulfCoffeeMapStorePath,
        hashAdminPassword,
        adminGulfCoffeeRatings,
        aggregateGulfCoffeeRatings,
        gulfCoffeeDirectoryFor,
        gulfCoffeeEventRSVPSummary,
        gulfCoffeeEventRSVPsFor,
        normalizeGulfCoffeeMapStore,
        moderateGulfCoffeeRating,
        replaceGulfCoffeeDirectory,
        gulfCoffeeRatingsFor,
        saveGulfCoffeeRating,
        saveGulfCoffeeEventRSVP,
        generateVoucherCode,
        generateWalletPass,
        getAccountByAppleUserID,
        getAccountByEmail,
        getAdminSession,
        getAppSettings,
        getBearerToken,
        getCampaignSettings,
        getEventSettings,
        getHomeSettings,
        getLoyaltyAccount,
        getLoyaltyTransactions,
        getPassportSettings,
        googleMobileServices,
        hasPermission,
        hasLoyaltyTransaction,
        hashCustomerToken,
        hashPassword,
        hashResetToken,
        verifyPassword,
        homeSettingsStorePath,
        host,
        http,
        http2,
        isBenefitBrowserReturnPath,
        isEazyPayManualShopifyOrder,
        linkAppleUserIDToAccount,
        listShopifyAdminProducts,
        logRequest,
        loyaltyPayload,
        loyaltyPerksFor,
        loyaltyStorePath,
        loyaltyTransactionIDForOrder,
        managedProductBadgeTags,
        markAdminPushDeviceSent,
        markPushDeviceSent,
        markShopifyOrderAsPaid,
        markWalletPassUpdatedAndNotify,
        maskMpgsSessionID,
        maybeSendOpsAlert,
        memberIDFor,
        mergeCustomerLibraryRecords,
        mpgsConfiguration,
        mpgsGateway,
        mpgsResultIndicatorMatches,
        mpgsSessionResponse,
        mpgsTransactions,
        mutateCustomerLibrary,
        nextProductTags,
        nextRewardText,
        normalizeAPNSEnvironment,
        normalizeAppSettings,
        normalizeBenefitIdentifier,
        normalizeBenefitPayMPQRText,
        normalizeBrewJournalEntry,
        normalizeCampaignSettings,
        normalizeCardPaymentIdentifier,
        normalizeCountryCode,
        normalizeAddressDetails,
        normalizeCustomerProductIDs,
        normalizeDeviceToken,
        normalizeEmail,
        normalizeEventSettings,
        normalizeHomeSettings,
        normalizeOrderDetails,
        normalizeOrderStatus,
        normalizePassportSettings,
        normalizeShopifyOrderPhone,
        normalizeTallaPaymentID,
        normalizeTasteMemoryInput,
        normalizeTasteMemoryReaction,
        normalizeTasteMemoryTags,
        normalizeTelemetryBatch,
        normalizeTelemetryEvent,
        normalizeWebPushSubscription,
        normalizedBenefitPathname,
        numericOrderTotal,
        opsAlert429Threshold,
        opsAlert5xxThreshold,
        opsAlertCheckIntervalMs,
        opsAlertCooldownMinutes,
        opsAlertStateFor,
        opsAlertTimer,
        opsAlertWebhookURL,
        opsAlertWindowMinutes,
        opsAlertsConfigured,
        orderBeansFor,
        orderCurrency,
        orderPayloadWithRewardState,
        orderRowToRecord,
        orderStatusFromShopifyAdminOrder,
        orderStatusFromShopifyOrder,
        ordersPayload,
        ordersStorePath,
        ordersWithRewardState,
        os,
        parseAdminLogin,
        parseAuthenticatedCustomer,
        parseBenefitCallbackRequest,
        parseCookies,
        passportSettingsStorePath,
        passwordResetEmailConfigured,
        passwordResetTokenHours,
        passwordResetTokenIsValid,
        passwordResetTokensStorePath,
        path,
        persistCardPayment,
        persistShopifyEazyPayment,
        persistShopifyOrderExport,
        persistTelemetryEvent,
        port,
        preferAddressRecords,
        prepareShopifyEazyOrder,
        permissionForAdminRequest,
        previewVoucher,
        processShopifyOrderWebhook,
        productBadgeFromTags,
        profilePayload,
        pruneAdminSessions,
        prunePushDevice,
        pruneRateLimitBuckets,
        publicPaymentURL,
        publicShopifyEazyPayment,
        publishAdminOrderEvent,
        publishShopifyProduct,
        pushDeviceRowToRecord,
        pushDevicesForEmail,
        pushDevicesStorePath,
        queryBenefitPayTransaction,
        queueShopifyOrderExport,
        queueWalletPassUpdate,
        rateLimitBuckets,
        rateLimitMaxRequests,
        rateLimitWindowMs,
        readAPNSPrivateKey,
        readBody,
        readJSON,
        readRawBody,
        recentAdminAuditLogs,
        recordBenefitNotification,
        recordTelemetry,
        registerAdminNativePushDevice,
        registerPushDevice,
        registerWalletPassDevice,
        remotePushConfigured,
        remotePushPayload,
        removeAdminPushSubscription,
        removeStockAlert,
        removeWalletPushDevice,
        renderBenefitResultPage,
        renderClickToPayLaunch,
        renderMpgsResultPage,
        renderPasswordResetPage,
        requestBodyTooLargeError,
        requestLogRowToRecord,
        requestLoggingEnabled,
        requireOperationalPayment,
        resendAPIKey,
        resolveCustomerSession,
        revokeCustomerSession,
        rotateCustomerSession,
        revokeCustomerSessionByID,
        revokeCustomerSessionsForEmail,
        revokeVoucherRecord,
        rewardDetailsFor,
        runOpsAlertChecks,
        runtimeAppSettings,
        safeConfiguredBenefitURL,
        sampleOrderItems,
        sampleOrderTotal,
        sanitizedMpgsSessionStatus,
        saveAddress,
        saveAdminPushSubscription,
        saveAppSettings,
        saveCampaignSettings,
        saveDatabaseBrewJournalEntry,
        saveEventSettings,
        saveHomeSettings,
        savePassportSettings,
        saveTasteMemoryRecord,
        secureStringEqual,
        sendAPNsPushToDevice,
        sendAdminNativeNewOrderPush,
        sendAdminNewOrderPush,
        sendBenefitRedirectAcknowledgement,
        sendCampaignPushToAll,
        sendCoffeeClubStatusPush,
        sendHTML,
        sendJSON,
        sendOpsAlert,
        sendOrderReadyPush,
        sendOrderReadyPushIfNeeded,
        sendPasswordResetEmail,
        sendRemotePushToDevice,
        sendStockAlertPush,
        sendWalletPassPush,
        setAccountActiveState,
        setPreferredAddress,
        sha256Hex,
        shopifyAdminAPIVersion,
        shopifyAdminAccessToken,
        shopifyAdminConfigured,
        shopifyAdminGraphQLRequest,
        shopifyAdminOrderRecord,
        shopifyAdminProductPayload,
        shopifyAdminPublicationID,
        shopifyAdminShopDomain,
        shopifyEazyPaymentLocks,
        shopifyEazyPaymentRowToRecord,
        shopifyEazyPaymentsStorePath,
        shopifyOrderCreateInput,
        shopifyOrderExportLocks,
        shopifyOrderExportRowToRecord,
        shopifyOrderExportTag,
        shopifyOrderExportsStorePath,
        shopifyOrderPaymentGateways,
        shopifyOrderRecord,
        shopifyOrderTallaPaymentID,
        shopifyWebhookSecret,
        signCustomerTokenPayload,
        signSessionValue,
        startOpsAlertMonitor,
        stockAlertRowToRecord,
        stockAlertStatusFor,
        stockAlertsFor,
        storeVoucherRecord,
        syncLegacyEidCampaignToEvents,
        syncRecentShopifyOrdersForEmail,
        syncStockAlerts,
        synchronizeCoffeeRecords,
        tasteMemoryIDFor,
        tasteMemoryPayload,
        tasteMemoryRowToRecord,
        tasteMemoryStorePath,
        telemetryStorePath,
        tierFor,
        tierMeetsMinimum,
        timeSensitiveRemotePushTypes,
        timingSafeStringEqual,
        trimAlertInbox,
        unregisterAdminNativePushDevice,
        unregisterPushDevice,
        unregisterWalletPassDevice,
        updateAccountPasswordRecord,
        updateAccountProfileRecord,
        updateAccountRecord,
        updateBenefitPaymentInitiation,
        updateCardPaymentLifecycle,
        updateCardPaymentSessionVersion,
        updateLoyaltyAccount,
        updateOpsAlertState,
        updateOrderStatusAndAward,
        updateOrderStatusByID,
        updateCoffeeClubShipmentByID,
        redeemCafePassByOrderID,
        updateOrderStatusRecord,
        updateShopifyAdminProduct,
        updateShopifyProductInventory,
        updatedWalletPassesForDevice,
        upsertOrderRecord,
        upsertStockAlert,
        validWalletIdentifier,
        validateBenefitHostedPaymentURL,
        verifyAppleIdentityToken,
        verifyBenefitNotification,
        verifyCheckoutPricing,
        verifyConfirmedMpgsOrder,
        verifyEazyTransactionForShopifyPayment,
        verifyMpgsAuthenticationForPurchase,
        verifyShopifyWebhook,
        voucherRowToRecord,
        vouchersStorePath,
        wait,
        walletAuthorizationToken,
        walletPassArtworkDirectory,
        walletPassCertificateBase64,
        walletPassCertificatePassword,
        walletPassCertificatePath,
        walletPassRecordBySerial,
        walletPassTemplateDirectory,
        walletPassUpdateTimers,
        walletPassWWDRBase64,
        walletPassWWDRPath,
        walletPassWebServiceURL,
        walletPassesStorePath,
        walletPushCredentialsCache,
        walletPushDevicesForSerial,
        walletPushTLSCredentials,
        webPush,
        webPushConfigured,
        webPushVapidPrivateKey,
        webPushVapidPublicKey,
        webPushVapidSubject,
        withBenefitPaymentLock,
        withCardPaymentLock,
        withShopifyEazyPaymentLock,
        withShopifyOrderExportLock,
        writeDecodedSecret,
        writeJSON,
        writeWalletStampStrips
    } = dependencies;
    const educationContent = createEducationContentStore();
    const educationActivity = createEducationActivityService({
        database, readJSON, writeJSON, filePath: educationActivityStorePath,
        questionsFor: () => educationContent.read().questions
    });
    const coffeeConcierge = createCoffeeConcierge({ config });
    const socialCoffeeStore = createSocialCoffeeStore({ database, path: socialCoffeeStorePath, readJSON, writeJSON });
    const readSocialCoffeeStore = async (response) => {
        try { return await socialCoffeeStore.read(); }
        catch {
            sendJSON(response, 503, { error: "Social Coffee is temporarily unavailable." });
            return null;
        }
    };
    const mutateSocialCoffeeStore = async (response, change) => {
        try { return { value: await socialCoffeeStore.mutate(change) }; }
        catch {
            sendJSON(response, 503, { error: "Social Coffee is temporarily unavailable." });
            return null;
        }
    };

    const trimText = (value, maximumLength) => String(value || "").trim().slice(0, maximumLength);
    const isCoffeeQuestion = (question) => /coffee|espresso|brew|brewing|grind|grinder|bean|roast|roasting|v60|pour.?over|aeropress|chemex|kalita|origami|kettle|dripper|scale|barista|caffeine|decaf|latte|cappuccino|mocha|water|filter|dose|yield|extraction|قهوة|إسبريسو|تحضير|طحن|حبوب|تحميص|مقطرة|ميزان|كافيين|ماء/i.test(question);

    const researchCoffeeQuestion = async ({ question }) => {
        if (!config.openAIWebSearchEnabled || !config.openAIAPIKey) return null;
        const prompt = [
            `Customer coffee question: ${trimText(question, 1200)}`,
            "Answer only the coffee question asked and do not request unrelated personal information.",
            "Use web search only to verify current coffee, brewing, equipment, or manufacturer information. Prefer official manufacturer sources.",
            "Keep the answer under 100 words. If the question is not coffee-related, say briefly that you can help with coffee only.",
            "For normal V60 brewing, water is approximately 90–96°C; never state 205°C."
        ].join("\n\n");
        const response = await fetch("https://api.openai.com/v1/responses", {
            method: "POST",
            headers: { "Authorization": `Bearer ${config.openAIAPIKey}`, "Content-Type": "application/json" },
            body: JSON.stringify({ model: config.openAIWebSearchModel, tools: [{ type: "web_search_preview", search_context_size: "low" }], input: prompt, max_output_tokens: 260 })
        });
        if (!response.ok) {
            const error = new Error(`OPENAI_WEB_SEARCH_${response.status}`);
            error.statusCode = response.status;
            throw error;
        }
        const payload = await response.json();
        const answer = typeof payload.output_text === "string" ? payload.output_text.trim() : (payload.output || [])
            .flatMap((item) => item.content || [])
            .map((item) => item.text || item.value || "")
            .filter(Boolean)
            .join("\n")
            .trim();
        if (!answer) throw new Error("OPENAI_WEB_SEARCH_EMPTY");
        const sources = [];
        for (const item of payload.output || []) for (const content of item.content || []) for (const annotation of content.annotations || []) {
            const url = annotation.url || annotation?.url_citation?.url;
            if (url && /^https:\/\//i.test(url) && !sources.some((source) => source.url === url)) {
                sources.push({ url, title: trimText(annotation.title || annotation?.url_citation?.title || url, 120) });
            }
        }
        return { answer, sources: sources.slice(0, 5) };
    };
    const publicSocialCoffeeGroup = (group) => ({
        id: group.id,
        name: group.name,
        hostName: group.hostName,
        participants: (Array.isArray(group.participants) ? group.participants : []).map(({ name }) => ({ name })),
        status: group.status,
        items: (Array.isArray(group.items) ? group.items : []).map(({ id, participantName, productID, variantID, quantity, createdAt }) => ({ id, participantName, productID, variantID, quantity, createdAt })),
        createdAt: group.createdAt,
        expiresAt: group.expiresAt,
        closedAt: group.closedAt
    });
    const removeSocialCoffeeAccountData = async (email) => socialCoffeeStore.mutate((store) => {
        let changed = false;
        if (store.customers[email]) { delete store.customers[email]; changed = true; }
        for (const [id, group] of Object.entries(store.groups)) {
            if (group.hostEmail === email) { delete store.groups[id]; changed = true; continue; }
            const members = (Array.isArray(group.memberEmails) ? group.memberEmails : []).filter((member) => member !== email);
            const participants = (Array.isArray(group.participants) ? group.participants : []).filter((person) => person.email !== email);
            const items = (Array.isArray(group.items) ? group.items : []).filter((item) => item.participantEmail !== email);
            if (members.length !== (group.memberEmails || []).length || participants.length !== (group.participants || []).length || items.length !== (group.items || []).length) {
                group.memberEmails = members; group.participants = participants; group.items = items; changed = true;
            }
        }
        return { changed, result: changed };
    });

    return http.createServer(async (request, response) => {
    const startedAt = Date.now();
    response.on("finish", () => {
        void logRequest({
            request,
            statusCode: response.statusCode,
            startedAt,
            accountEmail: request.authenticatedCustomerEmail || null
        });
    });

    if (!request.url) {
        sendJSON(response, 400, { error: "Missing URL" });
        return;
    }

    if (!applyRateLimit(request, response)) {
        return;
    }

    if (request.method === "OPTIONS") {
        sendJSON(response, 204, {});
        return;
    }

    const url = new URL(request.url, `http://${host}:${port}`);

    if (request.method === "POST" && url.pathname === "/telemetry/events") {
        try {
            const body = await readBody(request, 131_072);
            const events = normalizeTelemetryBatch(body);
            if (events.length === 0) {
                sendJSON(response, 400, { error: "No valid telemetry events." });
                return;
            }
            for (const event of events) await persistTelemetryEvent(event, { database, fallbackPath: telemetryStorePath });
            sendJSON(response, 202, { accepted: events.length });
        } catch (error) {
            console.error("Telemetry ingestion failed:", error.code || error.message || "TELEMETRY_FAILED");
            sendJSON(response, 400, { error: "Invalid telemetry payload." });
        }
        return;
    }

    if (request.method === "GET" && url.pathname === "/app-attest/challenge") {
        try {
            const challenge = appAttest.issueChallenge({
                purpose: url.searchParams.get("purpose") || "assertion",
                method: url.searchParams.get("method") || "POST",
                path: url.searchParams.get("path") || ""
            });
            sendJSON(response, 200, { challenge });
        } catch (error) {
            sendJSON(response, 400, { error: error.message || "Unable to issue challenge" });
        }
        return;
    }

    if (request.method === "POST" && url.pathname === "/app-attest/register") {
        try {
            const body = await readBody(request, 1_000_000);
            if (!body.keyId || !body.challenge || !body.attestationObject) {
                sendJSON(response, 400, { error: "Missing App Attest registration fields" });
                return;
            }
            await appAttest.register(body);
            sendJSON(response, 201, { registered: true });
        } catch (error) {
            sendJSON(response, 401, { error: error.message || "App attestation failed" });
        }
        return;
    }

    let rawProtectedBody = "";
    try {
        rawProtectedBody = appAttest.protectedPaths.has(url.pathname)
            && request.headers["x-talla-play-integrity-token"]
            ? await readRawBody(request)
            : "";
    } catch (error) {
        sendJSON(response, error?.code === "REQUEST_BODY_TOO_LARGE" ? 413 : 400, {
            error: error?.code === "REQUEST_BODY_TOO_LARGE" ? "Request body too large" : "Invalid request body"
        });
        return;
    }
    const appAttestResult = await appAttest.verifyRequest(request, url.pathname, rawProtectedBody);
    if (!appAttestResult.allowed) {
        sendJSON(response, 401, { error: appAttestResult.error || "App Attest verification failed" });
        return;
    }

    if (request.method === "POST" && url.pathname === "/ai/research") {
        try {
            const body = await readBody(request, 16_384);
            const question = trimText(body.question, 1200);
            if (!question || !isCoffeeQuestion(question)) {
                sendJSON(response, 400, { error: "A coffee-related question is required." });
                return;
            }
            const result = await researchCoffeeQuestion({ question });
            if (!result) {
                sendJSON(response, 503, { error: "AI web research is not configured." });
                return;
            }
            sendJSON(response, 200, { ...result, usedWebSearch: true }, { "Cache-Control": "no-store" });
        } catch (error) {
            console.error("AI web research failed:", error.code || error.message || "AI_WEB_RESEARCH_FAILED");
            sendJSON(response, error.statusCode === 429 ? 429 : 503, { error: "AI web research is temporarily unavailable." });
        }
        return;
    }

    if (request.method === "POST" && url.pathname === "/ai/coffee-concierge") {
        try {
            const body = await readBody(request, 32_768);
            const question = trimText(body.question, 1200);
            const context = trimText(body.context, 4000);
            if (!question || !isCoffeeQuestion(question)) {
                sendJSON(response, 400, { error: "A coffee-related question is required." });
                return;
            }
            const result = await coffeeConcierge.ask({ question, context });
            sendJSON(response, 200, {
                answer: result.answer,
                model: "coffee-ai-v1",
                source: "talla-local-model",
                usedUserContext: Boolean(context)
            }, { "Cache-Control": "no-store" });
        } catch (error) {
            console.error("Coffee Concierge failed:", error.code || error.message || "COFFEE_AI_FAILED");
            sendJSON(response, 503, { error: "Coffee Concierge is temporarily unavailable." });
        }
        return;
    }

    const walletPathParts = url.pathname.split("/").filter(Boolean);
    if (walletPathParts[0] === "wallet" && walletPathParts[1] === "v1") {
        try {
            if (request.method === "POST"
                && walletPathParts[2] === "devices"
                && walletPathParts[4] === "registrations"
                && walletPathParts.length === 7) {
                const [, , , deviceLibraryIdentifier, , passTypeIdentifier, serialNumber] = walletPathParts;
                if (![deviceLibraryIdentifier, passTypeIdentifier, serialNumber].every((value) => validWalletIdentifier(value))) {
                    response.writeHead(400).end();
                    return;
                }
                const passRecord = await walletPassRecordBySerial(passTypeIdentifier, serialNumber);
                if (!passRecord || !secureStringEqual(walletAuthorizationToken(request), passRecord.authenticationToken)) {
                    response.writeHead(401).end();
                    return;
                }
                const body = await readBody(request, 16_384);
                const pushToken = normalizeDeviceToken(body.pushToken);
                if (!pushToken) {
                    response.writeHead(400).end();
                    return;
                }
                const created = await registerWalletPassDevice({
                    deviceLibraryIdentifier,
                    pushToken,
                    serialNumber
                });
                response.writeHead(created ? 201 : 200).end();
                return;
            }

            if (request.method === "DELETE"
                && walletPathParts[2] === "devices"
                && walletPathParts[4] === "registrations"
                && walletPathParts.length === 7) {
                const [, , , deviceLibraryIdentifier, , passTypeIdentifier, serialNumber] = walletPathParts;
                if (![deviceLibraryIdentifier, passTypeIdentifier, serialNumber].every((value) => validWalletIdentifier(value))) {
                    response.writeHead(400).end();
                    return;
                }
                const passRecord = await walletPassRecordBySerial(passTypeIdentifier, serialNumber);
                if (!passRecord || !secureStringEqual(walletAuthorizationToken(request), passRecord.authenticationToken)) {
                    response.writeHead(401).end();
                    return;
                }
                await unregisterWalletPassDevice(deviceLibraryIdentifier, serialNumber);
                response.writeHead(200).end();
                return;
            }

            if (request.method === "GET"
                && walletPathParts[2] === "devices"
                && walletPathParts[4] === "registrations"
                && walletPathParts.length === 6) {
                const [, , , deviceLibraryIdentifier, , passTypeIdentifier] = walletPathParts;
                if (![deviceLibraryIdentifier, passTypeIdentifier].every((value) => validWalletIdentifier(value))) {
                    response.writeHead(400).end();
                    return;
                }
                const updated = await updatedWalletPassesForDevice(
                    deviceLibraryIdentifier,
                    passTypeIdentifier,
                    url.searchParams.get("passesUpdatedSince")
                );
                if (updated.serialNumbers.length === 0) {
                    response.writeHead(204).end();
                    return;
                }
                sendJSON(response, 200, {
                    serialNumbers: updated.serialNumbers,
                    lastUpdated: String(updated.lastUpdated)
                }, { "Cache-Control": "no-store" });
                return;
            }

            if (request.method === "GET"
                && walletPathParts[2] === "passes"
                && walletPathParts.length === 5) {
                const [, , , passTypeIdentifier, serialNumber] = walletPathParts;
                if (![passTypeIdentifier, serialNumber].every((value) => validWalletIdentifier(value))) {
                    response.writeHead(400).end();
                    return;
                }
                const passRecord = await walletPassRecordBySerial(passTypeIdentifier, serialNumber);
                if (!passRecord || !secureStringEqual(walletAuthorizationToken(request), passRecord.authenticationToken)) {
                    response.writeHead(401).end();
                    return;
                }
                const generatedPass = await generateWalletPass(passRecord.email);
                response.writeHead(200, {
                    "Content-Type": "application/vnd.apple.pkpass",
                    "Content-Length": fs.statSync(generatedPass.path).size,
                    "Last-Modified": new Date().toUTCString(),
                    "Cache-Control": "no-store"
                });
                const stream = fs.createReadStream(generatedPass.path);
                stream.on("close", () => generatedPass.cleanup());
                stream.on("error", () => generatedPass.cleanup());
                stream.pipe(response);
                return;
            }

            if (request.method === "POST" && walletPathParts[2] === "log" && walletPathParts.length === 3) {
                const body = await readBody(request, 32_768);
                const logCount = Array.isArray(body.logs) ? Math.min(body.logs.length, 50) : 0;
                if (logCount > 0) {
                    console.warn(`Apple Wallet reported ${logCount} pass update log entr${logCount === 1 ? "y" : "ies"}.`);
                }
                response.writeHead(200).end();
                return;
            }
        } catch (error) {
            console.error("Apple Wallet web service request failed:", error.code || error.message || "WALLET_SERVICE_FAILED");
            response.writeHead(error.code === "REQUEST_BODY_TOO_LARGE" ? 413 : 500).end();
            return;
        }
    }

    if (request.method === "GET" && url.pathname === "/health") {
        try {
            if (database.isEnabled()) await database.query("SELECT 1 AS healthy");
            sendJSON(response, 200, { status: "ok", database: database.isEnabled() ? "ok" : "disabled" });
        } catch {
            sendJSON(response, 503, { status: "degraded", database: "unavailable" });
        }
        return;
    }

    if (request.method === "GET" && url.pathname === "/password-reset") {
        sendHTML(response, 200, renderPasswordResetPage(url.searchParams.get("token") || ""));
        return;
    }

    if (request.method === "GET" && (url.pathname === "/admin" || url.pathname === "/admin/")) {
        if (!adminCredentialsConfigured()) {
            sendJSON(response, 503, { error: "Admin credentials are not configured." });
            return;
        }

        const adminPagePath = path.join(adminDirectory, "index.html");
        if (!fs.existsSync(adminPagePath)) {
            sendJSON(response, 404, { error: "Admin dashboard not found." });
            return;
        }

        sendHTML(response, 200, fs.readFileSync(adminPagePath, "utf8"), {
            "Cache-Control": "no-store, no-cache, must-revalidate",
            Pragma: "no-cache",
            Expires: "0"
        });
        return;
    }

    if (request.method === "GET" && ["/admin/manifest.webmanifest", "/admin/sw.js", "/admin/icon.svg"].includes(url.pathname)) {
        const fileName = path.basename(url.pathname);
        const filePath = path.join(adminDirectory, fileName);
        if (!fs.existsSync(filePath)) {
            sendJSON(response, 404, { error: "Admin app asset not found." });
            return;
        }
        const contentTypes = {
            ".webmanifest": "application/manifest+json; charset=utf-8",
            ".js": "application/javascript; charset=utf-8",
            ".svg": "image/svg+xml; charset=utf-8"
        };
        response.writeHead(200, {
            "Content-Type": contentTypes[path.extname(filePath)] || "application/octet-stream",
            "Cache-Control": fileName === "sw.js" ? "no-cache" : "public, max-age=3600"
        });
        response.end(fs.readFileSync(filePath));
        return;
    }

    if (request.method === "GET" && url.pathname === "/campaigns/eid") {
        sendJSON(response, 200, await getCampaignSettings());
        return;
    }

    if (request.method === "GET" && url.pathname === "/app/events") {
        sendJSON(response, 200, activeEventSettings(await getEventSettings()));
        return;
    }

    if (request.method === "GET" && url.pathname === "/app/home-settings") {
        sendJSON(response, 200, await getHomeSettings());
        return;
    }

    if (request.method === "GET" && url.pathname === "/app/passport-settings") {
        sendJSON(response, 200, await getPassportSettings(), { "Cache-Control": "no-store, no-cache, must-revalidate" });
        return;
    }

    if (request.method === "GET" && url.pathname === "/app/settings") {
        sendJSON(response, 200, await getAppSettings(), { "Cache-Control": "no-store, no-cache, must-revalidate" });
        return;
    }

    if (request.method === "GET" && url.pathname === "/recommendations/next-cup") {
        try {
            const authenticated = parseAuthenticatedCustomer(request, response);
            if (!authenticated) return;
            const customer = await resolveCustomerSession(authenticated, response);
            if (!customer) return;
            const [tasteMemory, library, orders, products, coffeeRecordResult] = await Promise.all([
                tasteMemoryPayload(customer.email),
                customerLibraryPayload(customer.email),
                ordersPayload(customer.email),
                listShopifyAdminProducts(250),
                database?.isEnabled?.() ? database.query(
                    `SELECT entity_type, record_id, payload FROM coffee_records
                     WHERE email = $1 AND entity_type = 'purchasedCoffee' AND deleted_at IS NULL
                     ORDER BY updated_at DESC LIMIT 200`,
                    [customer.email]
                ) : Promise.resolve({ rows: [] })
            ]);
            const coffeeInsights = buildCoffeeInsights({
                records: coffeeRecordResult.rows,
                orders,
                now: new Date()
            });
            const result = recommendNextCup({
                products,
                tasteMemory,
                brewJournal: library.brewJournal,
                orders,
                coffeeInsights,
                query: url.searchParams.get("q") || "",
                maxResults: url.searchParams.get("limit") || 3
            });
            sendJSON(response, 200, result, { "Cache-Control": "private, max-age=60" });
        } catch (error) {
            console.error("Next-cup recommendation failed:", error);
            sendJSON(response, 503, { error: "Next-cup recommendations are temporarily unavailable." });
        }
        return;
    }

    if (request.method === "POST" && url.pathname === "/recommendations/next-cup/feedback") {
        try {
            const body = await readBody(request, 16_384);
            const authenticated = parseAuthenticatedCustomer(request, response);
            if (!authenticated) return;
            const customer = await resolveCustomerSession(authenticated, response);
            if (!customer) return;
            const productID = trimText(body.productID || body.productId, 240);
            const action = ["view", "brew", "buy", "save", "reorder", "dismiss"].includes(body.action) ? body.action : "view";
            if (!productID) {
                sendJSON(response, 400, { error: "productID is required." });
                return;
            }
            void recordTelemetry({
                id: `next_cup_${crypto.randomUUID()}`,
                eventName: `recommendation_${action}`,
                category: "analytics",
                platform: trimText(body.platform, 20) || "backend",
                anonymousId: `account:${crypto.createHash("sha256").update(customer.email).digest("hex").slice(0, 24)}`,
                sessionId: trimText(body.sessionID || body.sessionId, 128) || `recommendation:${productID}`,
                appVersion: trimText(body.appVersion, 40) || "server",
                occurredAt: new Date().toISOString(),
                properties: { productID, action }
            }, customer.email).catch((error) => console.error("Recommendation telemetry failed:", error.code || error.message || "TELEMETRY_FAILED"));
            sendJSON(response, 202, { accepted: true });
        } catch (error) {
            sendJSON(response, 400, { error: "Invalid recommendation feedback payload." });
        }
        return;
    }

    if (request.method === "GET" && url.pathname === "/gulf-coffee-map") {
        const store = normalizeGulfCoffeeMapStore(readJSON(gulfCoffeeMapStorePath));
        sendJSON(response, 200, {
            directory: gulfCoffeeDirectoryFor(store),
            ratings: aggregateGulfCoffeeRatings(store)
        }, { "Cache-Control": "public, max-age=60" });
        return;
    }

    if (request.method === "GET" && url.pathname === "/gulf-coffee-map/ratings/summary") {
        const store = normalizeGulfCoffeeMapStore(readJSON(gulfCoffeeMapStorePath));
        sendJSON(response, 200, { ratings: aggregateGulfCoffeeRatings(store) }, { "Cache-Control": "public, max-age=60" });
        return;
    }

    if (request.method === "GET" && url.pathname === "/gulf-coffee-map/reviews") {
        const store = normalizeGulfCoffeeMapStore(readJSON(gulfCoffeeMapStorePath));
        sendJSON(response, 200, { reviews: publicGulfCoffeeReviews(store) }, { "Cache-Control": "public, max-age=60" });
        return;
    }

    if (request.method === "POST" && ["/shopify/webhooks/orders", "/webhooks/shopify/orders-create"].includes(url.pathname)) {
        try {
            const rawBody = await readRawBody(request, 262_144);
            if (!verifyShopifyWebhook(rawBody, request.headers["x-shopify-hmac-sha256"])) {
                sendJSON(response, 401, { error: "Invalid Shopify webhook signature." });
                return;
            }

            const shopifyOrder = JSON.parse(rawBody.toString("utf8"));
            const topic = request.headers["x-shopify-topic"] || "";
            const result = await processShopifyOrderWebhook(shopifyOrder, topic);
            sendJSON(response, 200, result);
            if (result.eazyTallaPaymentId) {
                void ensureShopifyEazyInvoice(result.eazyTallaPaymentId).catch((error) => {
                    console.error(`[PAYMENT_FAILED] payment=${result.eazyTallaPaymentId} stage=invoice_background code=${error.code || error.message || "EAZY_CREATE_FAILED"}`);
                });
            }
        } catch (error) {
            const statusCode = error.code === "REQUEST_BODY_TOO_LARGE" ? 413 : 400;
            sendJSON(response, statusCode, { error: statusCode === 413 ? "Shopify webhook payload is too large." : "Invalid Shopify webhook payload." });
        }
        return;
    }

    if (request.method === "POST" && url.pathname === "/api/payments/eazy/shopify/session") {
        try {
            const body = await readBody(request, 16_384);
            const authenticated = parseAuthenticatedCustomer(request, response);
            if (!authenticated) return;
            const customer = await resolveCustomerSession(authenticated, response);
            if (!customer) return;
            const tallaPaymentId = normalizeTallaPaymentID(body.tallaPaymentId);
            if (!tallaPaymentId) {
                sendJSON(response, 400, { error: "A valid Talla payment ID is required." });
                return;
            }
            const payment = await withShopifyEazyPaymentLock(tallaPaymentId, async () => {
                const existing = await findShopifyEazyPayment(tallaPaymentId);
                if (existing && existing.email !== normalizeEmail(customer.email)) {
                    throw eazyPay.paymentError("PAYMENT_OWNERSHIP_MISMATCH", 403, "This payment does not belong to the authenticated customer.");
                }
                return existing || persistShopifyEazyPayment({
                    tallaPaymentId,
                    email: customer.email,
                    status: "CREATED",
                    createdAt: new Date().toISOString()
                });
            });
            sendJSON(response, 201, publicShopifyEazyPayment(payment));
        } catch (error) {
            const statusCode = error.code === "REQUEST_BODY_TOO_LARGE" ? 413 : (error.statusCode || 400);
            sendJSON(response, statusCode, { error: statusCode >= 500 ? "Payment setup is temporarily unavailable." : (error.message || "Invalid payment session request.") });
        }
        return;
    }

    if (request.method === "GET" && url.pathname === "/api/payments/eazy/shopify/status") {
        const authenticated = parseAuthenticatedCustomer(request, response);
        if (!authenticated) return;
        const customer = await resolveCustomerSession(authenticated, response);
        if (!customer) return;
        const tallaPaymentId = normalizeTallaPaymentID(url.searchParams.get("tallaPaymentId"));
        if (!tallaPaymentId) {
            sendJSON(response, 400, { error: "A valid Talla payment ID is required." });
            return;
        }
        let payment = await findShopifyEazyPayment(tallaPaymentId);
        if (!payment) {
            sendJSON(response, 404, { error: "Payment was not found." });
            return;
        }
        if (payment.email !== normalizeEmail(customer.email)) {
            sendJSON(response, 403, { error: "This payment does not belong to the authenticated customer." });
            return;
        }
        try {
            if (!payment.eazyPaymentUrl && payment.shopifyOrderId && !["PAID", "CANCELLED"].includes(payment.status)) {
                payment = await ensureShopifyEazyInvoice(tallaPaymentId);
            }
            if (payment.eazyGlobalTransactionId && !["PAID", "CANCELLED"].includes(payment.status)) {
                payment = await confirmShopifyEazyPayment(tallaPaymentId);
            }
        } catch (error) {
            console.error(`[PAYMENT_FAILED] payment=${tallaPaymentId} stage=status_refresh code=${error.code || error.message || "PAYMENT_REFRESH_FAILED"}`);
            payment = await findShopifyEazyPayment(tallaPaymentId);
        }
        sendJSON(response, 200, publicShopifyEazyPayment(payment));
        return;
    }

    if (request.method === "POST" && url.pathname === "/webhooks/eazypay") {
        try {
            const rawBody = await readRawBody(request, 65_536);
            const text = rawBody.toString("utf8");
            let payload;
            if (String(request.headers["content-type"] || "").toLowerCase().includes("application/json")) {
                payload = JSON.parse(text);
            } else {
                payload = Object.fromEntries(new URLSearchParams(text).entries());
            }
            const globalTransactionId = eazyPay.extractGlobalTransactionID(payload);
            if (!globalTransactionId) {
                sendJSON(response, 400, { error: "A valid EazyPay transaction ID is required." });
                return;
            }
            const payment = await findShopifyEazyPaymentByGlobalTransactionID(globalTransactionId);
            if (!payment) {
                sendJSON(response, 400, { error: "Unknown EazyPay transaction." });
                return;
            }
            console.info(`[EAZYPAY_WEBHOOK_RECEIVED] payment=${payment.tallaPaymentId} transaction=${globalTransactionId}`);
            sendJSON(response, 200, { received: true });
            // TODO: Add EazyPay webhook signature verification when EazyPay supplies its header and signing specification.
            // The notification is never trusted as payment proof; confirmation always uses EazyPay's Query API below.
            void confirmShopifyEazyPayment(payment.tallaPaymentId).catch((error) => {
                console.error(`[PAYMENT_FAILED] payment=${payment.tallaPaymentId} stage=eazypay_query code=${error.code || error.message || "EAZY_QUERY_FAILED"}`);
            });
        } catch (error) {
            const statusCode = error.code === "REQUEST_BODY_TOO_LARGE" ? 413 : 400;
            sendJSON(response, statusCode, { error: statusCode === 413 ? "EazyPay webhook payload is too large." : "Malformed EazyPay webhook." });
        }
        return;
    }

    if (request.method === "GET" && url.pathname === "/education-content") {
        const content = educationContent.read();
        sendJSON(response, 200, {
            ...content,
            questions: content.questions.map(({ id, prompt, options }) => ({ id, prompt, options }))
        }, { "Cache-Control": "no-store" });
        return;
    }

    if (request.method === "GET" && url.pathname === "/admin/api/education-content") {
        const admin = ensureAdminAccess(request, response);
        if (!admin) return;
        if (!hasPermission(admin, "admin:read")) { sendJSON(response, 403, { error: "Admin permission required: admin:read." }); return; }
        sendJSON(response, 200, educationContent.read(), { "Cache-Control": "no-store" });
        return;
    }

    if (request.method === "POST" && url.pathname === "/admin/api/education-content") {
        const admin = ensureAdminAccess(request, response);
        if (!admin) return;
        if (!hasPermission(admin, "catalog:write")) { sendJSON(response, 403, { error: "Admin permission required: catalog:write." }); return; }
        try {
            const saved = educationContent.write(await readBody(request));
            await createAdminAuditLog({ adminUser: admin.username, action: "education_content_updated", targetEmail: null, detail: "Updated coffee education content", metadata: { questionCount: saved.questions.length } });
            sendJSON(response, 200, saved, { "Cache-Control": "no-store" });
        } catch (error) { sendJSON(response, 400, { error: error.message || "Could not save education content." }); }
        return;
    }

    if (request.method === "GET" && url.pathname === "/admin/orders") {
        const admin = await ensureMobileAdminAccess(request, response);
        if (!admin) {
            return;
        }
        if (!hasPermission(admin, "admin:read")) {
            sendJSON(response, 403, { error: "Admin permission required: admin:read." });
            return;
        }

        sendJSON(response, 200, await allOrdersPayload());
        return;
    }

    if (request.method === "POST" && url.pathname === "/admin/orders/status") {
        const admin = await ensureMobileAdminAccess(request, response);
        if (!admin) {
            return;
        }
        if (!hasPermission(admin, "orders:write")) {
            sendJSON(response, 403, { error: "Admin permission required: orders:write." });
            return;
        }

        try {
            const body = await readBody(request);
            const orderID = String(body.orderID || body.id || "").trim();
            const status = normalizeOrderStatus(body.status);

            if (!orderID || !status) {
                sendJSON(response, 400, { error: "Provide an orderID and valid status." });
                return;
            }

            const order = await updateOrderStatusByID(orderID, status);
            if (!order) {
                sendJSON(response, 404, { error: "Order not found." });
                return;
            }

            await createAdminAuditLog({
                adminUser: admin.username,
                action: "mobile_order_status_updated",
                targetEmail: order.email,
                detail: `Updated order ${orderID} to ${status} from the app`,
                metadata: {
                    orderID,
                    status
                }
            });

            const pushResult = await sendOrderReadyPushIfNeeded(status, order);
            sendJSON(response, 200, { orders: await allOrdersPayload(), push: pushResult });
        } catch (error) {
            sendJSON(response, 400, { error: "Invalid order update payload." });
        }
        return;
    }

    if (request.method === "POST" && url.pathname === "/admin/orders/notify-ready") {
        const admin = await ensureMobileAdminAccess(request, response);
        if (!admin) {
            return;
        }
        if (!hasPermission(admin, "orders:write")) {
            sendJSON(response, 403, { error: "Admin permission required: orders:write." });
            return;
        }

        try {
            const body = await readBody(request);
            const orderID = String(body.orderID || body.id || "").trim();

            if (!orderID) {
                sendJSON(response, 400, { error: "Provide an orderID." });
                return;
            }

            const order = await findOrderByID(orderID);
            if (!order) {
                sendJSON(response, 404, { error: "Order not found." });
                return;
            }

            const pushResult = await sendOrderReadyPush(order.email, order);
            await createAdminAuditLog({
                adminUser: admin.username,
                action: "mobile_order_ready_notification_sent",
                targetEmail: order.email,
                detail: `Sent ready notification for order ${orderID}`,
                metadata: {
                    orderID,
                    configured: pushResult.configured,
                    targetCount: pushResult.targetCount,
                    sentCount: pushResult.sentCount
                }
            });

            sendJSON(response, 200, {
                status: "ok",
                order,
                push: pushResult
            });
        } catch (error) {
            sendJSON(response, 400, { error: "Invalid ready notification payload." });
        }
        return;
    }

    if (url.pathname.startsWith("/admin/api/")) {
        if (request.method === "GET" && url.pathname === "/admin/api/session") {
            if (!adminCredentialsConfigured()) {
                sendJSON(response, 503, { error: "Admin credentials are not configured." });
                return;
            }

            const session = getAdminSession(request);
            if (!session) {
                sendJSON(response, 200, { authenticated: false });
                return;
            }

            sendJSON(response, 200, {
                authenticated: true,
                username: session.username,
                role: session.role,
                permissions: session.permissions,
                expiresAt: new Date(session.expiresAt).toISOString()
            });
            return;
        }

        if (request.method === "POST" && url.pathname === "/admin/api/login") {
            try {
                const body = await readBody(request);
                const credentials = parseAdminLogin(body);
                const principal = authenticateAdmin(adminUsers, credentials.username, credentials.password);
                if (!principal) {
                    sendJSON(response, 401, { error: "Invalid admin credentials." });
                    return;
                }

                const session = createAdminSession(principal);
                sendJSON(response, 200, {
                    authenticated: true,
                    username: session.username,
                    role: session.role,
                    permissions: session.permissions,
                    expiresAt: new Date(session.expiresAt).toISOString()
                }, {
                    "Set-Cookie": session.cookie
                });
            } catch {
                sendJSON(response, 400, { error: "Invalid JSON body." });
            }
            return;
        }

        if (request.method === "POST" && url.pathname === "/admin/api/logout") {
            const session = getAdminSession(request);
            if (session) {
                adminSessions.delete(session.id);
            }

            sendJSON(response, 200, { success: true }, {
                "Set-Cookie": clearAdminSessionCookie()
            });
            return;
        }

        const admin = ensureAdminAccess(request, response);
        if (!admin) {
            return;
        }
        const requiredPermission = permissionForAdminRequest(request.method, url.pathname);
        if (!hasPermission(admin, requiredPermission)) {
            sendJSON(response, 403, { error: `Admin permission required: ${requiredPermission}.` });
            return;
        }

        if (request.method === "GET" && (url.pathname === "/admin/api/gulf-coffee-map" || url.pathname === "/admin/api/gulf-coffee-map/ratings")) {
            const store = normalizeGulfCoffeeMapStore(readJSON(gulfCoffeeMapStorePath));
            sendJSON(response, 200, {
                directory: gulfCoffeeDirectoryFor(store),
                ratings: aggregateGulfCoffeeRatings(store),
                reviews: url.pathname === "/admin/api/gulf-coffee-map/ratings" ? adminGulfCoffeeRatings(store) : [],
                eventRSVPs: gulfCoffeeEventRSVPSummary(store),
                totalRatings: Object.values(store.ratings).reduce((count, entries) => count + (Array.isArray(entries) ? entries.length : 0), 0)
            });
            return;
        }

        if (request.method === "POST" && url.pathname === "/admin/api/gulf-coffee-map/ratings/moderate") {
            try {
                const body = await readBody(request);
                const ratingID = trimText(body.ratingID || body.id, 160);
                const status = body.status === "hidden" ? "hidden" : "visible";
                const current = normalizeGulfCoffeeMapStore(readJSON(gulfCoffeeMapStorePath));
                const next = moderateGulfCoffeeRating(current, ratingID, status, admin.username);
                if (!next) { sendJSON(response, 404, { error: "Rating not found." }); return; }
                writeJSON(gulfCoffeeMapStorePath, next);
                await createAdminAuditLog({ adminUser: admin.username, action: "gulf_rating_moderated", targetEmail: null, detail: `${ratingID} -> ${status}`, metadata: { ratingID, status } });
                sendJSON(response, 200, { ratingID, status });
            } catch { sendJSON(response, 400, { error: "Invalid rating moderation payload." }); }
            return;
        }

        if (request.method === "POST" && url.pathname === "/admin/api/gulf-coffee-map") {
            try {
                const body = await readBody(request, 512_000);
                const current = normalizeGulfCoffeeMapStore(readJSON(gulfCoffeeMapStorePath));
                const next = replaceGulfCoffeeDirectory(current, body.directory || body.places);
                if (!next) {
                    sendJSON(response, 400, { error: "Provide a valid non-empty directory." });
                    return;
                }
                writeJSON(gulfCoffeeMapStorePath, next);
                sendJSON(response, 200, { directory: gulfCoffeeDirectoryFor(next) });
            } catch (error) {
                sendJSON(response, error.code === "REQUEST_BODY_TOO_LARGE" ? 413 : 400, { error: "Invalid Gulf Coffee Map directory payload." });
            }
            return;
        }

        if (request.method === "GET" && url.pathname === "/admin/api/customer") {
            const email = normalizeEmail(url.searchParams.get("email"));

            if (!email) {
                sendJSON(response, 400, { error: "Missing email." });
                return;
            }

            const summary = await adminCustomerSummary(email);
            if (!summary) {
                sendJSON(response, 404, { error: "Customer not found." });
                return;
            }

            sendJSON(response, 200, summary);
            return;
        }

        if (request.method === "GET" && url.pathname === "/admin/api/customers") {
            sendJSON(response, 200, {
                customers: await adminCustomerDirectory()
            });
            return;
        }

        if (request.method === "GET" && url.pathname === "/admin/api/coffee-memory") {
            sendJSON(response, 200, await adminCoffeeMemorySummary(), { "Cache-Control": "no-store" });
            return;
        }

        if (request.method === "GET" && url.pathname === "/admin/api/security") {
            const sessionsByUser = [...adminSessions.values()].reduce((result, session) => {
                const username = String(session.username || "").toLowerCase();
                const current = result[username] || { count: 0, latestExpiry: null };
                current.count += 1;
                const expiry = new Date(session.expiresAt).toISOString();
                if (!current.latestExpiry || expiry > current.latestExpiry) current.latestExpiry = expiry;
                result[username] = current;
                return result;
            }, {});
            sendJSON(response, 200, {
                users: adminUsers.map((user) => ({ username: user.username, role: user.role, active: user.active !== false, activeSessions: sessionsByUser[user.username]?.count || 0, latestSessionExpiry: sessionsByUser[user.username]?.latestExpiry || null }))
            }, { "Cache-Control": "no-store" });
            return;
        }

        if (request.method === "POST" && url.pathname === "/admin/api/security/users") {
            try {
                const body = await readBody(request);
                const username = String(body.username || "").trim().toLowerCase();
                const role = ["viewer", "support", "operations", "manager", "owner"].includes(body.role) ? body.role : "viewer";
                const password = String(body.password || "");
                const action = String(body.action || "create");
                if (!username || username.length > 160 || !password && action === "create") { sendJSON(response, 400, { error: "Provide a username and password." }); return; }
                const existing = adminUsers.find((user) => user.username === username);
                if (action === "create") {
                    if (existing) { sendJSON(response, 409, { error: "That admin username already exists." }); return; }
                    if (password.length < 12) { sendJSON(response, 400, { error: "Admin passwords must be at least 12 characters." }); return; }
                    adminUsers.push({ username, role, active: true, password: "", passwordHash: hashAdminPassword(password) });
                    writeJSON(adminUsersStorePath, { users: adminUsers });
                    await createAdminAuditLog({ adminUser: admin.username, action: "admin_user_created", targetEmail: null, detail: `Created ${username} as ${role}`, metadata: { username, role } });
                    sendJSON(response, 201, { username, role, active: true });
                    return;
                }
                if (!existing) { sendJSON(response, 404, { error: "Admin user not found." }); return; }
                if (action === "update") {
                    const nextRole = ["viewer", "support", "operations", "manager", "owner"].includes(body.newRole) ? body.newRole : existing.role;
                    const nextActive = body.active === undefined ? existing.active !== false : Boolean(body.active);
                    const wouldRemoveLastOwner = existing.role === "owner" && (nextRole !== "owner" || !nextActive)
                        && adminUsers.filter((user) => user.active !== false && user.role === "owner" && user.username !== username).length === 0;
                    if (wouldRemoveLastOwner) { sendJSON(response, 409, { error: "Talla must retain at least one active owner." }); return; }
                    existing.role = nextRole;
                    existing.active = nextActive;
                    if (password) {
                        if (password.length < 12) { sendJSON(response, 400, { error: "Admin passwords must be at least 12 characters." }); return; }
                        existing.password = "";
                        existing.passwordHash = hashAdminPassword(password);
                    }
                    writeJSON(adminUsersStorePath, { users: adminUsers });
                    if (!nextActive) for (const [id, session] of adminSessions.entries()) if (session.username === username) adminSessions.delete(id);
                    await createAdminAuditLog({ adminUser: admin.username, action: "admin_user_updated", targetEmail: null, detail: `Updated ${username}`, metadata: { username, role: nextRole, active: nextActive, passwordReset: Boolean(password) } });
                    sendJSON(response, 200, { username, role: nextRole, active: nextActive });
                    return;
                }
                sendJSON(response, 400, { error: "Unsupported admin user action." });
            } catch (error) { sendJSON(response, 400, { error: error.message || "Invalid admin user request." }); }
            return;
        }

        if (request.method === "POST" && url.pathname === "/admin/api/security/revoke-sessions") {
            try {
                const body = await readBody(request);
                const username = String(body.username || "").trim().toLowerCase();
                if (!username) { sendJSON(response, 400, { error: "Provide an admin username." }); return; }
                let revoked = 0;
                for (const [id, session] of adminSessions.entries()) {
                    if (String(session.username || "").toLowerCase() === username) { adminSessions.delete(id); revoked += 1; }
                }
                await createAdminAuditLog({ adminUser: admin.username, action: "admin_sessions_revoked", targetEmail: null, detail: `Revoked ${revoked} sessions for ${username}`, metadata: { username, revoked } });
                sendJSON(response, 200, { username, revoked });
            } catch (error) { sendJSON(response, 400, { error: error.message || "Invalid security request." }); }
            return;
        }

        if (request.method === "GET" && url.pathname === "/admin/api/social-coffee") {
            const store = await socialCoffeeStore.read();
            const profiles = Object.entries(store.customers || {}).map(([email, profile]) => ({ email, ...profile }));
            const groups = Object.values(store.groups || {});
            sendJSON(response, 200, { profiles, groups });
            return;
        }

        if (request.method === "POST" && url.pathname === "/admin/api/social-coffee/moderate") {
            try {
                const body = await readBody(request);
                const entityType = ["profile", "group"].includes(body.entityType) ? body.entityType : null;
                const entityID = trimText(body.entityID || body.id || body.email, 180);
                const status = ["visible", "hidden", "closed", "restricted"].includes(body.status) ? body.status : null;
                const note = trimText(body.note, 500);
                if (!entityType || !entityID || !status) { sendJSON(response, 400, { error: "Provide an entity, id, and valid moderation status." }); return; }
                const result = await socialCoffeeStore.mutate((store) => {
                    const target = entityType === "profile" ? store.customers?.[normalizeEmail(entityID)] : store.groups?.[entityID];
                    if (!target) return { changed: false, result: { status: 404, body: { error: "Social Coffee item not found." } } };
                    target.moderationStatus = status;
                    target.moderationNote = note;
                    target.moderatedAt = new Date().toISOString();
                    target.moderatedBy = admin.username;
                    if (entityType === "group" && status === "closed") { target.status = "closed"; target.closedAt = new Date().toISOString(); }
                    return { changed: true, result: { status: 200, body: { entityType, entityID, status } } };
                });
                if (!result) return;
                const outcome = result;
                await createAdminAuditLog({ adminUser: admin.username, action: "social_coffee_moderated", targetEmail: entityType === "profile" ? normalizeEmail(entityID) : null, detail: `${entityType}:${entityID} -> ${status}`, metadata: { entityType, entityID, status } });
                sendJSON(response, outcome.status, outcome.body);
            } catch (error) { sendJSON(response, 400, { error: error.message || "Invalid Social Coffee moderation payload." }); }
            return;
        }

        if (request.method === "GET" && url.pathname === "/admin/api/community-recipes") {
            const store = readJSON(communityRecipesStorePath);
            sendJSON(response, 200, { recipes: Array.isArray(store.recipes) ? store.recipes : [] });
            return;
        }

        if (request.method === "POST" && url.pathname === "/admin/api/community-recipes/moderate") {
            const body = await readBody(request);
            const recipeID = trimText(body.id, 160);
            const status = ["approved", "rejected", "pending"].includes(body.status) ? body.status : null;
            if (!recipeID || !status) { sendJSON(response, 400, { error: "Recipe id and valid status are required." }); return; }
            const store = readJSON(communityRecipesStorePath);
            const recipe = (Array.isArray(store.recipes) ? store.recipes : []).find((item) => item.id === recipeID);
            if (!recipe) { sendJSON(response, 404, { error: "Community recipe not found." }); return; }
            recipe.status = status;
            recipe.moderatedAt = new Date().toISOString();
            recipe.moderatedBy = admin.username;
            writeJSON(communityRecipesStorePath, store);
            await createAdminAuditLog({ adminUser: admin.username, action: "community_recipe_moderated", targetEmail: recipe.authorEmail || null, detail: `${recipeID} -> ${status}`, metadata: { recipeID, status } });
            sendJSON(response, 200, { recipe });
            return;
        }

        if (request.method === "POST" && url.pathname === "/admin/api/community-recipes/update") {
            const body = await readBody(request);
            const recipeID = trimText(body.id, 160);
            const title = trimText(body.title, 120);
            const method = trimText(body.method, 80);
            const detail = trimText(body.detail, 1_000);
            if (!recipeID || !title || !detail) {
                sendJSON(response, 400, { error: "Recipe id, title, and detail are required." });
                return;
            }
            const store = readJSON(communityRecipesStorePath);
            const recipe = (Array.isArray(store.recipes) ? store.recipes : []).find((item) => item.id === recipeID);
            if (!recipe) { sendJSON(response, 404, { error: "Community recipe not found." }); return; }
            recipe.title = title;
            recipe.method = method;
            recipe.detail = detail;
            recipe.updatedAt = new Date().toISOString();
            recipe.updatedBy = admin.username;
            writeJSON(communityRecipesStorePath, store);
            await createAdminAuditLog({ adminUser: admin.username, action: "community_recipe_updated", targetEmail: recipe.authorEmail || null, detail: recipeID, metadata: { recipeID } });
            sendJSON(response, 200, { recipe });
            return;
        }

        if (request.method === "GET" && url.pathname === "/admin/api/espresso-community") {
            sendJSON(response, 200, readJSON(espressoCommunityStorePath));
            return;
        }

        if (request.method === "POST" && url.pathname === "/admin/api/espresso-community/moderate") {
            const body = await readBody(request);
            const collection = ["profiles", "roasterRecipes", "videoAssessments"].includes(body.collection) ? body.collection : null;
            const status = ["approved", "rejected", "pending", "private"].includes(body.status) ? body.status : null;
            const itemID = trimText(body.id, 160);
            if (!collection || !status || !itemID) { sendJSON(response, 400, { error: "Collection, id, and valid status are required." }); return; }
            const store = readJSON(espressoCommunityStorePath);
            const item = (Array.isArray(store[collection]) ? store[collection] : []).find((entry) => entry.id === itemID);
            if (!item) { sendJSON(response, 404, { error: "Espresso community item not found." }); return; }
            item.status = status;
            item.moderatedAt = new Date().toISOString();
            item.moderatedBy = admin.username;
            writeJSON(espressoCommunityStorePath, store);
            await createAdminAuditLog({ adminUser: admin.username, action: "espresso_community_moderated", targetEmail: item.ownerEmail || item.publisherEmail || null, detail: `${collection}:${itemID} -> ${status}`, metadata: { collection, itemID, status } });
            sendJSON(response, 200, { item });
            return;
        }

        if (request.method === "POST" && url.pathname === "/admin/api/espresso-community/roaster-recipes") {
            const body = await readBody(request);
            const recipe = normalizeRoasterRecipe(body, admin.username);
            if (!recipe) { sendJSON(response, 400, { error: "Title, roaster, and coffee name are required." }); return; }
            recipe.status = body.status === "rejected" ? "rejected" : "approved";
            recipe.moderatedAt = new Date().toISOString();
            recipe.moderatedBy = admin.username;
            const store = readJSON(espressoCommunityStorePath);
            store.roasterRecipes = Array.isArray(store.roasterRecipes) ? store.roasterRecipes : [];
            store.roasterRecipes = store.roasterRecipes.filter((item) => item.id !== recipe.id);
            store.roasterRecipes.unshift(recipe);
            store.roasterRecipes = store.roasterRecipes.slice(0, 500);
            writeJSON(espressoCommunityStorePath, store);
            await createAdminAuditLog({ adminUser: admin.username, action: "espresso_roaster_recipe_published", detail: recipe.id, metadata: { recipeID: recipe.id, status: recipe.status } });
            sendJSON(response, 201, { recipe });
            return;
        }

        if (request.method === "POST" && url.pathname === "/admin/api/espresso-community/starting-points") {
            const body = await readBody(request);
            const profile = normalizeProfile(body.profile || body, admin.username);
            const equipment = trimText(body.equipment, 120) || profile?.machine;
            const title = trimText(body.title, 120);
            if (!profile || !equipment || !title) { sendJSON(response, 400, { error: "A starting point title, equipment, and profile are required." }); return; }
            const startingPoint = { id: trimText(body.id, 160) || `starting_${Date.now()}_${crypto.randomBytes(5).toString("hex")}`, equipment, title, profile: { ...profile, status: "approved" }, source: admin.username, status: "approved", createdAt: new Date().toISOString() };
            const store = readJSON(espressoCommunityStorePath);
            store.startingPoints = Array.isArray(store.startingPoints) ? store.startingPoints : [];
            store.startingPoints = store.startingPoints.filter((item) => item.id !== startingPoint.id);
            store.startingPoints.unshift(startingPoint);
            store.startingPoints = store.startingPoints.slice(0, 500);
            writeJSON(espressoCommunityStorePath, store);
            await createAdminAuditLog({ adminUser: admin.username, action: "espresso_starting_point_published", detail: startingPoint.id, metadata: { startingPointID: startingPoint.id, equipment } });
            sendJSON(response, 201, { startingPoint });
            return;
        }

        if (request.method === "POST" && url.pathname === "/admin/api/coffee-memory/reimport") {
            const body = await readBody(request);
            const email = normalizeEmail(body.email);
            if (!email) { sendJSON(response, 400, { error: "Provide a customer email." }); return; }
            let result;
            try {
                result = await syncRecentShopifyOrdersForEmail(email);
            } catch (error) {
                const message = String(error?.message || "Shopify order import failed.");
                const restricted = /protected customer data|not approved to access the customer object|personally identifiable information/i.test(message);
                if (restricted) {
                    sendJSON(response, 403, {
                        error: "SHOPIFY_CUSTOMER_DATA_ACCESS_REQUIRED",
                        message: "Shopify has not approved this app to read customer data. Re-import is unavailable on the current Shopify plan/app approval.",
                        detail: message
                    });
                    return;
                }
                throw error;
            }
            await createAdminAuditLog({ adminUser: admin.username, action: "coffee_memory_reimported", targetEmail: email,
                detail: `Re-imported ${result.syncedCount} Shopify orders into coffee memory`, metadata: result });
            sendJSON(response, 200, result);
            return;
        }

        if (request.method === "POST" && url.pathname === "/admin/api/coffee-memory/delete") {
            const body = await readBody(request);
            const email = normalizeEmail(body.email);
            const entityType = String(body.entityType || "").trim();
            const recordID = String(body.recordID || "").trim();
            if (!email || !entityType || !recordID) { sendJSON(response, 400, { error: "Provide the customer, record type, and record ID." }); return; }
            const deleted = await deleteAdminCoffeeMemoryRecord(email, entityType, recordID);
            if (!deleted) { sendJSON(response, 404, { error: "Coffee-memory record not found." }); return; }
            await createAdminAuditLog({ adminUser: admin.username, action: "coffee_memory_record_deleted", targetEmail: email,
                detail: `Deleted ${entityType} record ${recordID}`, metadata: { entityType, recordID } });
            sendJSON(response, 200, { deleted: true });
            return;
        }

        if (request.method === "POST" && url.pathname === "/admin/api/customers/export") {
            try {
                const body = await readBody(request);
                const emails = Array.isArray(body.emails)
                    ? [...new Set(body.emails.map((entry) => normalizeEmail(entry)).filter(Boolean))]
                    : [];

                if (emails.length === 0) {
                    sendJSON(response, 400, { error: "Provide one or more customer emails to export." });
                    return;
                }

                const directory = await adminCustomerDirectory();
                const customers = directory.filter((customer) => emails.includes(customer.email));
                const csv = buildCustomerExportCSV(customers);
                response.writeHead(200, {
                    "Content-Type": "text/csv; charset=utf-8",
                    "Content-Disposition": `attachment; filename="talla-customers-${new Date().toISOString().slice(0, 10)}.csv"`
                });
                response.end(csv);
            } catch (error) {
                sendJSON(response, 400, { error: "Invalid export payload." });
            }
            return;
        }

        if (request.method === "GET" && url.pathname === "/admin/api/ops/summary") {
            sendJSON(response, 200, await adminOperationsSummary());
            return;
        }

        if (request.method === "GET" && url.pathname === "/admin/api/analytics/summary") {
            sendJSON(response, 200, await adminAnalyticsSummary(url.searchParams.get("days")));
            return;
        }

        if (request.method === "GET" && url.pathname === "/admin/api/analytics/export") {
            const summary = await adminAnalyticsSummary(url.searchParams.get("days"));
            const rows = [["metric", "value"], ...Object.entries(summary.totals || {})].map((row) => row.map((value) => `"${String(value ?? "").replaceAll('"', '""')}"`).join(","));
            response.writeHead(200, { "Content-Type": "text/csv; charset=utf-8", "Content-Disposition": `attachment; filename="talla-analytics-${summary.periodDays || 30}d.csv"` });
            response.end(rows.join("\n"));
            return;
        }

        if (request.method === "GET" && url.pathname === "/admin/api/audit/recent") {
            const limit = Number(url.searchParams.get("limit")) || 8;
            sendJSON(response, 200, { auditLogs: await recentAdminAuditLogs(limit) });
            return;
        }

        if (request.method === "GET" && url.pathname === "/admin/api/orders") {
            sendJSON(response, 200, { orders: await allOrdersPayload() });
            return;
        }

        if (request.method === "GET" && url.pathname === "/admin/api/orders/detail") {
            const orderID = String(url.searchParams.get("orderID") || "").trim();
            const order = orderID ? await findOrderByID(orderID) : null;
            if (!order) {
                sendJSON(response, 404, { error: "Order not found." });
                return;
            }
            sendJSON(response, 200, { order: await adminOrderDetailPayload(order) });
            return;
        }

        if (request.method === "POST" && url.pathname === "/admin/api/orders/support-case") {
            try {
                const body = await readBody(request);
                const orderID = trimText(body.orderID || body.id, 160);
                const status = ["open", "in_progress", "approved", "rejected", "resolved"].includes(body.status) ? body.status : null;
                const note = trimText(body.note, 1_000);
                const assignedTo = trimText(body.assignedTo, 160);
                if (!orderID || !status) { sendJSON(response, 400, { error: "Provide an order and valid support-case status." }); return; }
                const existing = await findOrderByID(orderID);
                if (!existing) { sendJSON(response, 404, { error: "Order not found." }); return; }
                const currentDetails = normalizeOrderDetails(existing.details);
                const currentCase = currentDetails.supportCase || {};
                const nextCase = {
                    ...currentCase,
                    id: currentCase.id || `case_${orderID}_${Date.now()}`,
                    status,
                    note: note || currentCase.note || "",
                    assignedTo: assignedTo || currentCase.assignedTo || "",
                    updatedAt: new Date().toISOString(),
                    resolvedAt: ["approved", "rejected", "resolved"].includes(status) ? new Date().toISOString() : (currentCase.resolvedAt || null),
                    resolvedBy: ["approved", "rejected", "resolved"].includes(status) ? admin.username : (currentCase.resolvedBy || null)
                };
                const details = normalizeOrderDetails({ ...currentDetails, supportCase: nextCase });
                let updated;
                if (database.isEnabled()) {
                    const result = await database.query(
                        `UPDATE orders SET details = $2::jsonb, updated_at = NOW()
                         WHERE id = $1
                         RETURNING id, email, title, total, status, items, details, created_at, updated_at`,
                        [orderID, JSON.stringify(details)]
                    );
                    updated = result.rowCount ? orderRowToRecord(result.rows[0]) : null;
                } else {
                    const store = readJSON(ordersStorePath);
                    const ownerEmail = normalizeEmail(existing.email);
                    const orders = Array.isArray(store.orders?.[ownerEmail]) ? store.orders[ownerEmail] : [];
                    const index = orders.findIndex((entry) => entry.id === orderID);
                    if (index >= 0) {
                        orders[index] = { ...orders[index], details, updatedAt: new Date().toISOString() };
                        store.orders[ownerEmail] = orders;
                        writeJSON(ordersStorePath, store);
                        updated = { ...orders[index], email: ownerEmail };
                    }
                }
                if (!updated) { sendJSON(response, 404, { error: "Order not found." }); return; }
                await createAdminAuditLog({ adminUser: admin.username, action: "support_case_updated", targetEmail: updated.email, detail: `${orderID} -> ${status}`, metadata: { orderID, status, assignedTo } });
                sendJSON(response, 200, { order: await adminOrderDetailPayload(updated) });
            } catch (error) {
                sendJSON(response, 400, { error: error.message || "Invalid support-case payload." });
            }
            return;
        }

        if (request.method === "GET" && url.pathname === "/admin/api/orders/stream") {
            response.writeHead(200, {
                "Content-Type": "text/event-stream; charset=utf-8",
                "Cache-Control": "no-cache, no-transform",
                "Connection": "keep-alive",
                "X-Accel-Buffering": "no"
            });
            response.write("retry: 5000\n\n");
            adminOrderStreamClients.add(response);
            const heartbeat = setInterval(() => response.write(": keepalive\n\n"), 25_000);
            heartbeat.unref?.();
            const sessionExpiry = setTimeout(() => response.end(), Math.max(0, new Date(admin.expiresAt).getTime() - Date.now()));
            sessionExpiry.unref?.();
            request.on("close", () => {
                clearInterval(heartbeat);
                clearTimeout(sessionExpiry);
                adminOrderStreamClients.delete(response);
            });
            return;
        }

        if (request.method === "GET" && url.pathname === "/admin/api/notifications/order-push/config") {
            sendJSON(response, 200, {
                configured: webPushConfigured(),
                publicKey: webPushConfigured() ? webPushVapidPublicKey : ""
            });
            return;
        }

        if (request.method === "GET" && url.pathname === "/admin/api/notifications/order-push/subscriptions") {
            const subscriptions = await adminPushSubscriptions();
            sendJSON(response, 200, {
                subscriptions: subscriptions.map((subscription) => ({
                    endpoint: subscription.endpoint,
                    host: (() => { try { return new URL(subscription.endpoint).host; } catch { return "Unknown host"; } })()
                }))
            });
            return;
        }

        if (request.method === "POST" && url.pathname === "/admin/api/notifications/native/register") {
            try {
                const body = await readBody(request, 16_384);
                const device = await registerAdminNativePushDevice(
                    admin.username,
                    body.deviceToken,
                    body.platform,
                    body.environment
                );
                if (!device) {
                    sendJSON(response, 400, { error: "Invalid native push device token." });
                    return;
                }
                sendJSON(response, 200, { status: "ok", configured: remotePushConfigured(apnsAdminBundleID), device });
            } catch {
                sendJSON(response, 400, { error: "Invalid native push registration." });
            }
            return;
        }

        if (request.method === "POST" && url.pathname === "/admin/api/notifications/native/unregister") {
            try {
                const body = await readBody(request, 16_384);
                const deviceToken = normalizeDeviceToken(body.deviceToken);
                if (!deviceToken) {
                    sendJSON(response, 400, { error: "Invalid native push device token." });
                    return;
                }
                await unregisterAdminNativePushDevice(deviceToken);
                sendJSON(response, 200, { status: "ok" });
            } catch {
                sendJSON(response, 400, { error: "Invalid native push unregister request." });
            }
            return;
        }

        if (request.method === "POST" && url.pathname === "/admin/api/notifications/order-push/subscribe") {
            try {
                if (!configureWebPush()) {
                    sendJSON(response, 503, { error: "Web Push is not configured on the server." });
                    return;
                }
                const body = await readBody(request, 16_384);
                await saveAdminPushSubscription(admin.username, body.subscription);
                sendJSON(response, 201, { subscribed: true });
            } catch {
                sendJSON(response, 400, { error: "Invalid push subscription." });
            }
            return;
        }

        if (request.method === "POST" && url.pathname === "/admin/api/notifications/order-push/unsubscribe") {
            try {
                const body = await readBody(request, 16_384);
                await removeAdminPushSubscription(body.endpoint);
                sendJSON(response, 200, { subscribed: false });
            } catch {
                sendJSON(response, 400, { error: "Invalid unsubscribe request." });
            }
            return;
        }

        if (request.method === "GET" && url.pathname === "/admin/api/taste-memory") {
            sendJSON(response, 200, { tasteMemory: await allTasteMemoryPayload() });
            return;
        }

        if (request.method === "POST" && url.pathname === "/admin/api/orders/status") {
            try {
                const body = await readBody(request);
                const orderID = String(body.orderID || body.id || "").trim();
                const status = normalizeOrderStatus(body.status);

                if (!orderID || !status) {
                    sendJSON(response, 400, { error: "Provide an orderID and valid status." });
                    return;
                }

                const order = await updateOrderStatusByID(orderID, status);
                if (!order) {
                    sendJSON(response, 404, { error: "Order not found." });
                    return;
                }

                await createAdminAuditLog({
                    adminUser: admin.username,
                    action: "order_status_updated",
                    targetEmail: order.email,
                    detail: `Updated order ${orderID} to ${status}`,
                    metadata: {
                        orderID,
                        status
                    }
                });
                const pushResult = await sendOrderReadyPushIfNeeded(status, order);
                sendJSON(response, 200, { order, orders: await allOrdersPayload(), push: pushResult });
            } catch (error) {
                sendJSON(response, 400, { error: "Invalid order update payload." });
            }
            return;
        }

        if (request.method === "POST" && url.pathname === "/admin/api/orders/cafe-pass/redeem") {
            try {
                const body = await readBody(request);
                const orderID = String(body.orderID || body.id || "").trim();
                if (!orderID) { sendJSON(response, 400, { error: "Provide an orderID." }); return; }
                const result = await redeemCafePassByOrderID(orderID, admin.username);
                if (!result.order) {
                    const errors = {
                        not_found: [404, "Order not found."], not_pass: [409, "This order has no café pass."],
                        unpaid: [409, "The café pass is not paid yet."], inactive: [410, "The café pass has expired or is inactive."],
                        exhausted: [409, "All café pass drinks have been redeemed."]
                    };
                    const [statusCode, message] = errors[result.reason] || [400, "Unable to redeem café pass credit."];
                    sendJSON(response, statusCode, { error: message }); return;
                }
                const pass = result.order.cafePass;
                await createAdminAuditLog({ adminUser: admin.username, action: "cafe_pass_redeemed", targetEmail: result.order.email,
                    detail: `Café pass credit redeemed for order ${orderID}`, metadata: { orderID, redeemedCredits: pass.redeemedCredits } });
                sendJSON(response, 200, { order: result.order, orders: await allOrdersPayload() });
            } catch (error) { sendJSON(response, 400, { error: "Invalid café pass redemption request." }); }
            return;
        }

        if (request.method === "POST" && url.pathname === "/admin/api/orders/coffee-club/shipment") {
            try {
                const body = await readBody(request);
                const orderID = String(body.orderID || body.id || "").trim();
                const action = String(body.action || "").trim().toLowerCase();
                const allowedActions = new Set([
                    "prepare", "deliver", "undo", "pause", "resume", "cancel",
                    "refund_pending", "record_refund", "update_preferences"
                ]);
                if (!orderID || !allowedActions.has(action)) {
                    sendJSON(response, 400, { error: "Provide an orderID and a valid Coffee Club action." });
                    return;
                }
                if (action === "update_preferences") {
                    const fulfillment = body.fulfillment && typeof body.fulfillment === "object" ? body.fulfillment : null;
                    const method = String(fulfillment?.method || "delivery").trim().toLowerCase();
                    if (method !== "pickup" && String(fulfillment?.countryCode || "").trim().toUpperCase() !== "BH") {
                        sendJSON(response, 409, { error: "Coffee Club delivery changes must use a Bahrain address." });
                        return;
                    }
                }

                const result = await updateCoffeeClubShipmentByID(orderID, action, admin.username, {
                    reason: body.reason,
                    note: body.note,
                    amount: body.amount,
                    coffeeName: body.coffeeName,
                    variantId: body.variantId,
                    coffeeItems: body.coffeeItems,
                    fulfillment: body.fulfillment
                });
                if (!result.order) {
                    const errors = {
                        not_found: [404, "Order not found."],
                        not_coffee_club: [409, "This is not a Coffee Club order."],
                        all_delivered: [409, "All Coffee Club shipments are already delivered."],
                        none_delivered: [409, "No delivered Coffee Club shipment is available to undo."],
                        invalid_transition: [409, "That Coffee Club action is not available in the current state."]
                    };
                    const [statusCode, message] = errors[result.reason] || [400, "Unable to update shipment progress."];
                    sendJSON(response, statusCode, { error: message });
                    return;
                }

                const club = result.order.coffeeClub;
                await createAdminAuditLog({
                    adminUser: admin.username,
                    action: `coffee_club_${action}`,
                    targetEmail: result.order.email,
                    detail: `Coffee Club action ${action} applied to order ${orderID}`,
                    metadata: {
                        orderID,
                        action,
                        deliveredShipments: club.deliveredShipments,
                        remainingShipments: club.remainingShipments
                    }
                });
                const shipmentNumber = action === "deliver" ? club.deliveredShipments : club.nextShipmentNumber;
                const push = ["prepare", "deliver"].includes(action)
                    ? await sendCoffeeClubStatusPush(result.order.email, result.order, action === "prepare" ? "prepared" : "delivered", shipmentNumber)
                    : null;
                sendJSON(response, 200, { order: result.order, orders: await allOrdersPayload(), push });
            } catch (error) {
                sendJSON(response, 400, { error: "Invalid Coffee Club shipment update." });
            }
            return;
        }

        if (request.method === "POST" && url.pathname === "/admin/api/orders/notify-ready") {
            try {
                const body = await readBody(request);
                const orderID = String(body.orderID || body.id || "").trim();

                if (!orderID) {
                    sendJSON(response, 400, { error: "Provide an orderID." });
                    return;
                }

                const order = await findOrderByID(orderID);
                if (!order) {
                    sendJSON(response, 404, { error: "Order not found." });
                    return;
                }

                const pushResult = await sendOrderReadyPush(order.email, order);
                await createAdminAuditLog({
                    adminUser: admin.username,
                    action: "order_ready_notification_sent",
                    targetEmail: order.email,
                    detail: `Sent ready notification for order ${orderID}`,
                    metadata: {
                        orderID,
                        configured: pushResult.configured,
                        targetCount: pushResult.targetCount,
                        sentCount: pushResult.sentCount
                    }
                });
                sendJSON(response, 200, { order, push: pushResult });
            } catch (error) {
                sendJSON(response, 400, { error: "Invalid ready notification payload." });
            }
            return;
        }

        if (request.method === "GET" && url.pathname === "/admin/api/campaigns/eid") {
            sendJSON(response, 200, await getCampaignSettings());
            return;
        }

        if (request.method === "GET" && url.pathname === "/admin/api/events") {
            sendJSON(response, 200, await getEventSettings());
            return;
        }

        if (request.method === "POST" && url.pathname === "/admin/api/events") {
            try {
                const body = await readBody(request, 262_144);
                if (!Array.isArray(body.events)) {
                    sendJSON(response, 400, { error: "Provide an events array." });
                    return;
                }
                if (body.events.length > 30) {
                    sendJSON(response, 400, { error: "A maximum of 30 events can be stored." });
                    return;
                }

                for (const event of body.events) {
                    const name = String(event?.name || "").trim();
                    const titleEN = String(event?.titleEN || "").trim();
                    if (!name || !titleEN) {
                        sendJSON(response, 400, { error: "Every event needs an internal name and English title." });
                        return;
                    }
                    if (event?.imageURL) {
                        let imageURL;
                        try {
                            imageURL = new URL(String(event.imageURL));
                        } catch {
                            sendJSON(response, 400, { error: `${name} has an invalid banner image URL.` });
                            return;
                        }
                        if (imageURL.protocol !== "https:") {
                            sendJSON(response, 400, { error: `${name} banner images must use HTTPS.` });
                            return;
                        }
                    }
                    const startAt = event?.startAt ? new Date(event.startAt) : null;
                    const endAt = event?.endAt ? new Date(event.endAt) : null;
                    if ((startAt && !Number.isFinite(startAt.getTime())) || (endAt && !Number.isFinite(endAt.getTime()))) {
                        sendJSON(response, 400, { error: `${name} has an invalid start or end date.` });
                        return;
                    }
                    if (startAt && endAt && endAt <= startAt) {
                        sendJSON(response, 400, { error: `${name} must end after it starts.` });
                        return;
                    }
                }

                const settings = await saveEventSettings({ events: body.events });
                await createAdminAuditLog({
                    adminUser: admin.username,
                    action: "events_updated",
                    targetEmail: null,
                    detail: `Saved ${settings.events.length} seasonal event${settings.events.length === 1 ? "" : "s"}`,
                    metadata: {
                        eventIDs: settings.events.map((event) => event.id),
                        enabledEventIDs: settings.events.filter((event) => event.enabled).map((event) => event.id)
                    }
                });
                sendJSON(response, 200, settings);
            } catch (error) {
                sendJSON(response, 400, { error: error.message || "Could not save events." });
            }
            return;
        }

        if (request.method === "POST" && url.pathname === "/admin/api/campaigns/eid") {
            try {
                const body = await readBody(request);
                const eidModeEnabled = Boolean(body.eidModeEnabled);
                const rawEndsAt = body.eidOfferEndsAt ? String(body.eidOfferEndsAt).trim() : "";
                const endsAtDate = rawEndsAt ? new Date(rawEndsAt) : null;

                if (rawEndsAt && !Number.isFinite(endsAtDate.getTime())) {
                    sendJSON(response, 400, { error: "Provide a valid Eid offer end date." });
                    return;
                }

                const settings = await saveCampaignSettings({
                    eidModeEnabled,
                    eidOfferEndsAt: endsAtDate ? endsAtDate.toISOString() : null
                });
                await syncLegacyEidCampaignToEvents(settings);

                await createAdminAuditLog({
                    adminUser: admin.username,
                    action: "eid_campaign_updated",
                    targetEmail: null,
                    detail: `Eid campaign ${settings.eidModeEnabled ? "enabled" : "disabled"}`,
                    metadata: settings
                });

                sendJSON(response, 200, settings);
            } catch (error) {
                sendJSON(response, 400, { error: error.message || "Could not save Eid campaign settings." });
            }
            return;
        }

        if (request.method === "GET" && url.pathname === "/admin/api/app-settings") {
            sendJSON(response, 200, await getAppSettings(), { "Cache-Control": "no-store, no-cache, must-revalidate" });
            return;
        }

        if (request.method === "POST" && url.pathname === "/admin/api/app-settings") {
            try {
                const body = await readBody(request);
                const savedSettings = await saveAppSettings(body);
                await createAdminAuditLog({
                    adminUser: admin.username,
                    action: "app_settings_updated",
                    targetEmail: null,
                    detail: "Updated live app controls",
                    metadata: savedSettings
                });
                sendJSON(response, 200, savedSettings, { "Cache-Control": "no-store, no-cache, must-revalidate" });
            } catch (error) {
                sendJSON(response, 400, { error: error.message || "Could not save app settings." });
            }
            return;
        }

        if (request.method === "GET" && url.pathname === "/admin/api/home/signature-roasts") {
            sendJSON(response, 200, await getHomeSettings());
            return;
        }

        if (request.method === "GET" && url.pathname === "/admin/api/passport-settings") {
            sendJSON(response, 200, await getPassportSettings());
            return;
        }

        if (request.method === "POST" && url.pathname === "/admin/api/passport-settings") {
            try {
                const body = await readBody(request);
                const settings = normalizePassportSettings({
                    origins: body.origins,
                    brewGuides: body.brewGuides,
                    completionRewardTitle: body.completionRewardTitle,
                    completionRewardDetail: body.completionRewardDetail
                });
                const savedSettings = await savePassportSettings(settings);

                await createAdminAuditLog({
                    adminUser: admin.username,
                    action: "passport_settings_updated",
                    targetEmail: null,
                    detail: "Updated Talla Passport settings",
                    metadata: savedSettings
                });

                sendJSON(response, 200, savedSettings);
            } catch (error) {
                sendJSON(response, 400, { error: error.message || "Could not save passport settings." });
            }
            return;
        }

        if (request.method === "POST" && url.pathname === "/admin/api/home/signature-roasts") {
            try {
                const body = await readBody(request);
                if (Array.isArray(body.signatureRoastProductIDs) && body.signatureRoastProductIDs.length > 4) {
                    sendJSON(response, 400, { error: "Choose up to four signature roasts." });
                    return;
                }
                if (Array.isArray(body.quickDrinkProductIDs) && body.quickDrinkProductIDs.length > 6) {
                    sendJSON(response, 400, { error: "Choose up to six Talla Express drinks." });
                    return;
                }

                const quickDrinkProductIDs = Array.isArray(body.quickDrinkProductIDs)
                    ? body.quickDrinkProductIDs.map((productID) => String(productID || "").trim()).filter(Boolean)
                    : [];
                if (quickDrinkProductIDs.length > 0) {
                    const adminProducts = await listShopifyAdminProducts(250);
                    const drinkProductIDs = new Set(
                        adminProducts
                            .filter((product) => ["drinks", "summer drinks"].includes(String(product.productType || "").trim().toLowerCase()))
                            .map((product) => product.id)
                    );
                    if (quickDrinkProductIDs.some((productID) => !drinkProductIDs.has(productID))) {
                        sendJSON(response, 400, { error: "Talla Express can only include products categorized as Drinks or Summer Drinks." });
                        return;
                    }
                }

                const currentSettings = await getHomeSettings();
                const settings = normalizeHomeSettings({
                    signatureRoastProductIDs: body.signatureRoastProductIDs,
                    quickDrinkProductIDs,
                    funPickProductID: body.funPickProductID,
                    heroEyebrowAR: body.heroEyebrowAR ?? currentSettings.heroEyebrowAR,
                    heroBadgeAR: body.heroBadgeAR ?? currentSettings.heroBadgeAR,
                    heroTitleAR: body.heroTitleAR ?? currentSettings.heroTitleAR,
                    heroSubtitleAR: body.heroSubtitleAR ?? currentSettings.heroSubtitleAR,
                    primaryButtonTitleAR: body.primaryButtonTitleAR ?? currentSettings.primaryButtonTitleAR,
                    secondaryButtonTitleAR: body.secondaryButtonTitleAR ?? currentSettings.secondaryButtonTitleAR,
                    heroEyebrow: body.heroEyebrow,
                    heroTitle: body.heroTitle,
                    heroSubtitle: body.heroSubtitle,
                    heroBadge: body.heroBadge,
                    primaryButtonTitle: body.primaryButtonTitle,
                    secondaryButtonTitle: body.secondaryButtonTitle
                });

                const savedSettings = await saveHomeSettings(settings);

                await createAdminAuditLog({
                    adminUser: admin.username,
                    action: "signature_roasts_updated",
                    targetEmail: null,
                    detail: "Updated Home controls and Talla Express drinks",
                    metadata: savedSettings
                });

                sendJSON(response, 200, savedSettings);
            } catch (error) {
                sendJSON(response, 400, { error: error.message || "Could not save signature roasts." });
            }
            return;
        }

        if (request.method === "GET" && url.pathname === "/admin/api/products") {
            if (!shopifyAdminConfigured()) {
                sendJSON(response, 503, { error: "Shopify Admin API is not configured for product control." });
                return;
            }

            const limit = Math.min(Math.max(Number(url.searchParams.get("limit") || 250), 1), 250);
            sendJSON(response, 200, {
                products: await listShopifyAdminProducts(limit),
                publicationConfigured: Boolean(shopifyAdminPublicationID)
            });
            return;
        }

        if (request.method === "POST" && url.pathname === "/admin/api/products") {
            if (!shopifyAdminConfigured()) {
                sendJSON(response, 503, { error: "Shopify Admin API is not configured for product control." });
                return;
            }

            try {
                const body = await readBody(request);
                const title = String(body.title || "").trim();
                const productType = String(body.productType || "").trim();
                const price = Number(body.price);

                if (!title || !productType || !Number.isFinite(price) || price < 0) {
                    sendJSON(response, 400, { error: "Provide a title, category, and valid non-negative price." });
                    return;
                }

                if (!approvedProductTypes.has(productType)) {
                    sendJSON(response, 400, { error: "Choose one of the approved product categories." });
                    return;
                }

                const result = await createShopifyAdminProduct({ title, productType, price });
                const coffeeFields = ["origin", "region", "producer", "variety", "process", "roastLevel", "tastingNotes", "roastDate", "bagWeightGrams"];
                if (["Coffee Beans", "Arabic Coffee"].includes(productType) && result.product?.id) {
                    const metadata = Object.fromEntries(coffeeFields.map((field) => [field, body[field]]));
                    result.product = await updateShopifyAdminProduct({ productID: result.product.id, tags: nextProductTags([], "", metadata) });
                }
                await createAdminAuditLog({
                    adminUser: admin.username,
                    action: "product_created",
                    targetEmail: null,
                    detail: `Created product ${title}`,
                    metadata: {
                        productID: result.product?.id || null,
                        title,
                        productType,
                        price,
                        published: result.published
                    }
                });
                sendJSON(response, 200, {
                    product: result.product,
                    publicationConfigured: Boolean(shopifyAdminPublicationID),
                    published: result.published
                });
            } catch (error) {
                if (error.message === "SHOPIFY_ADMIN_NOT_CONFIGURED") {
                    sendJSON(response, 503, { error: "Shopify Admin API is not configured for product control." });
                    return;
                }

                sendJSON(response, 400, { error: error.message || "Could not create product." });
            }
            return;
        }

        if (request.method === "POST" && url.pathname === "/admin/api/products/update") {
            if (!shopifyAdminConfigured()) {
                sendJSON(response, 503, { error: "Shopify Admin API is not configured for product control." });
                return;
            }

            try {
                const body = await readBody(request);
                const productID = String(body.id || "").trim();
                const title = String(body.title || "").trim();
                const productType = body.productType === undefined
                    ? undefined
                    : String(body.productType).trim();
                const descriptionHTML = body.descriptionHTML === undefined
                    ? undefined
                    : String(body.descriptionHTML);
                const status = body.status === undefined
                    ? undefined
                    : String(body.status || "").trim().toUpperCase();
                const badge = body.badge === undefined
                    ? undefined
                    : String(body.badge || "").trim().toUpperCase();
                const existingTags = Array.isArray(body.existingTags) ? body.existingTags : [];
                const coffeeFields = ["origin", "region", "producer", "variety", "process", "roastLevel", "tastingNotes", "roastDate", "bagWeightGrams", "replacementProductID", "excludeFromReplacements"];
                const hasCoffeeMetadata = coffeeFields.some((field) => body[field] !== undefined);
                const coffeeMetadata = Object.fromEntries(coffeeFields.map((field) => [field, body[field]]));
                const tags = badge === undefined && !hasCoffeeMetadata ? undefined : nextProductTags(existingTags, badge, coffeeMetadata);
                const defaultVariantID = String(body.defaultVariantID || "").trim() || null;
                const hasPrice = body.price !== undefined && body.price !== null && String(body.price).trim() !== "";
                const price = hasPrice ? Number(body.price) : undefined;

                if (!productID || (!title && !hasPrice && descriptionHTML === undefined && productType === undefined && status === undefined && tags === undefined)) {
                    sendJSON(response, 400, { error: "Provide a product plus a field to update." });
                    return;
                }

                if (status !== undefined && !["ACTIVE", "DRAFT", "ARCHIVED"].includes(status)) {
                    sendJSON(response, 400, { error: "Product status must be Active, Draft, or Archived." });
                    return;
                }

                if (productType !== undefined && !approvedProductTypes.has(productType)) {
                    sendJSON(response, 400, { error: "Choose one of the approved product categories." });
                    return;
                }

                if (hasPrice && (!Number.isFinite(price) || price < 0)) {
                    sendJSON(response, 400, { error: "Price must be a valid non-negative number." });
                    return;
                }

                if (hasPrice && !defaultVariantID) {
                    sendJSON(response, 400, { error: "This product has no default variant available for pricing." });
                    return;
                }

                const product = await updateShopifyAdminProduct({
                    productID,
                    title: title || undefined,
                    productType,
                    descriptionHTML,
                    status,
                    tags,
                    defaultVariantID,
                    price
                });

                await createAdminAuditLog({
                    adminUser: admin.username,
                    action: "product_updated",
                    targetEmail: null,
                    detail: `Updated product ${product.title || productID}`,
                    metadata: {
                        productID,
                        title: title || null,
                        productType: productType === undefined ? null : productType,
                        descriptionUpdated: descriptionHTML !== undefined,
                        status: status || null,
                        badge: badge === undefined ? null : badge,
                        defaultVariantID,
                        price: hasPrice ? price : null
                    }
                });
                sendJSON(response, 200, { product });
            } catch (error) {
                sendJSON(response, 400, { error: error.message || "Could not update product." });
            }
            return;
        }

        if (request.method === "POST" && url.pathname === "/admin/api/products/image") {
            if (!shopifyAdminConfigured()) {
                sendJSON(response, 503, { error: "Shopify Admin API is not configured for product control." });
                return;
            }

            try {
                const body = await readBody(request);
                const productID = String(body.id || "").trim();
                const imageURL = String(body.imageURL || "").trim();
                const altText = String(body.altText || "").trim();

                if (!productID || !imageURL) {
                    sendJSON(response, 400, { error: "Provide a product and image URL." });
                    return;
                }

                const product = await addShopifyProductImage({ productID, imageURL, altText });
                await createAdminAuditLog({
                    adminUser: admin.username,
                    action: "product_image_added",
                    targetEmail: null,
                    detail: `Added image to product ${product.title || productID}`,
                    metadata: {
                        productID,
                        imageURL,
                        altText
                    }
                });
                sendJSON(response, 200, { product });
            } catch (error) {
                sendJSON(response, 400, { error: error.message || "Could not add product image." });
            }
            return;
        }

        if (request.method === "POST" && url.pathname === "/admin/api/products/inventory") {
            if (!shopifyAdminConfigured()) {
                sendJSON(response, 503, { error: "Shopify Admin API is not configured for product control." });
                return;
            }

            try {
                const body = await readBody(request);
                const productID = String(body.id || "").trim();
                const inventoryItemID = String(body.inventoryItemID || "").trim();
                const locationID = String(body.locationID || "").trim();
                const compareQuantity = Number(body.compareQuantity);
                const quantity = Number(body.quantity);

                if (!productID || !inventoryItemID || !locationID || !Number.isFinite(quantity) || quantity < 0) {
                    sendJSON(response, 400, { error: "Provide a product and a valid inventory quantity." });
                    return;
                }

                await updateShopifyProductInventory({
                    inventoryItemID,
                    locationID,
                    quantity,
                    compareQuantity: Number.isFinite(compareQuantity) ? compareQuantity : 0
                });

                const product = (await listShopifyAdminProducts()).find((entry) => entry.id === productID) || null;
                await createAdminAuditLog({
                    adminUser: admin.username,
                    action: "product_inventory_updated",
                    targetEmail: null,
                    detail: `Set inventory for product ${product?.title || productID} to ${quantity}`,
                    metadata: {
                        productID,
                        inventoryItemID,
                        locationID,
                        compareQuantity: Number.isFinite(compareQuantity) ? compareQuantity : 0,
                        quantity
                    }
                });
                sendJSON(response, 200, { product });
            } catch (error) {
                sendJSON(response, 400, { error: error.message || "Could not update inventory." });
            }
            return;
        }

        if (request.method === "POST" && url.pathname === "/admin/api/products/delete") {
            if (!shopifyAdminConfigured()) {
                sendJSON(response, 503, { error: "Shopify Admin API is not configured for product control." });
                return;
            }

            try {
                const body = await readBody(request);
                const productID = String(body.id || "").trim();
                if (!productID) {
                    sendJSON(response, 400, { error: "Missing product id." });
                    return;
                }

                await deleteShopifyAdminProduct(productID);
                await createAdminAuditLog({
                    adminUser: admin.username,
                    action: "product_deleted",
                    targetEmail: null,
                    detail: `Deleted product ${productID}`,
                    metadata: { productID }
                });
                sendJSON(response, 200, { success: true, id: productID });
            } catch (error) {
                sendJSON(response, 400, { error: error.message || "Could not delete product." });
            }
            return;
        }

        if (request.method === "POST" && url.pathname === "/admin/api/customer/update") {
            try {
                const body = await readBody(request);
                const email = normalizeEmail(body.currentEmail || body.email);
                const nextEmail = normalizeEmail(body.nextEmail || body.email);
                const firstName = String(body.firstName || "").trim();
                const lastName = String(body.lastName || "").trim();

                if (!email || !nextEmail || !firstName || !lastName) {
                    sendJSON(response, 400, { error: "Provide an email, first name, and last name." });
                    return;
                }

                const account = await updateAccountRecord(email, { nextEmail, firstName, lastName });
                if (!account) {
                    sendJSON(response, 404, { error: "Customer not found." });
                    return;
                }

                await createAdminAuditLog({
                    adminUser: admin.username,
                    action: "customer_profile_updated",
                    targetEmail: nextEmail,
                    detail: "Updated customer profile from admin",
                    metadata: {
                        previousEmail: email,
                        nextEmail,
                        firstName,
                        lastName
                    }
                });
                sendJSON(response, 200, { profile: profilePayload(account) });
            } catch (error) {
                if (error.message === "ACCOUNT_EMAIL_EXISTS") {
                    sendJSON(response, 409, { error: "That email is already in use." });
                    return;
                }
                sendJSON(response, 400, { error: "Invalid customer profile payload." });
            }
            return;
        }

        if (request.method === "POST" && url.pathname === "/admin/api/customer/send-reset") {
            try {
                const body = await readBody(request);
                const email = normalizeEmail(body.email);

                if (!email) {
                    sendJSON(response, 400, { error: "Provide a customer email." });
                    return;
                }

                if (!passwordResetEmailConfigured()) {
                    sendJSON(response, 503, { error: "Password reset email is not configured." });
                    return;
                }

                const account = await getAccountByEmail(email);
                if (!account) {
                    sendJSON(response, 404, { error: "Customer not found." });
                    return;
                }

                const token = createPasswordResetToken();
                const tokenHash = hashResetToken(token);
                const createdAt = new Date().toISOString();
                const expiresAt = new Date(Date.now() + (passwordResetTokenHours * 60 * 60 * 1000)).toISOString();

                await createPasswordResetTokenRecord({
                    email,
                    tokenHash,
                    createdAt,
                    expiresAt
                });
                await sendPasswordResetEmail(email, token);

                await createAdminAuditLog({
                    adminUser: admin.username,
                    action: "password_reset_requested",
                    targetEmail: email,
                    detail: "Sent password reset email from admin",
                    metadata: { expiresAt }
                });

                sendJSON(response, 200, { status: "ok" });
            } catch (error) {
                console.error("Admin password reset request failed.", error);
                sendJSON(response, 500, { error: "Password reset email could not be sent." });
            }
            return;
        }

        if (request.method === "POST" && url.pathname === "/admin/api/customer/deactivate") {
            try {
                const body = await readBody(request);
                const email = normalizeEmail(body.email);
                const nextState = body.isActive === undefined ? false : Boolean(body.isActive);

                if (!email) {
                    sendJSON(response, 400, { error: "Provide a customer email." });
                    return;
                }

                const account = await setAccountActiveState(email, nextState);
                if (!account) {
                    sendJSON(response, 404, { error: "Customer not found." });
                    return;
                }

                if (!nextState) {
                    await revokeCustomerSessionsForEmail(email);
                }

                await createAdminAuditLog({
                    adminUser: admin.username,
                    action: nextState ? "customer_reactivated" : "customer_deactivated",
                    targetEmail: email,
                    detail: nextState ? "Reactivated customer account" : "Deactivated customer account",
                    metadata: { isActive: nextState }
                });

                sendJSON(response, 200, { profile: profilePayload(account) });
            } catch (error) {
                sendJSON(response, 400, { error: "Invalid account state payload." });
            }
            return;
        }

        if (request.method === "POST" && url.pathname === "/admin/api/customer/delete") {
            try {
                const body = await readBody(request);
                const email = normalizeEmail(body.email);

                if (!email) {
                    sendJSON(response, 400, { error: "Provide a customer email." });
                    return;
                }

                await revokeCustomerSessionsForEmail(email);
                await removeSocialCoffeeAccountData(email);
                const deleted = await deleteAccountRecord(email);
                if (!deleted) {
                    sendJSON(response, 404, { error: "Customer not found." });
                    return;
                }

                await createAdminAuditLog({
                    adminUser: admin.username,
                    action: "customer_deleted",
                    targetEmail: email,
                    detail: "Deleted customer account and related local records",
                    metadata: { email }
                });
                sendJSON(response, 200, { success: true, email });
            } catch (error) {
                sendJSON(response, 400, { error: "Invalid account delete payload." });
            }
            return;
        }

        if (request.method === "POST" && url.pathname === "/admin/api/customer/session/revoke") {
            try {
                const body = await readBody(request);
                const email = normalizeEmail(body.email);
                const sessionID = String(body.sessionID || "").trim();

                if (!email || !sessionID) {
                    sendJSON(response, 400, { error: "Provide a customer email and session id." });
                    return;
                }

                const revoked = await revokeCustomerSessionByID(email, sessionID);
                if (!revoked) {
                    sendJSON(response, 404, { error: "Active session not found." });
                    return;
                }

                await createAdminAuditLog({
                    adminUser: admin.username,
                    action: "customer_session_revoked",
                    targetEmail: email,
                    detail: "Revoked customer session",
                    metadata: { sessionID }
                });

                sendJSON(response, 200, { session: revoked });
            } catch (error) {
                sendJSON(response, 400, { error: "Invalid session revoke payload." });
            }
            return;
        }

        if (request.method === "POST" && url.pathname === "/admin/api/customer/address/save") {
            try {
                const body = await readBody(request);
                const email = normalizeEmail(body.email);
                const label = String(body.label || "").trim();
                const fullName = String(body.fullName || "").trim();
                const phone = String(body.phone || "").trim();
                const line1 = String(body.line1 || "").trim();
                const city = String(body.city || "").trim();
                const countryCode = normalizeCountryCode(body.countryCode, "BH");
                const notes = body.notes ? String(body.notes).trim() : null;
                const addressID = body.addressID ? String(body.addressID).trim() : null;
                const isPreferred = Boolean(body.isPreferred);

                if (!email || !label || !fullName || !phone || !line1 || !city) {
                    sendJSON(response, 400, { error: "Provide a complete address payload." });
                    return;
                }

                const account = await getAccountByEmail(email);
                if (!account) {
                    sendJSON(response, 404, { error: "Customer not found." });
                    return;
                }

                const addresses = await saveAddress(email, {
                    id: addressID,
                    label,
                    fullName,
                    phone,
                    line1,
                    city,
                    countryCode,
                    details: normalizeAddressDetails(body.details),
                    notes,
                    isPreferred
                });

                await createAdminAuditLog({
                    adminUser: admin.username,
                    action: addressID ? "customer_address_updated" : "customer_address_created",
                    targetEmail: email,
                    detail: addressID ? `Updated address ${label}` : `Created address ${label}`,
                    metadata: {
                        addressID,
                        label,
                        fullName,
                        phone,
                        line1,
                        city,
                        countryCode,
                        hasNotes: Boolean(notes),
                        isPreferred
                    }
                });
                sendJSON(response, 200, { addresses });
            } catch (error) {
                sendJSON(response, 400, { error: "Invalid address payload." });
            }
            return;
        }

        if (request.method === "POST" && url.pathname === "/admin/api/customer/address/delete") {
            try {
                const body = await readBody(request);
                const email = normalizeEmail(body.email);
                const addressID = String(body.addressID || "").trim();

                if (!email || !addressID) {
                    sendJSON(response, 400, { error: "Provide a customer email and address id." });
                    return;
                }

                const account = await getAccountByEmail(email);
                if (!account) {
                    sendJSON(response, 404, { error: "Customer not found." });
                    return;
                }

                const addresses = await deleteAddress(email, addressID);
                await createAdminAuditLog({
                    adminUser: admin.username,
                    action: "customer_address_deleted",
                    targetEmail: email,
                    detail: "Deleted customer address",
                    metadata: { addressID }
                });
                sendJSON(response, 200, { addresses });
            } catch (error) {
                sendJSON(response, 400, { error: "Invalid address delete payload." });
            }
            return;
        }

        if (request.method === "POST" && url.pathname === "/admin/api/orders/update") {
            try {
                const body = await readBody(request);
                const email = normalizeEmail(body.email);
                const orderID = String(body.id || "").trim();
                const status = normalizeOrderStatus(body.status);

                if (!email || !orderID || !status) {
                    sendJSON(response, 400, { error: "Provide an email, order, and valid status." });
                    return;
                }

                const order = await updateOrderStatusAndAward(email, orderID, status);
                if (!order) {
                    sendJSON(response, 404, { error: "Order not found." });
                    return;
                }

                await createAdminAuditLog({
                    adminUser: admin.username,
                    action: "order_status_updated",
                    targetEmail: email,
                    detail: `Updated order ${orderID} to ${status}`,
                    metadata: {
                        orderID,
                        status
                    }
                });
                const pushResult = await sendOrderReadyPushIfNeeded(status, order);
                sendJSON(response, 200, { order, push: pushResult });
            } catch (error) {
                sendJSON(response, 400, { error: "Invalid order update payload." });
            }
            return;
        }

        if (request.method === "POST" && url.pathname === "/admin/api/orders/refund") {
            try {
                const body = await readBody(request);
                const email = normalizeEmail(body.email);
                const orderID = String(body.id || "").trim();
                const amount = Number(body.amount);
                const order = await findOrderByID(orderID);
                if (!email || !orderID || !order || normalizeEmail(order.email) !== email || !Number.isFinite(amount) || amount <= 0) {
                    sendJSON(response, 400, { error: "Provide a valid order, customer email, and refund amount." });
                    return;
                }
                const { amountFils, fullRefund } = refundAmountForOrder(order, amount, { numericOrderTotal, bhdFils });
                const refund = await executeShopifyOrderRefund(orderID, amount, body.note);
                const settled = refundSettled(refund, amountFils, bhdFils);
                const loyaltyReversal = fullRefund && settled
                    ? await reverseOrderBeans({ ...order, email })
                    : { reversed: false, reason: "NOT_FULLY_SETTLED" };
                const updated = fullRefund && settled
                    ? await updateOrderStatusAndAward(email, orderID, "Cancelled")
                    : await orderPayloadWithRewardState(email, order);
                await createAdminAuditLog({
                    adminUser: admin.username,
                    action: "order_refund_executed",
                    targetEmail: email,
                    detail: `Executed Shopify refund for order ${orderID}`,
                    metadata: { orderID, amount, fullRefund, settled, loyaltyReversal, refundID: refund.id }
                });
                sendJSON(response, 200, { order: updated, refund, fullRefund, settled, loyaltyReversal });
            } catch (error) {
                const invalidAmount = error.message === "REFUND_AMOUNT_OUT_OF_RANGE";
                const message = invalidAmount
                    ? "Refund amount must be positive and no greater than the order total."
                    : error.message === "SHOPIFY_REFUND_UNAVAILABLE"
                        ? "This order is not eligible for an automatically executed Shopify refund."
                        : error.message || "Refund execution failed.";
                sendJSON(response, invalidAmount ? 400 : 409, { error: message });
            }
            return;
        }

        if (request.method === "POST" && url.pathname === "/admin/api/vouchers/create") {
            try {
                const body = await readBody(request);
                const email = normalizeEmail(body.email);
                const reward = String(body.reward || "").trim();
                const detail = String(body.detail || "").trim();
                const points = Number(body.points);
                const expiresInDays = Number(body.expiresInDays);

                if (!email || !reward || !Number.isFinite(points) || points <= 0 || !Number.isFinite(expiresInDays) || expiresInDays <= 0) {
                    sendJSON(response, 400, { error: "Provide email, reward, positive points, and expiry days." });
                    return;
                }

                const account = await getAccountByEmail(email);
                if (!account) {
                    sendJSON(response, 404, { error: "Customer not found." });
                    return;
                }

                const voucher = await createAdminVoucherRecord({ email, reward, points, detail, expiresInDays });
                await createAdminAuditLog({
                    adminUser: admin.username,
                    action: "voucher_created",
                    targetEmail: email,
                    detail: `Created voucher ${voucher.code}`,
                    metadata: {
                        code: voucher.code,
                        reward,
                        points,
                        expiresInDays
                    }
                });
                sendJSON(response, 200, { voucher });
            } catch (error) {
                sendJSON(response, 400, { error: error.message || "Voucher creation failed." });
            }
            return;
        }

        if (request.method === "POST" && url.pathname === "/admin/api/promo-codes/create") {
            try {
                const body = await readBody(request);
                const promo = await createAdminPromoCode({
                    code: body.code,
                    discountType: body.discountType,
                    discountValue: body.discountValue,
                    detail: body.detail,
                    expiresInDays: body.expiresInDays,
                    productSelectors: body.productSelectors,
                    singleUse: body.singleUse
                });
                sendJSON(response, 200, { promo });
            } catch (error) {
                sendJSON(response, 400, { error: error.message || "Promo code creation failed." });
            }
            return;
        }

        if (request.method === "GET" && url.pathname === "/admin/api/promo-codes") {
            sendJSON(response, 200, { promoCodes: await allPromoCodes() });
            return;
        }

        if (request.method === "POST" && url.pathname === "/admin/api/promo-codes/revoke") {
            try {
                const body = await readBody(request);
                const code = String(body.code || "").trim().toUpperCase();
                const promo = await revokeVoucherRecord(code);
                if (!promo || promo.email || !promo.discountType) {
                    sendJSON(response, 404, { error: "Active promo code not found." });
                    return;
                }
                sendJSON(response, 200, { promo });
            } catch (error) {
                sendJSON(response, 400, { error: error.message || "Promo code revoke failed." });
            }
            return;
        }

        if (request.method === "POST" && url.pathname === "/admin/api/customers/bulk-voucher") {
            try {
                const body = await readBody(request);
                const emails = Array.isArray(body.emails)
                    ? body.emails.map((entry) => normalizeEmail(entry)).filter(Boolean)
                    : [];
                const reward = String(body.reward || "").trim();
                const detail = String(body.detail || "").trim();
                const points = Number(body.points);
                const expiresInDays = Number(body.expiresInDays);

                if (emails.length === 0 || !reward || !Number.isFinite(points) || points <= 0 || !Number.isFinite(expiresInDays) || expiresInDays <= 0) {
                    sendJSON(response, 400, { error: "Provide customer emails, reward, positive points, and expiry days." });
                    return;
                }

                const uniqueEmails = [...new Set(emails)];
                const created = [];

                for (const email of uniqueEmails) {
                    const account = await getAccountByEmail(email);
                    if (!account) {
                        continue;
                    }

                    const voucher = await createAdminVoucherRecord({ email, reward, points, detail, expiresInDays });
                    created.push({ email, code: voucher.code });

                    await createAdminAuditLog({
                        adminUser: admin.username,
                        action: "bulk_voucher_created",
                        targetEmail: email,
                        detail: `Granted bulk voucher ${voucher.code}`,
                        metadata: {
                            reward,
                            points,
                            expiresInDays
                        }
                    });
                }

                sendJSON(response, 200, {
                    created,
                    requestedCount: uniqueEmails.length,
                    createdCount: created.length
                });
            } catch (error) {
                sendJSON(response, 400, { error: error.message || "Bulk voucher creation failed." });
            }
            return;
        }

        if (request.method === "POST" && url.pathname === "/admin/api/notifications/eid") {
            try {
                const body = await readBody(request);
                const title = String(body.title || "Eid Mubarak from Talla").trim();
                const message = String(body.body || "Eid Gifts and limited rewards are now available in the app.").trim();

                if (!title || !message) {
                    sendJSON(response, 400, { error: "Provide a notification title and message." });
                    return;
                }

                const result = await sendCampaignPushToAll({
                    title,
                    body: message,
                    type: "eid_campaign"
                });

                await createAdminAuditLog({
                    adminUser: admin.username,
                    action: "eid_push_sent",
                    targetEmail: null,
                    detail: `Sent Eid push campaign to ${result.sentCount}/${result.targetCount} devices`,
                    metadata: {
                        title,
                        message,
                        configured: result.configured,
                        targetCount: result.targetCount,
                        sentCount: result.sentCount
                    }
                });

                sendJSON(response, 200, result);
            } catch (error) {
                sendJSON(response, 400, { error: error.message || "Eid push campaign failed." });
            }
            return;
        }

        if (request.method === "POST" && url.pathname === "/admin/api/notifications/push/send-all") {
            try {
                const body = await readBody(request);
                const title = String(body.title || "").trim();
                const message = String(body.body || "").trim();
                const deepLinkURL = String(body.url || "").trim();

                if (!title || !message) {
                    sendJSON(response, 400, { error: "Provide a notification title and message." });
                    return;
                }

                if (title.length > 120 || message.length > 220) {
                    sendJSON(response, 400, { error: "Keep the title under 120 characters and message under 220 characters." });
                    return;
                }

                const result = await sendCampaignPushToAll({
                    title,
                    body: message,
                    type: "customer_campaign",
                    url: deepLinkURL || null
                });

                await createAdminAuditLog({
                    adminUser: admin.username,
                    action: "customer_push_sent",
                    targetEmail: null,
                    detail: `Sent customer push campaign to ${result.sentCount}/${result.targetCount} devices`,
                    metadata: {
                        title,
                        message,
                        url: deepLinkURL || null,
                        configured: result.configured,
                        targetCount: result.targetCount,
                        sentCount: result.sentCount
                    }
                });

                sendJSON(response, 200, result);
            } catch (error) {
                sendJSON(response, 400, { error: error.message || "Customer push campaign failed." });
            }
            return;
        }

        if (request.method === "POST" && url.pathname === "/admin/api/notifications/push/send-to-customer") {
            try {
                const body = await readBody(request);
                const email = normalizeEmail(body.email);
                const title = String(body.title || "").trim();
                const message = String(body.body || "").trim();
                const deepLinkURL = String(body.url || "").trim();
                if (!email || !title || !message) { sendJSON(response, 400, { error: "Provide a customer email, title, and message." }); return; }
                if (title.length > 120 || message.length > 220) { sendJSON(response, 400, { error: "Keep the title under 120 characters and message under 220 characters." }); return; }
                const devices = await pushDevicesForEmail(email);
                let sentCount = 0;
                for (const device of devices) {
                    if (await sendRemotePushToDevice(device, { title, body: message, type: "customer_direct", url: deepLinkURL || null })) sentCount += 1;
                }
                const result = { configured: remotePushConfigured(apnsAdminBundleID) || googleMobileServices.fcmConfigured(), targetCount: devices.length, sentCount };
                await createAdminAuditLog({ adminUser: admin.username, action: "customer_direct_push_sent", targetEmail: email, detail: `Sent direct push to ${sentCount}/${devices.length} devices`, metadata: { title, url: deepLinkURL || null, ...result } });
                sendJSON(response, 200, result);
            } catch (error) { sendJSON(response, 400, { error: error.message || "Customer push failed." }); }
            return;
        }

        if (request.method === "GET" && url.pathname === "/admin/api/notifications/history") {
            sendJSON(response, 200, { notifications: (await recentAdminAuditLogs(30)).filter((entry) => ["customer_push_sent", "customer_direct_push_sent", "eid_push_sent"].includes(entry.action)) });
            return;
        }

        if (request.method === "POST" && url.pathname === "/admin/api/vouchers/revoke") {
            try {
                const body = await readBody(request);
                const code = String(body.code || "").trim();
                if (!code) {
                    sendJSON(response, 400, { error: "Provide a voucher code." });
                    return;
                }

                const voucher = await revokeVoucherRecord(code);
                if (!voucher) {
                    sendJSON(response, 404, { error: "Active voucher not found." });
                    return;
                }

                await createAdminAuditLog({
                    adminUser: admin.username,
                    action: "voucher_revoked",
                    targetEmail: voucher.email,
                    detail: `Revoked voucher ${code}`,
                    metadata: {
                        code,
                        reward: voucher.reward,
                        previousStatus: "active"
                    }
                });
                sendJSON(response, 200, { voucher });
            } catch (error) {
                sendJSON(response, 400, { error: error.message || "Voucher revoke failed." });
            }
            return;
        }

        if (request.method === "POST" && url.pathname === "/admin/api/loyalty/adjust") {
            try {
                const body = await readBody(request);
                const email = normalizeEmail(body.email);
                const points = Number(body.points);
                const note = String(body.note || "Admin adjustment").trim() || "Admin adjustment";

                if (!email || !Number.isFinite(points) || points === 0) {
                    sendJSON(response, 400, { error: "Invalid loyalty adjustment payload." });
                    return;
                }

                const account = await getAccountByEmail(email);
                if (!account) {
                    sendJSON(response, 404, { error: "Customer not found." });
                    return;
                }

                await ensureLoyaltyAccount(email);
                const updated = await updateLoyaltyAccount(email, (loyaltyAccount) => {
                    const nextBalance = loyaltyAccount.pointsBalance + points;
                    if (nextBalance < 0) {
                        throw new Error("INSUFFICIENT_POINTS");
                    }

                    loyaltyAccount.pointsBalance = nextBalance;
                    loyaltyAccount.transactions = loyaltyAccount.transactions || [];
                    loyaltyAccount.transactions.unshift({
                        id: `txn_${Date.now()}`,
                        type: points > 0 ? "earn" : "redeem",
                        points: Math.abs(points),
                        note,
                        createdAt: new Date().toISOString()
                    });
                });

                await createAdminAuditLog({
                    adminUser: admin.username,
                    action: "loyalty_adjustment",
                    targetEmail: email,
                    detail: `${points > 0 ? "Added" : "Removed"} ${Math.abs(points)} Beans`,
                    metadata: {
                        points,
                        note,
                        resultingBalance: updated.pointsBalance
                    }
                });

                sendJSON(response, 200, {
                    profile: profilePayload(account),
                    loyalty: loyaltyPayload(updated)
                });
            } catch (error) {
                if (error.message === "INSUFFICIENT_POINTS") {
                    sendJSON(response, 409, { error: "Adjustment would result in negative Beans." });
                    return;
                }

                sendJSON(response, 400, { error: "Invalid JSON body." });
            }
            return;
        }

        if (request.method === "POST" && url.pathname === "/admin/api/loyalty/activity") {
            try {
                const body = await readBody(request);
                const email = normalizeEmail(body.email);
                const type = String(body.type || "").trim().toLowerCase();
                const activityID = String(body.activityID || "").trim().slice(0, 120);
                const cafeID = String(body.cafeID || "").trim().slice(0, 80);
                const definitions = {
                    visit: { points: 10, note: cafeID ? `Café visit • ${cafeID}` : "Café visit" },
                    event: { points: 50, note: String(body.note || "Event attendance").trim() || "Event attendance" }
                };
                const definition = definitions[type];
                if (!email || !activityID || !definition || (type === "visit" && !cafeID)) {
                    sendJSON(response, 400, { error: "Provide a customer, activity ID, café ID for visits, and a supported activity type (visit or event)." });
                    return;
                }
                if (!await getAccountByEmail(email)) {
                    sendJSON(response, 404, { error: "Customer not found." });
                    return;
                }
                const account = await ensureLoyaltyAccount(email);
                const transactionID = `activity:${type}:${activityID}`;
                if (account.transactions?.some((transaction) => transaction.id === transactionID)) {
                    sendJSON(response, 200, { status: "already_recorded", duplicate: true, account: loyaltyPayload(account) });
                    return;
                }
                let pointsAwarded = definition.points;
                const updated = await updateLoyaltyAccount(email, (loyaltyAccount) => {
                    loyaltyAccount.transactions = loyaltyAccount.transactions || [];
                    loyaltyAccount.pointsBalance += definition.points;
                    loyaltyAccount.visitedCafeIDs = Array.isArray(loyaltyAccount.visitedCafeIDs) ? loyaltyAccount.visitedCafeIDs : [];
                    const normalizedCafeID = cafeID.toLowerCase();
                    const isNewCafe = type === "visit" && !loyaltyAccount.visitedCafeIDs.includes(normalizedCafeID);
                    if (isNewCafe) {
                        loyaltyAccount.visitedCafeIDs.push(normalizedCafeID);
                        loyaltyAccount.crossCafeVisits = loyaltyAccount.visitedCafeIDs.length;
                        if (loyaltyAccount.visitedCafeIDs.length >= 2 && !loyaltyAccount.transactions.some((transaction) => transaction.id === "cross-cafe:2")) {
                            const bonus = 25;
                            loyaltyAccount.pointsBalance += bonus;
                            pointsAwarded += bonus;
                            loyaltyAccount.transactions.unshift({ id: "cross-cafe:2", type: "earn", points: bonus, note: "Cross-café reward", createdAt: new Date().toISOString() });
                        }
                    }
                    if (type === "visit") {
                        const today = new Date().toISOString().slice(0, 10);
                        const previous = loyaltyAccount.lastVisitDate ? Date.parse(`${loyaltyAccount.lastVisitDate}T00:00:00Z`) : NaN;
                        const current = Date.parse(`${today}T00:00:00Z`);
                        const isYesterday = Number.isFinite(previous) && current - previous === 86_400_000;
                        const isToday = Number.isFinite(previous) && current === previous;
                        loyaltyAccount.visitStreakDays = isToday ? Number(loyaltyAccount.visitStreakDays || 0) : (isYesterday ? Number(loyaltyAccount.visitStreakDays || 0) + 1 : 1);
                        loyaltyAccount.lastVisitDate = today;
                        if (!isToday && loyaltyAccount.visitStreakDays >= 3) {
                            const streakID = `visit-streak:${today}`;
                            if (!loyaltyAccount.transactions.some((transaction) => transaction.id === streakID)) {
                                loyaltyAccount.pointsBalance += 15;
                                loyaltyAccount.transactions.unshift({ id: streakID, type: "earn", points: 15, note: `${loyaltyAccount.visitStreakDays}-day visit streak`, createdAt: new Date().toISOString() });
                            }
                        }
                    }
                    loyaltyAccount.transactions.unshift({ id: transactionID, type: "earn", points: definition.points, note: definition.note, createdAt: new Date().toISOString() });
                });
                await createAdminAuditLog({ adminUser: admin.username, action: "loyalty_activity", targetEmail: email, detail: definition.note, metadata: { type, activityID, cafeID } });
                sendJSON(response, 200, { status: "recorded", duplicate: false, pointsAwarded, account: loyaltyPayload(updated) });
            } catch (error) {
                sendJSON(response, 400, { error: error.message || "Loyalty activity failed." });
            }
            return;
        }

        sendJSON(response, 404, { error: "Admin route not found." });
        return;
    }

    if (request.method === "POST" && url.pathname === "/accounts/session/refresh") {
        try {
            const body = await readBody(request, 16_384);
            const session = await rotateCustomerSession(body.refreshToken);
            if (!session) {
                sendJSON(response, 401, { error: "Refresh token is invalid or expired." });
                return;
            }
            sendJSON(response, 200, session);
        } catch (error) {
            const reused = error.code === "REFRESH_TOKEN_REUSED";
            sendJSON(response, 401, {
                error: reused ? "Refresh token reuse detected; sign in again." : "Unable to refresh session."
            });
        }
        return;
    }

    if (request.method === "POST" && url.pathname === "/accounts/register") {
        try {
            const body = await readBody(request);
            const email = normalizeEmail(body.email);
            const firstName = String(body.firstName || "").trim();
            const lastName = String(body.lastName || "").trim();
            const password = String(body.password || "");

            if (!email || !firstName || !lastName || password.length < 5) {
                sendJSON(response, 400, { error: "Invalid account payload" });
                return;
            }

            const existingAccount = await getAccountByEmail(email);
            if (existingAccount) {
                sendJSON(response, 409, { error: "Account already exists" });
                return;
            }

            const account = {
                id: `acct_${Date.now()}`,
                firstName,
                lastName,
                email,
                passwordHash: hashPassword(password),
                createdAt: new Date().toISOString()
            };

            await createAccountRecord(account);
            await ensureLoyaltyAccount(email);
            const session = await createCustomerSession(email);
            sendJSON(response, 201, {
                profile: profilePayload(account),
                accessToken: session.accessToken,
                expiresAt: session.expiresAt,
                refreshToken: session.refreshToken,
                refreshExpiresAt: session.refreshExpiresAt
            });
        } catch (error) {
            sendJSON(response, 400, { error: "Invalid JSON body" });
        }
        return;
    }

    // Guest checkout still needs a revocable customer session so payment,
    // address, and order routes can apply the same ownership checks as
    // signed-in customers. The account is intentionally lightweight: no
    // password or email is requested from the customer.
    if (request.method === "POST" && url.pathname === "/accounts/guest") {
        try {
            const body = await readBody(request, 16_384);
            const fullName = String(body.name || "").trim().replace(/\s+/g, " ");
            const phone = String(body.phone || "").trim();
            const address = body.address && typeof body.address === "object" ? body.address : {};
            const line1 = String(address.line1 || "").trim();
            const city = String(address.city || "").trim();
            const countryCode = normalizeCountryCode(address.countryCode, "BH");

            if (!fullName || !phone || !line1 || !city || !countryCode) {
                sendJSON(response, 400, { error: "Guest name, phone, and delivery address are required" });
                return;
            }

            const nameParts = fullName.split(" ");
            const firstName = nameParts.shift() || fullName;
            const lastName = nameParts.join(" ") || "Guest";
            const email = `guest_${Date.now()}_${crypto.randomBytes(6).toString("hex")}@guest.talla.app`;
            const account = {
                id: `acct_${Date.now()}`,
                firstName,
                lastName,
                email,
                passwordHash: hashPassword(`guest:${crypto.randomBytes(32).toString("hex")}`),
                createdAt: new Date().toISOString(),
                isGuest: true
            };

            await createAccountRecord(account);
            await saveAddress(email, {
                label: String(address.label || "Home").trim() || "Home",
                fullName,
                phone,
                line1,
                city,
                countryCode,
                isPreferred: true,
                notes: address.notes ? String(address.notes).trim() : null,
                details: normalizeAddressDetails(address.details)
            });
            await ensureLoyaltyAccount(email);
            const session = await createCustomerSession(email);
            sendJSON(response, 201, {
                profile: profilePayload(account),
                accessToken: session.accessToken,
                expiresAt: session.expiresAt,
                refreshToken: session.refreshToken,
                refreshExpiresAt: session.refreshExpiresAt,
                guest: true
            });
        } catch (error) {
            console.error("Guest account creation failed.", error);
            sendJSON(response, 400, { error: "Guest checkout could not be started" });
        }
        return;
    }

    if (request.method === "POST" && url.pathname === "/accounts/login") {
        try {
            const body = await readBody(request);
            const email = normalizeEmail(body.email);
            const password = String(body.password || "");

            if (!email || !password) {
                sendJSON(response, 400, { error: "Missing email or password" });
                return;
            }

            const account = await getAccountByEmail(email);

            if (!account || !verifyPassword(password, account.passwordHash)) {
                sendJSON(response, 401, { error: "Invalid email or password" });
                return;
            }

            // Upgrade legacy unsalted SHA-256 records after a successful
            // sign-in. New and changed passwords use scrypt.
            if (/^[0-9a-f]{64}$/i.test(String(account.passwordHash || ""))) {
                await updateAccountPasswordRecord(email, hashPassword(password));
            }

            if (account.isActive === false) {
                sendJSON(response, 403, { error: "Account is deactivated" });
                return;
            }

            await ensureLoyaltyAccount(email);
            const session = await createCustomerSession(email);
            sendJSON(response, 200, {
                profile: profilePayload(account),
                accessToken: session.accessToken,
                expiresAt: session.expiresAt,
                refreshToken: session.refreshToken,
                refreshExpiresAt: session.refreshExpiresAt
            });
        } catch (error) {
            sendJSON(response, 400, { error: "Invalid JSON body" });
        }
        return;
    }

    if (request.method === "POST" && url.pathname === "/accounts/apple") {
        try {
            const body = await readBody(request);
            const identityToken = String(body.identityToken || "");
            const userIdentifier = String(body.userIdentifier || "").trim();
            const nonce = String(body.nonce || "");
            const fallbackEmail = normalizeEmail(body.email);
            const firstName = String(body.firstName || "").trim();
            const lastName = String(body.lastName || "").trim();

            if (!identityToken || !userIdentifier || !nonce) {
                sendJSON(response, 400, { error: "Invalid Apple sign-in payload" });
                return;
            }

            const claims = await verifyAppleIdentityToken(identityToken, nonce);
            if (claims.sub !== userIdentifier) {
                sendJSON(response, 401, { error: "Apple identity mismatch" });
                return;
            }

            const claimedEmail = normalizeEmail(claims.email);
            const email = claimedEmail || fallbackEmail;
            if (!email) {
                sendJSON(response, 400, { error: "Apple sign-in did not return an email address" });
                return;
            }

            let account = await getAccountByAppleUserID(userIdentifier);
            if (!account) {
                account = await getAccountByEmail(email);
                if (account) {
                    account = await linkAppleUserIDToAccount(account.email, userIdentifier);
                }
            }

            const hasProvidedName = Boolean(firstName || lastName);
            const accountUsesApplePlaceholder = account
                && account.firstName === "Apple"
                && account.lastName === "Customer";

            if (account && hasProvidedName && accountUsesApplePlaceholder) {
                account = await updateAccountProfileRecord(
                    account.email,
                    firstName || "",
                    lastName || ""
                );
            }

            if (!account) {
                account = {
                    id: `acct_${Date.now()}`,
                    firstName: firstName || "",
                    lastName: lastName || "",
                    email,
                    passwordHash: hashPassword(`apple:${userIdentifier}:${Date.now()}:${crypto.randomBytes(12).toString("hex")}`),
                    appleUserID: userIdentifier,
                    createdAt: new Date().toISOString()
                };

                await createAccountRecord(account);
            }

            if (account.isActive === false) {
                sendJSON(response, 403, { error: "Account is deactivated" });
                return;
            }

            await ensureLoyaltyAccount(account.email);
            const session = await createCustomerSession(account.email);
            sendJSON(response, 200, {
                profile: profilePayload(account),
                accessToken: session.accessToken,
                expiresAt: session.expiresAt,
                refreshToken: session.refreshToken,
                refreshExpiresAt: session.refreshExpiresAt
            });
        } catch (error) {
            console.error("Apple sign-in failed.", error);
            sendJSON(response, 401, { error: "Apple sign-in could not be verified" });
        }
        return;
    }

    if (request.method === "GET" && url.pathname === "/accounts/session") {
        const authenticated = parseAuthenticatedCustomer(request, response);
        if (!authenticated) {
            return;
        }

        const customer = await resolveCustomerSession(authenticated, response);
        if (!customer) {
            return;
        }

        const account = await getAccountByEmail(customer.email);
        if (!account) {
            sendJSON(response, 404, { error: "Account not found" });
            return;
        }

        sendJSON(response, 200, profilePayload(account));
        return;
    }

    if (request.method === "POST" && url.pathname === "/accounts/logout") {
        const authenticated = parseAuthenticatedCustomer(request, response);
        if (!authenticated) {
            return;
        }

        const customer = await resolveCustomerSession(authenticated, response);
        if (!customer) {
            return;
        }

        await revokeCustomerSession(authenticated.token);
        sendJSON(response, 200, { status: "ok" });
        return;
    }

    if (request.method === "POST" && url.pathname === "/accounts/delete") {
        const authenticated = parseAuthenticatedCustomer(request, response);
        if (!authenticated) {
            return;
        }

        const customer = await resolveCustomerSession(authenticated, response);
        if (!customer) {
            return;
        }

        try {
            // Related customer records use ON DELETE CASCADE in Postgres. The
            // JSON-store implementation performs the equivalent cleanup.
            await removeSocialCoffeeAccountData(customer.email);
            const deleted = await deleteAccountRecord(customer.email);
            if (!deleted) {
                sendJSON(response, 404, { error: "Account not found" });
                return;
            }

            sendJSON(response, 200, { success: true });
        } catch (error) {
            console.error("Customer account deletion failed.", error);
            sendJSON(response, 500, { error: "The account could not be deleted right now." });
        }
        return;
    }

    if (request.method === "GET" && url.pathname === "/accounts/profile") {
        const requestedEmail = normalizeEmail(url.searchParams.get("email"));
        const authenticated = parseAuthenticatedCustomer(request, response, requestedEmail || null);
        if (!authenticated) {
            return;
        }

        const customer = await resolveCustomerSession(authenticated, response);
        if (!customer) {
            return;
        }

        const account = await getAccountByEmail(customer.email);

        if (!account) {
            sendJSON(response, 404, { error: "Account not found" });
            return;
        }

        sendJSON(response, 200, profilePayload(account));
        return;
    }

    if (request.method === "POST" && url.pathname === "/accounts/profile/update") {
        try {
            const body = await readBody(request);
            const firstName = String(body.firstName || "").trim();
            const lastName = String(body.lastName || "").trim();
            const requestedEmail = normalizeEmail(body.email);
            const authenticated = parseAuthenticatedCustomer(request, response, requestedEmail || null);
            if (!authenticated) {
                return;
            }

            const customer = await resolveCustomerSession(authenticated, response);
            if (!customer) {
                return;
            }

            if (!firstName || !lastName) {
                sendJSON(response, 400, { error: "Invalid profile payload" });
                return;
            }

            const account = await updateAccountProfileRecord(customer.email, firstName, lastName);

            if (!account) {
                sendJSON(response, 404, { error: "Account not found" });
                return;
            }
            sendJSON(response, 200, profilePayload(account));
        } catch (error) {
            sendJSON(response, 400, { error: "Invalid JSON body" });
        }
        return;
    }

    if (request.method === "GET" && url.pathname === "/accounts/profile/birthday") {
        const authenticated = parseAuthenticatedCustomer(request, response);
        if (!authenticated) return;
        const customer = await resolveCustomerSession(authenticated, response);
        if (!customer) return;
        sendJSON(response, 200, { birthday: await birthdayProfileFor(customer.email) });
        return;
    }

    if (request.method === "POST" && url.pathname === "/accounts/profile/birthday") {
        try {
            const body = await readBody(request);
            const authenticated = parseAuthenticatedCustomer(request, response);
            if (!authenticated) return;
            const customer = await resolveCustomerSession(authenticated, response);
            if (!customer) return;
            const birthday = await saveBirthdayProfile(customer.email, body.month, body.day);
            if (!birthday) {
                sendJSON(response, 400, { error: "Provide a valid birthday month and day." });
                return;
            }
            sendJSON(response, 200, { birthday });
        } catch (error) {
            sendJSON(response, 400, { error: "Invalid birthday payload." });
        }
        return;
    }

    if (request.method === "POST" && url.pathname === "/accounts/password/request-reset") {
        try {
            const body = await readBody(request);
            const email = normalizeEmail(body.email);

            if (!email) {
                sendJSON(response, 400, { error: "Invalid password reset payload" });
                return;
            }

            if (!passwordResetEmailConfigured()) {
                sendJSON(response, 503, { error: "Password reset email is not configured" });
                return;
            }

            const account = await getAccountByEmail(email);
            if (account) {
                const token = createPasswordResetToken();
                const tokenHash = hashResetToken(token);
                const createdAt = new Date().toISOString();
                const expiresAt = new Date(Date.now() + (passwordResetTokenHours * 60 * 60 * 1000)).toISOString();

                await createPasswordResetTokenRecord({
                    email,
                    tokenHash,
                    createdAt,
                    expiresAt
                });
                await sendPasswordResetEmail(email, token);
            }

            sendJSON(response, 200, { status: "ok" });
        } catch (error) {
            console.error("Password reset email request failed.", error);
            sendJSON(response, 500, { error: "Password reset email could not be sent" });
        }
        return;
    }

    if (request.method === "GET" && url.pathname === "/accounts/password/reset-token/validate") {
        const token = String(url.searchParams.get("token") || "");
        if (!token) {
            sendJSON(response, 400, { error: "Missing reset token" });
            return;
        }

        if (await passwordResetTokenIsValid(hashResetToken(token))) {
            sendJSON(response, 200, { status: "ok" });
            return;
        }

        sendJSON(response, 410, { error: "This password reset link is invalid or expired" });
        return;
    }

    if (request.method === "POST" && url.pathname === "/accounts/password/complete-reset") {
        try {
            const body = await readBody(request);
            const token = String(body.token || "");
            const newPassword = String(body.newPassword || "");

            if (!token || newPassword.length < 5) {
                sendJSON(response, 400, { error: "Invalid password payload" });
                return;
            }

            const resetRecord = await consumePasswordResetTokenRecord(hashResetToken(token));
            if (!resetRecord) {
                sendJSON(response, 410, { error: "This password reset link is invalid or expired" });
                return;
            }

            const account = await updateAccountPasswordRecord(resetRecord.email, hashPassword(newPassword));
            if (!account) {
                sendJSON(response, 404, { error: "Account not found" });
                return;
            }

            await revokeCustomerSessionsForEmail(resetRecord.email);
            sendJSON(response, 200, { status: "ok" });
        } catch (error) {
            sendJSON(response, 400, { error: "Invalid JSON body" });
        }
        return;
    }

    if (request.method === "POST" && url.pathname === "/accounts/password/reset") {
        try {
            const body = await readBody(request);
            const currentPassword = String(body.currentPassword || "");
            const newPassword = String(body.newPassword || "");
            const requestedEmail = normalizeEmail(body.email);
            const authenticated = parseAuthenticatedCustomer(request, response, requestedEmail || null);
            if (!authenticated) {
                return;
            }

            const customer = await resolveCustomerSession(authenticated, response);
            if (!customer) {
                return;
            }

            if (!currentPassword || newPassword.length < 5) {
                sendJSON(response, 400, { error: "Invalid password payload" });
                return;
            }

            const account = await getAccountByEmail(customer.email);

            if (!account) {
                sendJSON(response, 404, { error: "Account not found" });
                return;
            }

            if (!verifyPassword(currentPassword, account.passwordHash)) {
                sendJSON(response, 401, { error: "Current password is incorrect" });
                return;
            }

            await updateAccountPasswordRecord(customer.email, hashPassword(newPassword));
            await revokeCustomerSessionsForEmail(customer.email);
            sendJSON(response, 200, { status: "ok" });
        } catch (error) {
            sendJSON(response, 400, { error: "Invalid JSON body" });
        }
        return;
    }

    if (request.method === "POST" && url.pathname === "/accounts/password/change") {
        try {
            const body = await readBody(request);
            const email = normalizeEmail(body.email);
            const currentPassword = String(body.currentPassword || "");
            const newPassword = String(body.newPassword || "");

            if (!email || !currentPassword || newPassword.length < 5) {
                sendJSON(response, 400, { error: "Invalid password payload" });
                return;
            }

            const account = await getAccountByEmail(email);

            if (!account) {
                sendJSON(response, 404, { error: "Account not found" });
                return;
            }

            if (!verifyPassword(currentPassword, account.passwordHash)) {
                sendJSON(response, 401, { error: "Current password is incorrect" });
                return;
            }

            await updateAccountPasswordRecord(email, hashPassword(newPassword));
            await revokeCustomerSessionsForEmail(email);
            sendJSON(response, 200, { status: "ok" });
        } catch (error) {
            sendJSON(response, 400, { error: "Invalid JSON body" });
        }
        return;
    }

    if (request.method === "GET" && url.pathname === "/loyalty/account") {
        const requestedEmail = normalizeEmail(url.searchParams.get("email"));
        const authenticated = parseAuthenticatedCustomer(request, response, requestedEmail || null);
        if (!authenticated) {
            return;
        }

        const customer = await resolveCustomerSession(authenticated, response);
        if (!customer) {
            return;
        }

        const customerAccount = await getAccountByEmail(customer.email);
        if (!customerAccount) {
            sendJSON(response, 404, { error: "Account not found" });
            return;
        }

        const account = await ensureLoyaltyAccount(customer.email);
        sendJSON(response, 200, loyaltyPayload(account));
        return;
    }

    if (request.method === "GET" && url.pathname === "/referrals/account") {
        sendJSON(response, 410, { error: "Referral rewards are no longer available." });
        return;
    }

    if (request.method === "POST" && url.pathname === "/referrals/redeem") {
        sendJSON(response, 410, { error: "Referral rewards are no longer available." });
        return;
    }

    if (request.method === "POST" && url.pathname === "/api/payments/apple-pay/session") {
        if (!await requireOperationalPayment("applePayEnabled", response)) return;
        let body;
        try {
            body = await readBody(request, 16_384);
        } catch (error) {
            const publicError = mpgsGateway.normalizeMpgsError(error);
            sendJSON(response, publicError.statusCode === 413 ? 413 : 400, { error: publicError.message });
            return;
        }
        const authenticated = parseAuthenticatedCustomer(request, response);
        if (!authenticated) return;
        const customer = await resolveCustomerSession(authenticated, response);
        if (!customer) return;
        const localOrderID = normalizeCardPaymentIdentifier(body.orderID || body.orderId || body.localOrderId);
        if (!localOrderID) {
            sendJSON(response, 400, { error: "Provide a valid existing orderID." });
            return;
        }
        try {
            const result = await withCardPaymentLock(`${customer.email}:${localOrderID}`, async () => {
                const order = await findOrderByID(localOrderID);
                const existingPayment = await findPendingCardPayment(localOrderID, customer.email);
                if (existingPayment && existingPayment.paymentMethod !== "APPLE_PAY") {
                    throw benefitPaymentError("MPGS_PAYMENT_METHOD_CONFLICT", 409, "Another payment method is already pending for this order.");
                }
                return mpgsGateway.initializeMpgsPayment({
                    configuration: mpgsConfiguration,
                    order,
                    customerEmail: customer.email,
                    existingPayment,
                    paymentMethod: "APPLE_PAY",
                    persistPayment: persistCardPayment
                });
            });
            console.info(`MPGS Apple Pay session prepared: ${maskMpgsSessionID(result.payment.sessionID)}.`);
            sendJSON(response, 200, mpgsSessionResponse(result.payment));
        } catch (error) {
            console.error("MPGS Apple Pay session creation failed:", error.code || "MPGS_APPLE_SESSION_FAILED");
            const publicError = mpgsGateway.normalizeMpgsError(error);
            sendJSON(response, publicError.statusCode, { error: publicError.message });
        }
        return;
    }

    if (request.method === "POST" && [
        "/api/payments/apple-pay/authorize",
        "/payments/apple-pay/authorize"
    ].includes(url.pathname)) {
        let body;
        let paymentForFailure = null;
        try {
            body = await readBody(request, 16_384);
        } catch (error) {
            const publicError = mpgsGateway.normalizeMpgsError(error);
            sendJSON(response, publicError.statusCode === 413 ? 413 : 400, { error: publicError.message });
            return;
        }
        const authenticated = parseAuthenticatedCustomer(request, response);
        if (!authenticated) return;
        const customer = await resolveCustomerSession(authenticated, response);
        if (!customer) return;
        if (body.paymentTokenData || body.paymentData || body.token) {
            sendJSON(response, 400, { error: "Apple Pay tokens must be stored in the Mastercard SDK session, not sent to Talla." });
            return;
        }
        const localOrderID = normalizeCardPaymentIdentifier(body.localOrderId || body.orderID || body.orderId);
        const sessionID = normalizeCardPaymentIdentifier(body.sessionId, 100);
        if (!localOrderID || !sessionID) {
            sendJSON(response, 400, { error: "Provide a valid orderID and SDK-created sessionId." });
            return;
        }
        try {
            const payment = await findCardPayment(localOrderID, customer.email);
            paymentForFailure = payment;
            const order = payment ? await findOrderByID(payment.localOrderID) : null;
            mpgsGateway.verifyMpgsOrderPayment(payment, order, customer.email);
            if (payment.paymentMethod !== "APPLE_PAY" || !timingSafeStringEqual(sessionID, payment.sessionID)) {
                throw benefitPaymentError("MPGS_SESSION_MISMATCH", 409, "Apple Pay session does not match this order.");
            }
            const applied = await withCardPaymentLock(`purchase:${payment.paymentID}`, async () => {
                const latest = await findCardPaymentByID(payment.paymentID);
                if (!latest) throw benefitPaymentError("MPGS_PAYMENT_NOT_FOUND", 404, "Payment was not found.");
                if (latest.effectsAppliedAt) return { applied: false };
                if (["Declined", "Cancelled", "AuthenticationFailed"].includes(latest.status)) {
                    throw benefitPaymentError("MPGS_PAYMENT_RETRY_REQUIRED", 409, "Start a new payment session to retry this order.");
                }
                const purchaseTransactionID = latest.purchaseTransactionID || createMpgsTransactionID("APAY", latest.paymentID);
                await updateCardPaymentLifecycle(latest.paymentID, { purchaseTransactionID, status: "Processing" });
                const purchaseResponse = await mpgsGateway.executeMpgsPurchase(mpgsConfiguration, {
                    orderId: latest.mpgsOrderID,
                    transactionId: purchaseTransactionID,
                    sessionId: latest.sessionID,
                    amount: latest.amount,
                    walletProvider: "APPLE_PAY"
                });
                mpgsGateway.assertMpgsPaymentAccepted(purchaseResponse);
                const gatewayOrder = await mpgsGateway.retrieveMpgsOrder(mpgsConfiguration, latest.mpgsOrderID);
                return applyConfirmedMpgsPayment(latest.paymentID, gatewayOrder);
            });
            console.info(`MPGS Apple Pay confirmed for order ${localOrderID}: applied=${applied.applied}.`);
            sendJSON(response, 200, { status: "succeeded", orderId: payment.mpgsOrderID, duplicate: !applied.applied });
        } catch (error) {
            if (paymentForFailure && Number(error.statusCode) === 402) {
                try {
                    await updateCardPaymentLifecycle(paymentForFailure.paymentID, { status: "Declined" });
                } catch (storageError) {
                    console.error("MPGS Apple Pay decline could not be recorded:", storageError.code || "MPGS_STORAGE_FAILED");
                }
            }
            console.error(
                "MPGS Apple Pay completion failed:",
                error.code || "MPGS_APPLE_PAY_FAILED",
                mpgsGateway.mpgsErrorLogDetails(error)
            );
            const publicError = mpgsGateway.normalizeMpgsError(error);
            sendJSON(response, publicError.statusCode, { error: publicError.message });
        }
        return;
    }

    if (request.method === "POST" && url.pathname === "/api/payments/card/session") {
        if (!await requireOperationalPayment("cardEnabled", response)) return;
        let body;
        try {
            body = await readBody(request, 16_384);
        } catch (error) {
            const publicError = mpgsGateway.normalizeMpgsError(error);
            sendJSON(response, publicError.statusCode === 413 ? 413 : 400, { error: publicError.message });
            return;
        }

        const authenticated = parseAuthenticatedCustomer(request, response);
        if (!authenticated) {
            return;
        }
        const customer = await resolveCustomerSession(authenticated, response);
        if (!customer) {
            return;
        }
        const localOrderID = normalizeCardPaymentIdentifier(body.orderID || body.orderId || body.localOrderId);
        if (!localOrderID) {
            sendJSON(response, 400, { error: "Provide a valid existing orderID." });
            return;
        }

        try {
            const result = await withCardPaymentLock(`${customer.email}:${localOrderID}`, async () => {
                const order = await findOrderByID(localOrderID);
                const existingPayment = await findPendingCardPayment(localOrderID, customer.email);
                if (existingPayment && existingPayment.paymentMethod !== "CARD") {
                    throw benefitPaymentError("MPGS_PAYMENT_METHOD_CONFLICT", 409, "Another payment method is already pending for this order.");
                }
                return mpgsGateway.initializeMpgsPayment({
                    configuration: mpgsConfiguration,
                    order,
                    customerEmail: customer.email,
                    existingPayment,
                    persistPayment: persistCardPayment
                });
            });
            console.info(
                `MPGS card session ${result.reused ? "reused" : "created"} for order ${localOrderID}: ${maskMpgsSessionID(result.payment.sessionID)}.`
            );
            sendJSON(response, 200, mpgsSessionResponse(result.payment));
        } catch (error) {
            console.error(`MPGS card session creation failed for order ${localOrderID}:`, error.code || "MPGS_SESSION_FAILED");
            const publicError = mpgsGateway.normalizeMpgsError(error);
            sendJSON(response, publicError.statusCode, { error: publicError.message });
        }
        return;
    }

    if (request.method === "POST" && url.pathname === "/api/payments/card/session/retrieve") {
        let body;
        try {
            body = await readBody(request, 16_384);
        } catch (error) {
            const publicError = mpgsGateway.normalizeMpgsError(error);
            sendJSON(response, publicError.statusCode === 413 ? 413 : 400, { error: publicError.message });
            return;
        }
        const authenticated = parseAuthenticatedCustomer(request, response);
        if (!authenticated) {
            return;
        }
        const customer = await resolveCustomerSession(authenticated, response);
        if (!customer) {
            return;
        }
        const identifier = normalizeCardPaymentIdentifier(
            body.paymentSessionId || body.localOrderId || body.orderID || body.orderId
        );
        if (!identifier) {
            sendJSON(response, 400, { error: "Provide a valid orderID or paymentSessionId." });
            return;
        }

        try {
            const payment = await findCardPayment(identifier, customer.email);
            const order = payment ? await findOrderByID(payment.localOrderID) : null;
            mpgsGateway.verifyMpgsOrderPayment(payment, order, customer.email);
            const gatewaySession = await mpgsGateway.retrieveMpgsSession(mpgsConfiguration, payment.sessionID);
            mpgsGateway.verifyMpgsOrderPayment(payment, order, customer.email, gatewaySession);
            await updateCardPaymentSessionVersion(payment.paymentID, gatewaySession.session.version);
            console.info(`MPGS card session retrieved: ${maskMpgsSessionID(payment.sessionID)}.`);
            sendJSON(response, 200, sanitizedMpgsSessionStatus(payment, gatewaySession));
        } catch (error) {
            console.error("MPGS card session retrieval failed:", error.code || "MPGS_RETRIEVE_FAILED");
            const publicError = mpgsGateway.normalizeMpgsError(error);
            sendJSON(response, publicError.statusCode, { error: publicError.message });
        }
        return;
    }

    if (request.method === "POST" && url.pathname === "/api/payments/card/authentication/initiate") {
        let body;
        try {
            body = await readBody(request, 16_384);
        } catch (error) {
            const publicError = mpgsGateway.normalizeMpgsError(error);
            sendJSON(response, publicError.statusCode === 413 ? 413 : 400, { error: publicError.message });
            return;
        }
        const authenticated = parseAuthenticatedCustomer(request, response);
        if (!authenticated) return;
        const customer = await resolveCustomerSession(authenticated, response);
        if (!customer) return;
        const localOrderID = normalizeCardPaymentIdentifier(body.localOrderId || body.orderID || body.orderId);
        const sessionID = normalizeCardPaymentIdentifier(body.sessionId, 100);
        if (!localOrderID || !sessionID) {
            sendJSON(response, 400, { error: "Provide a valid orderID and sessionId." });
            return;
        }
        try {
            const payment = await findCardPayment(localOrderID, customer.email);
            const order = payment ? await findOrderByID(payment.localOrderID) : null;
            mpgsGateway.verifyMpgsOrderPayment(payment, order, customer.email);
            if (payment.paymentMethod !== "CARD" || !timingSafeStringEqual(sessionID, payment.sessionID)) {
                throw benefitPaymentError("MPGS_SESSION_MISMATCH", 409, "Card payment session does not match.");
            }
            if (body.sdkManaged === true) {
                const requestedTransactionID = normalizeCardPaymentIdentifier(body.transactionId, 40);
                if (!requestedTransactionID) {
                    sendJSON(response, 400, { error: "Provide a valid SDK authentication transactionId." });
                    return;
                }
                const transactionID = payment.authenticationTransactionID || requestedTransactionID;
                if (payment.authenticationTransactionID
                    && !timingSafeStringEqual(payment.authenticationTransactionID, requestedTransactionID)) {
                    console.info(`MPGS SDK authentication reused for order ${localOrderID}.`);
                }
                await updateCardPaymentLifecycle(payment.paymentID, {
                    authenticationTransactionID: transactionID,
                    status: "Authenticating",
                    lastGatewayResponseAt: new Date().toISOString()
                });
                sendJSON(response, 200, {
                    authenticationTransactionId: transactionID,
                    sdkManaged: true
                });
                return;
            }
            const transactionID = payment.authenticationTransactionID || createMpgsTransactionID("AUTH");
            const gatewayResponse = await mpgsGateway.initiateMpgsAuthentication(mpgsConfiguration, {
                orderId: payment.mpgsOrderID,
                transactionId: transactionID,
                sessionId: payment.sessionID
            });
            await updateCardPaymentLifecycle(payment.paymentID, {
                authenticationTransactionID: transactionID,
                gatewayResult: String(gatewayResponse.result || "UNKNOWN"),
                status: "Authenticating",
                lastGatewayResponseAt: new Date().toISOString()
            });
            sendJSON(response, 200, {
                authenticationTransactionId: transactionID,
                recommendation: String(gatewayResponse.response?.gatewayRecommendation || "UNKNOWN"),
                gatewayResult: String(gatewayResponse.result || "UNKNOWN")
            });
        } catch (error) {
            console.error("MPGS authentication initiation failed:", error.code || "MPGS_AUTH_INIT_FAILED");
            const publicError = mpgsGateway.normalizeMpgsError(error);
            sendJSON(response, publicError.statusCode, { error: publicError.message });
        }
        return;
    }

    if (request.method === "POST" && url.pathname === "/api/payments/card/authentication/complete") {
        let body;
        try {
            body = await readBody(request, 16_384);
        } catch (error) {
            const publicError = mpgsGateway.normalizeMpgsError(error);
            sendJSON(response, publicError.statusCode === 413 ? 413 : 400, { error: publicError.message });
            return;
        }
        const authenticated = parseAuthenticatedCustomer(request, response);
        if (!authenticated) return;
        const customer = await resolveCustomerSession(authenticated, response);
        if (!customer) return;
        const localOrderID = normalizeCardPaymentIdentifier(body.localOrderId || body.orderID || body.orderId);
        const sessionID = normalizeCardPaymentIdentifier(body.sessionId, 100);
        if (!localOrderID || !sessionID) {
            sendJSON(response, 400, { error: "Provide a valid orderID and sessionId." });
            return;
        }
        try {
            const payment = await findCardPayment(localOrderID, customer.email);
            const order = payment ? await findOrderByID(payment.localOrderID) : null;
            mpgsGateway.verifyMpgsOrderPayment(payment, order, customer.email);
            if (!payment.authenticationTransactionID || !timingSafeStringEqual(sessionID, payment.sessionID)) {
                throw benefitPaymentError("MPGS_AUTHENTICATION_REQUIRED", 409, "Payer authentication was not initiated.");
            }
            const gatewayResponse = await mpgsGateway.authenticateMpgsPayer(mpgsConfiguration, {
                orderId: payment.mpgsOrderID,
                transactionId: payment.authenticationTransactionID,
                sessionId: payment.sessionID,
                amount: payment.amount
            });
            const authenticationOutcome = mpgsGateway.normalizeMpgsAuthenticationOutcome(gatewayResponse);
            await updateCardPaymentLifecycle(payment.paymentID, {
                gatewayResult: authenticationOutcome.result,
                gatewayTransactionResult: authenticationOutcome.transactionStatus,
                status: authenticationOutcome.successful
                    ? "Authenticated"
                    : authenticationOutcome.challengeRequired
                        ? "AwaitingChallenge"
                        : authenticationOutcome.cancelled ? "Cancelled" : "AuthenticationFailed",
                lastGatewayResponseAt: new Date().toISOString()
            });
            sendJSON(response, authenticationOutcome.successful ? 200 : authenticationOutcome.challengeRequired ? 202 : 402, {
                authenticated: authenticationOutcome.successful,
                challengeRequired: authenticationOutcome.challengeRequired,
                cancelled: authenticationOutcome.cancelled,
                transactionStatus: authenticationOutcome.transactionStatus,
                recommendation: String(gatewayResponse.response?.gatewayRecommendation || "UNKNOWN"),
                ...(authenticationOutcome.challengeRequired ? { redirectHtml: authenticationOutcome.redirectHTML } : {})
            });
        } catch (error) {
            console.error("MPGS payer authentication failed:", error.code || "MPGS_AUTH_FAILED");
            const publicError = mpgsGateway.normalizeMpgsError(error);
            sendJSON(response, publicError.statusCode, { error: publicError.message });
        }
        return;
    }

    if (request.method === "POST" && url.pathname === "/api/payments/card/order/retrieve") {
        let body;
        try {
            body = await readBody(request, 16_384);
        } catch (error) {
            const publicError = mpgsGateway.normalizeMpgsError(error);
            sendJSON(response, publicError.statusCode === 413 ? 413 : 400, { error: publicError.message });
            return;
        }
        const authenticated = parseAuthenticatedCustomer(request, response);
        if (!authenticated) return;
        const customer = await resolveCustomerSession(authenticated, response);
        if (!customer) return;
        const identifier = normalizeCardPaymentIdentifier(body.paymentSessionId || body.localOrderId || body.orderID || body.orderId);
        if (!identifier) {
            sendJSON(response, 400, { error: "Provide a valid orderID or paymentSessionId." });
            return;
        }
        try {
            const payment = await findCardPayment(identifier, customer.email);
            const order = payment ? await findOrderByID(payment.localOrderID) : null;
            mpgsGateway.verifyMpgsOrderPayment(payment, order, customer.email);
            const gatewayOrder = await mpgsGateway.retrieveMpgsOrder(mpgsConfiguration, payment.mpgsOrderID);
            let confirmed = false;
            try {
                verifyConfirmedMpgsOrder(payment, order, gatewayOrder);
                confirmed = true;
            } catch (error) {
                if (error.code !== "MPGS_PAYMENT_NOT_APPROVED") throw error;
            }
            sendJSON(response, 200, {
                paymentSessionId: payment.paymentID,
                orderId: payment.mpgsOrderID,
                status: confirmed ? "Captured" : payment.status,
                confirmed,
                amount: payment.amount,
                currency: "BHD"
            });
        } catch (error) {
            console.error("MPGS order retrieval failed:", error.code || "MPGS_ORDER_RETRIEVE_FAILED");
            const publicError = mpgsGateway.normalizeMpgsError(error);
            sendJSON(response, publicError.statusCode, { error: publicError.message });
        }
        return;
    }

    if (request.method === "POST" && url.pathname === "/api/payments/card/complete") {
        let body;
        let paymentForFailure = null;
        try {
            body = await readBody(request, 16_384);
        } catch (error) {
            const publicError = mpgsGateway.normalizeMpgsError(error);
            sendJSON(response, publicError.statusCode === 413 ? 413 : 400, { error: publicError.message });
            return;
        }
        const authenticated = parseAuthenticatedCustomer(request, response);
        if (!authenticated) {
            return;
        }
        const customer = await resolveCustomerSession(authenticated, response);
        if (!customer) {
            return;
        }
        const localOrderID = normalizeCardPaymentIdentifier(body.localOrderId || body.orderID || body.orderId);
        const sessionID = normalizeCardPaymentIdentifier(body.sessionId, 100);
        if (!localOrderID || !sessionID) {
            sendJSON(response, 400, { error: "Provide a valid orderID and sessionId." });
            return;
        }

        try {
            const payment = await findCardPayment(localOrderID, customer.email);
            paymentForFailure = payment;
            const order = payment ? await findOrderByID(payment.localOrderID) : null;
            mpgsGateway.verifyMpgsOrderPayment(payment, order, customer.email);
            if (!timingSafeStringEqual(sessionID, payment.sessionID)) {
                sendJSON(response, 409, { error: "Card payment session does not match this order." });
                return;
            }
            const gatewaySession = await mpgsGateway.retrieveMpgsSession(mpgsConfiguration, payment.sessionID);
            mpgsGateway.verifyMpgsOrderPayment(payment, order, customer.email, gatewaySession);
            await updateCardPaymentSessionVersion(payment.paymentID, gatewaySession.session.version);
            const authenticationOrder = await mpgsGateway.retrieveMpgsOrder(mpgsConfiguration, payment.mpgsOrderID);
            verifyMpgsAuthenticationForPurchase(payment, authenticationOrder);
            const applied = await withCardPaymentLock(`purchase:${payment.paymentID}`, async () => {
                const latest = await findCardPaymentByID(payment.paymentID);
                if (!latest) throw benefitPaymentError("MPGS_PAYMENT_NOT_FOUND", 404, "Payment was not found.");
                if (latest.effectsAppliedAt) return { applied: false };
                if (["Declined", "Cancelled", "AuthenticationFailed"].includes(latest.status)) {
                    throw benefitPaymentError("MPGS_PAYMENT_RETRY_REQUIRED", 409, "Start a new payment session to retry this order.");
                }
                const purchaseTransactionID = latest.purchaseTransactionID || createMpgsTransactionID("PAY", latest.paymentID);
                await updateCardPaymentLifecycle(latest.paymentID, {
                    purchaseTransactionID,
                    status: "Processing"
                });
                const purchaseResponse = await mpgsGateway.executeMpgsPurchase(mpgsConfiguration, {
                    orderId: latest.mpgsOrderID,
                    transactionId: purchaseTransactionID,
                    authenticationTransactionId: latest.authenticationTransactionID,
                    sessionId: latest.sessionID,
                    amount: latest.amount
                });
                mpgsGateway.assertMpgsPaymentAccepted(purchaseResponse);
                const gatewayOrder = await mpgsGateway.retrieveMpgsOrder(mpgsConfiguration, latest.mpgsOrderID);
                return applyConfirmedMpgsPayment(latest.paymentID, gatewayOrder);
            });
            console.info(`MPGS card payment confirmed for order ${localOrderID}: applied=${applied.applied}.`);
            sendJSON(response, 200, {
                status: "succeeded",
                orderId: payment.mpgsOrderID,
                duplicate: !applied.applied
            });
        } catch (error) {
            if (paymentForFailure && Number(error.statusCode) === 402) {
                try {
                    await updateCardPaymentLifecycle(paymentForFailure.paymentID, { status: "Declined" });
                } catch (storageError) {
                    console.error("MPGS card decline could not be recorded:", storageError.code || "MPGS_STORAGE_FAILED");
                }
            }
            console.error(
                "MPGS completion verification failed:",
                error.code || "MPGS_COMPLETE_FAILED",
                mpgsGateway.mpgsErrorLogDetails(error)
            );
            const publicError = mpgsGateway.normalizeMpgsError(error);
            sendJSON(response, publicError.statusCode, { error: publicError.message });
        }
        return;
    }

    if (request.method === "POST" && url.pathname === "/api/payments/click-to-pay/create") {
        if (!await requireOperationalPayment("clickToPayEnabled", response)) return;
        let body;
        try {
            body = await readBody(request, 16_384);
        } catch (error) {
            const publicError = mpgsGateway.normalizeMpgsError(error);
            sendJSON(response, publicError.statusCode === 413 ? 413 : 400, { error: publicError.message });
            return;
        }
        const authenticated = parseAuthenticatedCustomer(request, response);
        if (!authenticated) return;
        const customer = await resolveCustomerSession(authenticated, response);
        if (!customer) return;
        const localOrderID = normalizeCardPaymentIdentifier(body.orderID || body.orderId || body.localOrderId);
        if (!localOrderID) {
            sendJSON(response, 400, { error: "Provide a valid existing orderID." });
            return;
        }
        try {
            const result = await withCardPaymentLock(`${customer.email}:${localOrderID}`, async () => {
                const order = await findOrderByID(localOrderID);
                if (!order) throw benefitPaymentError("MPGS_ORDER_NOT_FOUND", 404, "Order not found.");
                if (!timingSafeStringEqual(normalizeEmail(order.email), normalizeEmail(customer.email))) {
                    throw benefitPaymentError("MPGS_ORDER_FORBIDDEN", 403, "This order does not belong to the authenticated customer.");
                }
                if (String(order.status || "").trim().toLowerCase() !== "pending") {
                    throw benefitPaymentError("MPGS_ORDER_NOT_PAYABLE", 409, "This order is no longer awaiting payment.");
                }
                const existing = await findPendingCardPayment(localOrderID, customer.email);
                if (existing) {
                    throw benefitPaymentError("MPGS_PAYMENT_ALREADY_PENDING", 409, "A payment is already pending for this order.");
                }
                const amount = mpgsGateway.orderAmount(order);
                const identifiers = mpgsGateway.createMpgsIdentifiers();
                const resultToken = crypto.randomBytes(24).toString("base64url");
                const returnURL = publicPaymentURL("/api/payments/click-to-pay/return", resultToken);
                const cancelURL = publicPaymentURL("/api/payments/click-to-pay/return", resultToken, { cancelled: 1 });
                const gatewaySession = await mpgsGateway.initiateMpgsCheckout(mpgsConfiguration, {
                    orderId: identifiers.mpgsOrderID,
                    amount,
                    returnUrl: returnURL,
                    cancelUrl: cancelURL
                });
                const timestamp = new Date().toISOString();
                const payment = await persistCardPayment({
                    paymentID: identifiers.paymentID,
                    localOrderID,
                    mpgsOrderID: identifiers.mpgsOrderID,
                    sessionID: gatewaySession.session.id,
                    sessionVersion: String(gatewaySession.session.version),
                    amount,
                    currency: "BHD",
                    email: customer.email,
                    paymentMethod: "CLICK_TO_PAY",
                    resultTokenHash: sha256Hex(resultToken),
                    successIndicatorHash: sha256Hex(String(gatewaySession.successIndicator || "")),
                    gatewayResult: String(gatewaySession.result || "SUCCESS"),
                    status: "Pending",
                    createdAt: timestamp,
                    updatedAt: timestamp
                });
                return { payment, resultToken };
            });
            console.info(`MPGS Click to Pay session prepared: ${maskMpgsSessionID(result.payment.sessionID)}.`);
            sendJSON(response, 200, {
                paymentUrl: publicPaymentURL("/api/payments/click-to-pay/launch", result.resultToken),
                orderId: result.payment.mpgsOrderID,
                amount: result.payment.amount,
                currency: "BHD"
            });
        } catch (error) {
            console.error("MPGS Click to Pay creation failed:", error.code || "MPGS_CLICK_TO_PAY_FAILED");
            const publicError = mpgsGateway.normalizeMpgsError(error);
            sendJSON(response, publicError.statusCode, { error: publicError.message });
        }
        return;
    }

    if (request.method === "GET" && url.pathname === "/api/payments/click-to-pay/launch") {
        try {
            const resultToken = normalizeCardPaymentIdentifier(url.searchParams.get("payment"), 200);
            const payment = await findCardPaymentByResultToken(resultToken);
            if (!payment || payment.paymentMethod !== "CLICK_TO_PAY") {
                sendHTML(response, 404, renderMpgsResultPage("failure"), { "Cache-Control": "no-store" });
                return;
            }
            sendHTML(response, 200, renderClickToPayLaunch(payment, resultToken), {
                "Cache-Control": "no-store",
                "Referrer-Policy": "no-referrer",
                "X-Content-Type-Options": "nosniff"
            });
        } catch (error) {
            console.error("MPGS Click to Pay launch failed:", error.code || "MPGS_CLICK_LAUNCH_FAILED");
            sendHTML(response, 503, renderMpgsResultPage("failure"), { "Cache-Control": "no-store" });
        }
        return;
    }

    if (request.method === "GET" && url.pathname === "/api/payments/click-to-pay/return") {
        const resultToken = normalizeCardPaymentIdentifier(url.searchParams.get("payment"), 200);
        const cancelled = url.searchParams.get("cancelled") === "1";
        const errored = url.searchParams.get("error") === "1";
        const timedOut = url.searchParams.get("timeout") === "1";
        const resultIndicator = url.searchParams.get("resultIndicator")
            || url.searchParams.get("resultindicator");
        const returnedSessionVersion = String(url.searchParams.get("sessionVersion") || "").trim();
        let state = cancelled ? "cancelled" : errored ? "failure" : "pending";
        try {
            const payment = await findCardPaymentByResultToken(resultToken);
            if (!payment || payment.paymentMethod !== "CLICK_TO_PAY") {
                state = "failure";
            } else if (cancelled || errored || timedOut) {
                await updateCardPaymentLifecycle(payment.paymentID, {
                    status: cancelled ? "Cancelled" : errored ? "Failed" : "Pending",
                    lastGatewayResponseAt: new Date().toISOString(),
                    sessionVersion: returnedSessionVersion || null
                });
                state = cancelled ? "cancelled" : errored ? "failure" : "pending";
            } else if (!mpgsResultIndicatorMatches(payment, resultIndicator)) {
                console.warn("MPGS Click to Pay result indicator did not match.");
                state = "failure";
            } else {
                const order = await findOrderByID(payment.localOrderID);
                mpgsGateway.verifyMpgsOrderPayment(payment, order, payment.email);
                const gatewayOrder = await mpgsGateway.retrieveMpgsOrder(mpgsConfiguration, payment.mpgsOrderID);
                try {
                    const applied = await applyConfirmedMpgsPayment(payment.paymentID, gatewayOrder);
                    console.info(`MPGS Click to Pay confirmed: applied=${applied.applied}.`);
                    state = "success";
                } catch (error) {
                    if (error.code !== "MPGS_PAYMENT_NOT_APPROVED") throw error;
                    await updateCardPaymentLifecycle(payment.paymentID, {
                        status: cancelled ? "Cancelled" : errored ? "Failed" : "Pending",
                        gatewayResult: String(gatewayOrder.result || "UNKNOWN"),
                        lastGatewayResponseAt: new Date().toISOString()
                    });
                }
            }
        } catch (error) {
            console.error(
                "MPGS Click to Pay verification failed:",
                error.code || "MPGS_CLICK_VERIFY_FAILED",
                mpgsGateway.mpgsErrorLogDetails(error)
            );
            state = cancelled ? "cancelled" : errored ? "failure" : "pending";
        }
        sendHTML(response, 200, renderMpgsResultPage(state), {
            "Content-Security-Policy": "default-src 'none'; style-src 'unsafe-inline'; base-uri 'none'; form-action 'none'",
            "Cache-Control": "no-store",
            "Referrer-Policy": "no-referrer",
            "X-Content-Type-Options": "nosniff"
        });
        return;
    }

    if (request.method === "POST" && url.pathname === "/api/payments/benefitpay/session") {
        if (!await requireOperationalPayment("benefitPayEnabled", response)) return;
        let body;
        try {
            body = await readBody(request, 16_384);
        } catch (error) {
            sendJSON(response, error.code === "REQUEST_BODY_TOO_LARGE" ? 413 : 400, { error: "Invalid request." });
            return;
        }
        const authenticated = parseAuthenticatedCustomer(request, response);
        if (!authenticated) return;
        const customer = await resolveCustomerSession(authenticated, response);
        if (!customer) return;
        const orderID = normalizeBenefitIdentifier(body.orderID || body.orderId);
        if (!orderID) {
            sendJSON(response, 400, { error: "Provide a valid existing orderID." });
            return;
        }
        try {
            if (!benefitPayConfigured()) {
                throw benefitPaymentError("BENEFITPAY_NOT_CONFIGURED", 503, "BenefitPay is not configured.");
            }
            const order = await findOrderByID(orderID);
            if (!order) {
                throw benefitPaymentError("BENEFITPAY_ORDER_NOT_FOUND", 404, "Order not found.");
            }
            if (!timingSafeStringEqual(normalizeEmail(order.email), normalizeEmail(customer.email))) {
                throw benefitPaymentError("BENEFITPAY_ORDER_FORBIDDEN", 403, "This order does not belong to the authenticated customer.");
            }
            if (orderCurrency(order) !== "BHD") {
                throw benefitPaymentError("BENEFITPAY_CURRENCY_MISMATCH", 409, "The stored order currency is not BHD.");
            }
            const totalFils = bhdFils(numericOrderTotal(order));
            if (totalFils === null || totalFils <= 0) {
                throw benefitPaymentError("BENEFITPAY_AMOUNT_INVALID", 409, "The stored order does not have a valid payable total.");
            }
            const amount = (totalFils / 1000).toFixed(3);
            const referenceID = createBenefitPayReferenceID();
            const paymentToken = crypto.randomBytes(24).toString("base64url");
            await createBenefitPendingPayment({
                trackID: referenceID,
                orderID,
                email: customer.email,
                amount,
                currency: "BHD",
                resultTokenHash: sha256Hex(paymentToken),
                createdAt: new Date().toISOString()
            });
            console.info(`BenefitPay SDK session prepared for order ${orderID}.`);
            sendJSON(response, 200, {
                appId: benefitPayConfiguration.appID,
                merchantId: benefitPayConfiguration.merchantID,
                merchantName: normalizeBenefitPayMPQRText(benefitPayConfiguration.merchantName, 25),
                merchantCity: normalizeBenefitPayMPQRText(benefitPayConfiguration.merchantCity, 15),
                merchantCategoryCode: benefitPayConfiguration.merchantCategoryCode,
                countryCode: benefitPayConfiguration.countryCode,
                currencyCode: "048",
                amount,
                referenceId: referenceID,
                callbackTag: "tallabenefitpay",
                paymentToken,
                orderId: orderID
            });
        } catch (error) {
            console.error("BenefitPay SDK session creation failed:", error.code || "BENEFITPAY_SESSION_FAILED");
            const publicError = benefitPublicError(error);
            sendJSON(response, publicError.statusCode, { error: publicError.message });
        }
        return;
    }

    if (request.method === "POST" && url.pathname === "/api/payments/benefitpay/confirm") {
        let body;
        try {
            body = await readBody(request, 16_384);
        } catch (error) {
            sendJSON(response, error.code === "REQUEST_BODY_TOO_LARGE" ? 413 : 400, { error: "Invalid request." });
            return;
        }
        const authenticated = parseAuthenticatedCustomer(request, response);
        if (!authenticated) return;
        const customer = await resolveCustomerSession(authenticated, response);
        if (!customer) return;
        const orderID = normalizeBenefitIdentifier(body.orderID || body.orderId);
        const referenceID = normalizeBenefitIdentifier(body.referenceID || body.referenceId);
        const paymentToken = normalizeBenefitIdentifier(body.paymentToken, 255);
        if (!orderID || !referenceID || !paymentToken) {
            sendJSON(response, 400, { error: "Provide a valid BenefitPay payment reference." });
            return;
        }
        try {
            if (!benefitPayConfigured()) {
                throw benefitPaymentError("BENEFITPAY_NOT_CONFIGURED", 503, "BenefitPay is not configured.");
            }
            const payment = await findBenefitPaymentByTrackID(referenceID);
            const order = payment ? await findOrderByID(payment.orderID) : null;
            if (!payment || !order || !timingSafeStringEqual(payment.orderID, orderID)) {
                throw benefitPaymentError("BENEFITPAY_PAYMENT_NOT_FOUND", 404, "BenefitPay payment was not found.");
            }
            if (!timingSafeStringEqual(normalizeEmail(payment.email), normalizeEmail(customer.email))) {
                throw benefitPaymentError("BENEFITPAY_ORDER_FORBIDDEN", 403, "This order does not belong to the authenticated customer.");
            }
            if (!timingSafeStringEqual(sha256Hex(paymentToken), payment.resultTokenHash)) {
                throw benefitPaymentError("BENEFITPAY_TOKEN_MISMATCH", 409, "BenefitPay payment reference does not match.");
            }
            const transaction = await queryBenefitPayTransaction(referenceID);
            const isPaid = String(transaction.status || "").toLowerCase() === "success";
            const notification = {
                trackID: referenceID,
                orderID,
                resultToken: paymentToken,
                amount: String(transaction.amount || ""),
                currency: String(transaction.currency || "").toUpperCase(),
                result: isPaid ? "CAPTURED" : "NOT CAPTURED",
                paymentID: String(transaction.transaction_receipt || transaction.reference_number || ""),
                transactionID: String(transaction.reference_number || transaction.transaction_receipt || ""),
                referenceID: String(transaction.reference_number || ""),
                authCode: String(transaction.authorization_code || ""),
                authResponseCode: isPaid ? "00" : "",
                errorCode: String(transaction.error_code || ""),
                errorText: String(transaction.error_description || "")
            };
            verifyBenefitNotification(payment, order, notification);
            await recordBenefitNotification(
                payment,
                notification,
                sha256Hex(JSON.stringify({ referenceID, status: notification.result }))
            );
            const result = await withBenefitPaymentLock(
                referenceID,
                () => applyBenefitNotification(referenceID, notification)
            );
            console.info(`BenefitPay transaction confirmed for order ${orderID}: applied=${result.applied}.`);
            sendJSON(response, 200, {
                status: isPaid ? "succeeded" : "failed",
                orderId: orderID,
                duplicate: isPaid && !result.applied
            });
        } catch (error) {
            const diagnostic = [
                `code=${error.code || "BENEFITPAY_CONFIRM_FAILED"}`,
                error.upstreamStatus ? `http=${error.upstreamStatus}` : "",
                error.providerStatus ? `providerStatus=${error.providerStatus}` : "",
                error.providerCode ? `providerCode=${error.providerCode}` : "",
                error.providerMessage ? `providerMessage=${error.providerMessage}` : ""
            ].filter(Boolean).join(" ");
            if (error.code === "BENEFITPAY_TRANSACTION_PENDING") {
                console.info(`BenefitPay transaction confirmation pending: ${diagnostic}`);
                sendJSON(response, 202, {
                    status: "pending",
                    orderId: orderID,
                    duplicate: false
                });
                return;
            }
            console.error(`BenefitPay transaction confirmation failed: ${diagnostic}`);
            const publicError = benefitPublicError(error);
            sendJSON(response, publicError.statusCode, { error: publicError.message });
        }
        return;
    }

    if (request.method === "POST" && benefitPathMatches(url.pathname, "/api/payments/benefit/create")) {
        if (!await requireOperationalPayment("benefitEnabled", response)) return;
        let body;
        let pendingTrackID = "";
        try {
            body = await readBody(request, 16_384);
        } catch (error) {
            const publicError = benefitPublicError(error);
            sendJSON(response, publicError.statusCode === 413 ? 413 : 400, { error: publicError.message });
            return;
        }

        try {
            const authenticated = parseAuthenticatedCustomer(request, response);
            if (!authenticated) {
                return;
            }
            const customer = await resolveCustomerSession(authenticated, response);
            if (!customer) {
                return;
            }

            const orderID = normalizeBenefitIdentifier(body.orderID || body.orderId || body.invoiceId);
            if (!orderID) {
                sendJSON(response, 400, { error: "Provide a valid existing orderID." });
                return;
            }
            if (!benefitConfigured()) {
                console.error("BENEFIT payment creation is unavailable because required configuration is missing.");
                sendJSON(response, 503, { error: "BENEFIT checkout is not configured." });
                return;
            }

            const order = await findOrderByID(orderID);
            if (!order) {
                throw benefitPaymentError("BENEFIT_ORDER_NOT_FOUND", 404, "Order not found.");
            }
            if (!timingSafeStringEqual(normalizeEmail(order.email), normalizeEmail(customer.email))) {
                throw benefitPaymentError("BENEFIT_ORDER_FORBIDDEN", 403, "This order does not belong to the authenticated customer.");
            }
            if (orderCurrency(order) !== "BHD") {
                throw benefitPaymentError("BENEFIT_CURRENCY_MISMATCH", 409, "The stored order currency is not BHD.");
            }
            const total = numericOrderTotal(order);
            const totalFils = bhdFils(total);
            if (totalFils === null || totalFils <= 0) {
                throw benefitPaymentError("BENEFIT_AMOUNT_INVALID", 409, "The stored order does not have a valid payable total.");
            }

            const endpointURL = safeConfiguredBenefitURL(
                benefitAPIEndpoint,
                "BENEFIT API endpoint",
                "/payment/API/hosted.htm"
            );
            const notificationURL = safeConfiguredBenefitURL(
                benefitNotificationURL,
                "BENEFIT notification URL",
                "/api/payments/benefit/response"
            ).toString();
            const amount = (totalFils / 1000).toFixed(3);
            const trackID = `T${Date.now()}${crypto.randomBytes(10).toString("hex")}`;
            pendingTrackID = trackID;
            const resultToken = crypto.randomBytes(24).toString("base64url");
            const createdAt = new Date().toISOString();
            await createBenefitPendingPayment({
                trackID,
                orderID,
                email: customer.email,
                amount,
                currency: "BHD",
                resultTokenHash: sha256Hex(resultToken),
                createdAt
            });

            const requestPlaintext = benefitGateway.buildBenefitRequestPlaintext({
                amount,
                tranportalID: benefitTranportalID,
                tranportalPassword: benefitTranportalPassword,
                resourceKey: benefitResourceKey,
                trackID,
                responseURL: notificationURL,
                errorURL: notificationURL,
                orderID,
                resultToken
            });
            const encryptedTransactionData = benefitGateway.encryptBenefitPayload(
                requestPlaintext,
                benefitResourceKey
            );
            const upstreamResponse = await fetch(endpointURL, {
                method: "POST",
                headers: {
                    "Content-Type": "application/json",
                    Accept: "application/json",
                    charset: "utf8"
                },
                body: benefitGateway.buildBenefitAPIRequestBody(
                    benefitTranportalID,
                    encryptedTransactionData
                ),
                signal: AbortSignal.timeout(15_000)
            });
            const responseText = await upstreamResponse.text();
            if (responseText.length > 131_072) {
                throw benefitPaymentError("BENEFIT_INVALID_RESPONSE", 502, "BENEFIT returned an invalid response.");
            }
            let upstreamPayload;
            try {
                upstreamPayload = JSON.parse(responseText);
            } catch (error) {
                throw benefitPaymentError("BENEFIT_INVALID_RESPONSE", 502, "BENEFIT returned an invalid response.");
            }
            const result = Array.isArray(upstreamPayload) ? upstreamPayload[0] : upstreamPayload;
            if (!upstreamResponse.ok || String(result?.status || "") !== "1" || !result?.result) {
                throw benefitPaymentError("BENEFIT_INITIATION_FAILED", 502, "BENEFIT could not create the hosted payment.");
            }
            const paymentURL = validateBenefitHostedPaymentURL(result.result);
            await updateBenefitPaymentInitiation(trackID, paymentURL, "Initiated");
            console.info(`BENEFIT payment initiated for order ${orderID} with track ${trackID}.`);
            sendJSON(response, 200, {
                paymentUrl: paymentURL,
                trackId: trackID
            });
        } catch (error) {
            if (pendingTrackID) {
                try {
                    await updateBenefitPaymentInitiation(pendingTrackID, null, "InitiationFailed");
                } catch (storageError) {
                    console.error(
                        `BENEFIT initiation failure could not be recorded for track ${pendingTrackID}:`,
                        storageError.code || "BENEFIT_STORAGE_FAILED"
                    );
                }
            }
            console.error("BENEFIT payment initiation failed:", error.code || "BENEFIT_INITIATION_FAILED");
            const publicError = benefitPublicError(error);
            sendJSON(response, publicError.statusCode, { error: publicError.message });
        }
        return;
    }

    if (request.method === "POST" && benefitPathMatches(url.pathname, "/api/payments/benefit/status")) {
        let body;
        try {
            body = await readBody(request, 4_096);
        } catch (error) {
            const publicError = benefitPublicError(error);
            sendJSON(response, publicError.statusCode === 413 ? 413 : 400, { error: publicError.message });
            return;
        }

        try {
            const authenticated = parseAuthenticatedCustomer(request, response);
            if (!authenticated) {
                return;
            }
            const customer = await resolveCustomerSession(authenticated, response);
            if (!customer) {
                return;
            }
            const orderID = normalizeBenefitIdentifier(body.orderID || body.orderId);
            if (!orderID) {
                sendJSON(response, 400, { error: "Provide a valid existing orderID." });
                return;
            }
            const order = await findOrderByID(orderID);
            if (!order) {
                throw benefitPaymentError("BENEFIT_ORDER_NOT_FOUND", 404, "Order not found.");
            }
            if (!timingSafeStringEqual(normalizeEmail(order.email), normalizeEmail(customer.email))) {
                throw benefitPaymentError("BENEFIT_ORDER_FORBIDDEN", 403, "This order does not belong to the authenticated customer.");
            }
            const payment = await findBenefitPaymentByOrderID(orderID);
            if (!payment || !timingSafeStringEqual(normalizeEmail(payment.email), normalizeEmail(customer.email))) {
                throw benefitPaymentError("BENEFIT_PAYMENT_NOT_FOUND", 404, "BENEFIT payment was not found.");
            }
            sendJSON(response, 200, {
                orderId: orderID,
                ...benefitClientPaymentStatus(payment)
            });
        } catch (error) {
            const publicError = benefitPublicError(error);
            sendJSON(response, publicError.statusCode, { error: publicError.message });
        }
        return;
    }

    if (request.method === "POST" && benefitPathMatches(url.pathname, "/api/payments/benefit/response")) {
        let fallbackErrorURL;
        try {
            fallbackErrorURL = benefitResultURL(benefitErrorURL);
        } catch (error) {
            sendJSON(response, 503, { error: "BENEFIT callback is not configured." });
            return;
        }

        let notification;
        let payment;
        try {
            const rawBody = await readRawBody(request, 65_536);
            const callback = parseBenefitCallbackRequest(rawBody, request.headers["content-type"]);
            if (callback.trandata) {
                const decrypted = benefitGateway.decryptBenefitPayload(callback.trandata, benefitResourceKey);
                const record = benefitGateway.parseBenefitNotificationPlaintext(decrypted);
                notification = benefitGateway.normalizeBenefitNotification(record);
            } else {
                notification = benefitGateway.normalizeBenefitNotification(callback);
            }

            notification.trackID = normalizeBenefitIdentifier(notification.trackID);
            notification.resultToken = normalizeBenefitIdentifier(notification.resultToken, 200);
            if (!notification.trackID) {
                throw benefitPaymentError("BENEFIT_TRACK_MISSING", 400, "BENEFIT callback is missing a track ID.");
            }
            payment = await findBenefitPaymentByTrackID(notification.trackID);
            const order = payment ? await findOrderByID(payment.orderID) : null;
            verifyBenefitNotification(payment, order, notification);
            const notificationHash = crypto.createHash("sha256").update(rawBody).digest("hex");
            await recordBenefitNotification(payment, notification, notificationHash);

            const isCaptured = notification.result === "CAPTURED"
                && notification.authResponseCode === "00"
                && !notification.errorCode;
            const redirectURL = benefitResultURL(
                isCaptured ? benefitSuccessURL : benefitErrorURL,
                notification.resultToken
            );
            sendBenefitRedirectAcknowledgement(response, redirectURL);
            console.info(
                `BENEFIT notification recorded for track ${notification.trackID}: result=${notification.result || "ERROR"}.`
            );
            setImmediate(() => {
                void withBenefitPaymentLock(
                    notification.trackID,
                    () => applyBenefitNotification(notification.trackID, notification)
                ).then((result) => {
                    console.info(
                        `BENEFIT notification processed for track ${notification.trackID}: applied=${result.applied}.`
                    );
                }).catch((error) => {
                    console.error(
                        `BENEFIT notification processing failed for track ${notification.trackID}:`,
                        error.code || "BENEFIT_PROCESSING_FAILED"
                    );
                });
            });
        } catch (error) {
            const validationDetails = Array.isArray(error.validationIssues) && error.validationIssues.length > 0
                ? ` missing=${error.validationIssues.join(",")}`
                : "";
            console.error(
                `BENEFIT notification rejected${notification?.trackID ? ` for track ${notification.trackID}` : ""}:`,
                `${error.code || "BENEFIT_CALLBACK_INVALID"}${validationDetails}`
            );
            sendBenefitRedirectAcknowledgement(response, fallbackErrorURL);
        }
        return;
    }

    const isBenefitBrowserResultRequest = request.method === "GET"
        ? isBenefitBrowserReturnPath(url.pathname)
        : request.method === "POST"
            && isBenefitBrowserReturnPath(url.pathname)
            && !benefitPathMatches(url.pathname, "/api/payments/benefit/response");
    if (isBenefitBrowserResultRequest) {
        const htmlHeaders = benefitResultPageHeaders();
        try {
            let returnURL = url;
            if (request.method === "POST") {
                const rawBody = await readRawBody(request, 16_384);
                const formParameters = new URLSearchParams(rawBody.toString("utf8"));
                returnURL = new URL(url);
                for (const [key, value] of formParameters) {
                    if (!returnURL.searchParams.has(key)) {
                        returnURL.searchParams.set(key, value);
                    }
                }
            }
            const payment = await findBenefitPaymentForBrowserReturn(returnURL);
            sendHTML(response, 200, renderBenefitResultPage(payment), htmlHeaders);
        } catch (error) {
            console.error("BENEFIT browser return failed:", error.code || error.message || "BENEFIT_BROWSER_RETURN_FAILED");
            sendHTML(response, 200, renderBenefitResultPage(null), htmlHeaders);
        }
        return;
    }

    if (request.method === "GET" && url.pathname === "/") {
        const htmlHeaders = benefitResultPageHeaders();
        try {
            const payment = await findBenefitPaymentForBrowserReturn(url);
            sendHTML(response, 200, renderBenefitResultPage(payment), htmlHeaders);
        } catch (error) {
            console.error("BENEFIT root return page failed:", error.code || error.message || "BENEFIT_ROOT_RETURN_FAILED");
            sendHTML(response, 200, renderBenefitResultPage(null), htmlHeaders);
        }
        return;
    }

    if (request.method === "GET" && url.pathname === "/orders") {
        const requestedEmail = normalizeEmail(url.searchParams.get("email"));
        const authenticated = parseAuthenticatedCustomer(request, response, requestedEmail || null);
        if (!authenticated) {
            return;
        }

        const customer = await resolveCustomerSession(authenticated, response);
        if (!customer) {
            return;
        }

        const customerAccount = await getAccountByEmail(customer.email);
        if (!customerAccount) {
            sendJSON(response, 404, { error: "Account not found" });
            return;
        }

        try {
            await syncRecentShopifyOrdersForEmail(customer.email);
        } catch (error) {
            console.warn(`Shopify order sync skipped for ${customer.email}:`, error.message);
        }

        const customerOrders = await ordersPayload(customer.email);
        customerOrders
            .filter((order) => completedOrderStatuses().has(order.status))
            .forEach((order) => queueShopifyOrderExport(order.id));
        sendJSON(response, 200, customerOrders);
        return;
    }

    if (request.method === "POST" && url.pathname === "/orders/customer-action") {
        try {
            const body = await readBody(request);
            const authenticated = parseAuthenticatedCustomer(request, response);
            if (!authenticated) return;
            const customer = await resolveCustomerSession(authenticated, response);
            if (!customer) return;
            const result = await createCustomerOrderAction(
                customer.email,
                body.orderID,
                body.action,
                body.note
            );
            const errors = {
                invalid_request: [400, "Provide an order and a valid customer action."],
                not_found: [404, "Order not found."],
                not_cancellable: [409, "This order can no longer be cancelled."]
            };
            if (!result.order) {
                const [statusCode, message] = errors[result.reason] || [400, "Unable to update this order."];
                sendJSON(response, statusCode, { error: message });
                return;
            }
            await createAdminAuditLog({
                adminUser: "customer",
                action: `customer_order_${String(body.action || "action").trim().toLowerCase()}`,
                targetEmail: customer.email,
                detail: `Customer submitted an order action for ${body.orderID}`,
                metadata: { orderID: body.orderID, action: body.action }
            });
            sendJSON(response, 200, { orders: await ordersPayload(customer.email) });
        } catch (error) {
            sendJSON(response, 400, { error: "Invalid customer order action." });
        }
        return;
    }

    if (request.method === "POST" && url.pathname === "/orders/cafe-pass/swap") {
        try {
            const body = await readBody(request);
            const authenticated = parseAuthenticatedCustomer(request, response);
            if (!authenticated) return;
            const customer = await resolveCustomerSession(authenticated, response);
            if (!customer) return;
            const orderID = String(body.orderID || "").trim();
            const variantID = String(body.variantId || "").trim();
            if (!orderID || !variantID.startsWith("gid://shopify/ProductVariant/")) {
                sendJSON(response, 400, { error: "Choose a valid ready-made drink." }); return;
            }
            const catalog = await shopifyAdminGraphQLRequest(`query CafePassSwap($ids: [ID!]!) {
                nodes(ids: $ids) { ... on ProductVariant { id displayName title price availableForSale product { productType collections(first: 20) { nodes { handle } } } } }
            }`, { ids: [variantID] });
            const variant = (catalog.nodes || []).find((item) => item?.id === variantID);
            if (!variant || variant.availableForSale === false || !isEligibleDrink(variant)) {
                sendJSON(response, 409, { error: "Choose an available ready-made drink." }); return;
            }
            const requestedPriceFils = Math.round(Number(variant.price) * 1000);
            if (database.isEnabled()) {
                const client = await database.connect();
                try {
                    await client.query("BEGIN");
                    const result = await client.query("SELECT id,email,title,total,status,items,details,created_at,updated_at FROM orders WHERE id=$1 FOR UPDATE", [orderID]);
                    if (!result.rowCount || normalizeEmail(result.rows[0].email) !== normalizeEmail(customer.email)) {
                        await client.query("ROLLBACK"); sendJSON(response, 404, { error: "Pass order not found." }); return;
                    }
                    const order = orderRowToRecord(result.rows[0]);
                    const pass = order.details?.cafePass;
                    if (!pass || pass.status !== "active" || !pass.expiresAt || Date.parse(pass.expiresAt) <= Date.now() || Number(pass.redeemedCredits) >= 20) {
                        await client.query("ROLLBACK"); sendJSON(response, 409, { error: "This pass has no unredeemed active credits to swap." }); return;
                    }
                    if (!Number.isFinite(requestedPriceFils) || requestedPriceFils > Number(pass.unitPriceFils || 0)) {
                        await client.query("ROLLBACK"); sendJSON(response, 409, { error: "Pass swaps are limited to drinks at the original price or less." }); return;
                    }
                    const details = { ...order.details, cafePass: { ...pass, drinkName: String(variant.displayName || variant.title || "Drink").slice(0,180), variantId: variantID } };
                    await client.query("UPDATE orders SET details=$2::jsonb,updated_at=NOW() WHERE id=$1", [orderID, JSON.stringify(details)]);
                    await client.query("COMMIT");
                } catch (error) { await client.query("ROLLBACK"); throw error; }
                finally { client.release(); }
            } else {
                const store = readJSON(ordersStorePath);
                const email = normalizeEmail(customer.email);
                const orders = store.orders[email] || [];
                const index = orders.findIndex((entry) => entry.id === orderID);
                if (index < 0) { sendJSON(response, 404, { error: "Pass order not found." }); return; }
                const order = orders[index]; const pass = order.details?.cafePass;
                if (order.email !== email || !pass || pass.status !== "active" || !pass.expiresAt || Date.parse(pass.expiresAt) <= Date.now() || Number(pass.redeemedCredits) >= 20) {
                    sendJSON(response, 409, { error: "This pass has no unredeemed active credits to swap." }); return;
                }
                if (!Number.isFinite(requestedPriceFils) || requestedPriceFils > Number(pass.unitPriceFils || 0)) {
                    sendJSON(response, 409, { error: "Pass swaps are limited to drinks at the original price or less." }); return;
                }
                orders[index] = { ...order, details: { ...order.details, cafePass: { ...pass, drinkName: String(variant.displayName || variant.title || "Drink").slice(0,180), variantId: variantID } }, updatedAt: new Date().toISOString() };
                store.orders[email] = orders; writeJSON(ordersStorePath, store);
            }
            await createAdminAuditLog({ adminUser: "customer", action: "cafe_pass_drink_swapped", targetEmail: customer.email, detail: `Café pass drink changed for order ${orderID}`, metadata: { orderID, variantID } });
            sendJSON(response, 200, { orders: await ordersPayload(customer.email) });
        } catch (error) { sendJSON(response, 400, { error: "Unable to change the café pass drink." }); }
        return;
    }

    if (request.method === "POST" && url.pathname === "/orders/coffee-club/manage") {
        try {
            const body = await readBody(request);
            const authenticated = parseAuthenticatedCustomer(request, response);
            if (!authenticated) return;
            const customer = await resolveCustomerSession(authenticated, response);
            if (!customer) return;

            const orderID = String(body.orderID || body.id || "").trim();
            const action = String(body.action || "").trim().toLowerCase();
            const allowedActions = new Set(["pause", "resume", "skip_next", "request_cancel", "request_refund", "update_preferences"]);
            if (!orderID || !allowedActions.has(action)) {
                sendJSON(response, 400, { error: "Provide an orderID and a valid Coffee Club action." });
                return;
            }
            let preferenceChanges = {};
            if (action === "update_preferences") {
                const order = await findOrderByID(orderID);
                const club = order && normalizeEmail(order.email) === normalizeEmail(customer.email)
                    ? normalizeOrderDetails(order.details).coffeeClub
                    : null;
                if (!club) {
                    sendJSON(response, 404, { error: "Coffee Club plan not found." });
                    return;
                }
                const requestedItems = Array.isArray(body.coffeeItems) && body.coffeeItems.length
                    ? body.coffeeItems
                    : body.variantId ? [{ variantId: body.variantId, quantity: 1 }] : [];
                const variantIDs = requestedItems.map((item) => String(item?.variantId || "").trim());
                if (!requestedItems.length || requestedItems.length > 6
                    || variantIDs.some((id) => !id.startsWith("gid://shopify/ProductVariant/"))
                    || new Set(variantIDs).size !== variantIDs.length) {
                    sendJSON(response, 400, { error: "Choose up to six distinct products for the next shipment." });
                    return;
                }
                const catalog = await shopifyAdminGraphQLRequest(`query CoffeeClubPreferenceVariants($ids: [ID!]!) {
                    nodes(ids: $ids) { ... on ProductVariant { id availableForSale product { title productType tags collections(first: 20) { nodes { handle } } } } }
                }`, { ids: variantIDs });
                const variants = new Map((catalog.nodes || []).filter(Boolean).map((variant) => [variant.id, variant]));
                const validatedItems = [];
                for (const item of requestedItems) {
                    const variantID = String(item.variantId).trim();
                    const variant = variants.get(variantID);
                    const quantity = Number(item.quantity || 1);
                    if (!variant || variant.availableForSale === false
                        || !Number.isInteger(quantity) || quantity < 1 || quantity > 12
                        || !coffeeClubProductEligible(club.planType, variant)) {
                        sendJSON(response, 409, { error: "Choose available products that match this plan." });
                        return;
                    }
                    validatedItems.push({
                        coffeeName: String(variant.product?.title || "Coffee").slice(0, 180),
                        variantId: variantID,
                        quantity
                    });
                }
                preferenceChanges = { coffeeItems: validatedItems };
            }
            if (action === "update_preferences") {
                const fulfillment = body.fulfillment && typeof body.fulfillment === "object" ? body.fulfillment : null;
                if (fulfillment && String(fulfillment.countryCode || "").trim().toUpperCase() !== "BH") {
                    sendJSON(response, 409, { error: "Coffee Club delivery changes must use a Bahrain address." });
                    return;
                }
            }
            const result = await updateCoffeeClubShipmentByID(orderID, action, customer.email, {
                reason: body.reason,
                note: body.note,
                coffeeName: body.coffeeName,
                variantId: body.variantId,
                coffeeItems: preferenceChanges.coffeeItems || body.coffeeItems,
                fulfillment: body.fulfillment
            }, customer.email);
            if (!result.order) {
                const errors = {
                    not_found: [404, "Order not found."],
                    not_coffee_club: [409, "This is not a Coffee Club order."],
                    invalid_transition: [409, "That Coffee Club action is not available in the current state."]
                };
                const [statusCode, message] = errors[result.reason] || [400, "Unable to update Coffee Club."];
                sendJSON(response, statusCode, { error: message });
                return;
            }
            await createAdminAuditLog({
                adminUser: "customer",
                action: `coffee_club_customer_${action}`,
                targetEmail: customer.email,
                detail: `Customer requested Coffee Club action ${action} for order ${orderID}`,
                metadata: { orderID, action }
            });
            sendJSON(response, 200, { order: result.order, orders: await ordersPayload(customer.email) });
        } catch (error) {
            sendJSON(response, 400, { error: "Invalid Coffee Club update." });
        }
        return;
    }

    if (request.method === "GET" && url.pathname === "/taste-memory") {
        const requestedEmail = normalizeEmail(url.searchParams.get("email"));
        const authenticated = parseAuthenticatedCustomer(request, response, requestedEmail || null);
        if (!authenticated) {
            return;
        }

        const customer = await resolveCustomerSession(authenticated, response);
        if (!customer) {
            return;
        }

        sendJSON(response, 200, await tasteMemoryPayload(customer.email));
        return;
    }

    if (request.method === "GET" && url.pathname === "/gulf-coffee-map/ratings") {
        const authenticated = parseAuthenticatedCustomer(request, response);
        if (!authenticated) return;
        const customer = await resolveCustomerSession(authenticated, response);
        if (!customer) return;
        const store = normalizeGulfCoffeeMapStore(readJSON(gulfCoffeeMapStorePath));
        sendJSON(response, 200, { ratings: gulfCoffeeRatingsFor(store, customer.email) });
        return;
    }

    if (request.method === "POST" && url.pathname === "/gulf-coffee-map/ratings") {
        try {
            const body = await readBody(request, 32_768);
            const authenticated = parseAuthenticatedCustomer(request, response);
            if (!authenticated) return;
            const customer = await resolveCustomerSession(authenticated, response);
            if (!customer) return;
            const store = normalizeGulfCoffeeMapStore(readJSON(gulfCoffeeMapStorePath));
            const rating = saveGulfCoffeeRating(store, customer.email, body);
            if (!rating) {
                sendJSON(response, 400, { error: "Provide a spot, offering and a rating from 1 to 5." });
                return;
            }
            writeJSON(gulfCoffeeMapStorePath, store);
            sendJSON(response, 201, {
                rating,
                ratings: gulfCoffeeRatingsFor(store, customer.email)
            });
        } catch (error) {
            sendJSON(response, error.code === "REQUEST_BODY_TOO_LARGE" ? 413 : 400, { error: "Invalid Gulf Coffee Map rating payload." });
        }
        return;
    }

    if (request.method === "GET" && url.pathname === "/gulf-coffee-map/visits") {
        const authenticated = parseAuthenticatedCustomer(request, response);
        if (!authenticated) return;
        const customer = await resolveCustomerSession(authenticated, response);
        if (!customer) return;
        const account = await ensureLoyaltyAccount(customer.email);
        sendJSON(response, 200, {
            visitedSpotIDs: Array.isArray(account.visitedCafeIDs) ? account.visitedCafeIDs : [],
            loyalty: loyaltyPayload(account)
        });
        return;
    }

    if (request.method === "GET" && url.pathname === "/gulf-coffee-map/events/rsvps") {
        const authenticated = parseAuthenticatedCustomer(request, response);
        if (!authenticated) return;
        const customer = await resolveCustomerSession(authenticated, response);
        if (!customer) return;
        const store = normalizeGulfCoffeeMapStore(readJSON(gulfCoffeeMapStorePath));
        sendJSON(response, 200, { rsvps: gulfCoffeeEventRSVPsFor(store, customer.email) });
        return;
    }

    if (request.method === "POST" && url.pathname === "/gulf-coffee-map/events/rsvp") {
        try {
            const body = await readBody(request, 16_384);
            const authenticated = parseAuthenticatedCustomer(request, response);
            if (!authenticated) return;
            const customer = await resolveCustomerSession(authenticated, response);
            if (!customer) return;
            const store = normalizeGulfCoffeeMapStore(readJSON(gulfCoffeeMapStorePath));
            const rsvp = saveGulfCoffeeEventRSVP(store, customer.email, body);
            if (!rsvp) {
                sendJSON(response, 404, { error: "That event is no longer available." });
                return;
            }
            writeJSON(gulfCoffeeMapStorePath, store);
            sendJSON(response, 201, { status: "reserved", rsvp });
        } catch (error) {
            sendJSON(response, error.code === "REQUEST_BODY_TOO_LARGE" ? 413 : 400, { error: "Invalid event RSVP payload." });
        }
        return;
    }

    if (request.method === "POST" && url.pathname === "/gulf-coffee-map/visits") {
        try {
            const body = await readBody(request, 16_384);
            const authenticated = parseAuthenticatedCustomer(request, response);
            if (!authenticated) return;
            const customer = await resolveCustomerSession(authenticated, response);
            if (!customer) return;
            const spotID = String(body.spotID || body.spotId || "").trim().slice(0, 100).toLowerCase();
            if (!spotID) { sendJSON(response, 400, { error: "spotID is required." }); return; }
            const directory = gulfCoffeeDirectoryFor(normalizeGulfCoffeeMapStore(readJSON(gulfCoffeeMapStorePath)));
            if (!directory.some((place) => String(place.id).toLowerCase() === spotID)) {
                sendJSON(response, 404, { error: "That Gulf Coffee Map place is not available." });
                return;
            }
            const account = await ensureLoyaltyAccount(customer.email);
            const transactionID = `gulf-map-visit:${spotID}`;
            if (account.transactions?.some((transaction) => transaction.id === transactionID)) {
                sendJSON(response, 200, { status: "already_recorded", loyalty: loyaltyPayload(account) });
                return;
            }
            let pointsAwarded = 10;
            const updated = await updateLoyaltyAccount(customer.email, (loyaltyAccount) => {
                loyaltyAccount.transactions = Array.isArray(loyaltyAccount.transactions) ? loyaltyAccount.transactions : [];
                loyaltyAccount.visitedCafeIDs = Array.isArray(loyaltyAccount.visitedCafeIDs) ? loyaltyAccount.visitedCafeIDs : [];
                const isNewSpot = !loyaltyAccount.visitedCafeIDs.includes(spotID);
                if (isNewSpot) loyaltyAccount.visitedCafeIDs.push(spotID);
                loyaltyAccount.crossCafeVisits = loyaltyAccount.visitedCafeIDs.length;
                loyaltyAccount.pointsBalance += 10;
                if (isNewSpot && loyaltyAccount.visitedCafeIDs.length >= 2 && !loyaltyAccount.transactions.some((transaction) => transaction.id === "cross-cafe:2")) {
                    loyaltyAccount.pointsBalance += 25;
                    pointsAwarded += 25;
                    loyaltyAccount.transactions.unshift({ id: "cross-cafe:2", type: "earn", points: 25, note: "Cross-café reward", createdAt: new Date().toISOString() });
                }
                const today = new Date().toISOString().slice(0, 10);
                const previous = loyaltyAccount.lastVisitDate ? Date.parse(`${loyaltyAccount.lastVisitDate}T00:00:00Z`) : NaN;
                const current = Date.parse(`${today}T00:00:00Z`);
                const isYesterday = Number.isFinite(previous) && current - previous === 86_400_000;
                const isToday = Number.isFinite(previous) && current === previous;
                loyaltyAccount.visitStreakDays = isToday ? Number(loyaltyAccount.visitStreakDays || 0) : (isYesterday ? Number(loyaltyAccount.visitStreakDays || 0) + 1 : 1);
                loyaltyAccount.lastVisitDate = today;
                if (!isToday && loyaltyAccount.visitStreakDays >= 3) {
                    const streakID = `visit-streak:${today}`;
                    if (!loyaltyAccount.transactions.some((transaction) => transaction.id === streakID)) {
                        loyaltyAccount.pointsBalance += 15;
                        pointsAwarded += 15;
                        loyaltyAccount.transactions.unshift({ id: streakID, type: "earn", points: 15, note: `${loyaltyAccount.visitStreakDays}-day visit streak`, createdAt: new Date().toISOString() });
                    }
                }
                loyaltyAccount.transactions.unshift({ id: transactionID, type: "earn", points: 10, note: `Gulf Coffee Map visit • ${spotID}`, createdAt: new Date().toISOString() });
            });
            sendJSON(response, 201, { status: "recorded", pointsAwarded, loyalty: loyaltyPayload(updated) });
        } catch (error) {
            sendJSON(response, error.code === "REQUEST_BODY_TOO_LARGE" ? 413 : 400, { error: "Invalid Gulf Coffee Map visit payload." });
        }
        return;
    }

    if (request.method === "POST" && url.pathname === "/taste-memory/save") {
        try {
            const body = await readBody(request);
            const requestedEmail = normalizeEmail(body.email);
            const authenticated = parseAuthenticatedCustomer(request, response, requestedEmail || null);
            if (!authenticated) {
                return;
            }

            const customer = await resolveCustomerSession(authenticated, response);
            if (!customer) {
                return;
            }

            const record = await saveTasteMemoryRecord(customer.email, body);
            if (!record) {
                sendJSON(response, 400, { error: "Invalid taste memory payload." });
                return;
            }

            sendJSON(response, 200, {
                record,
                tasteMemory: await tasteMemoryPayload(customer.email)
            });
        } catch (error) {
            sendJSON(response, 400, { error: "Invalid taste memory payload." });
        }
        return;
    }

    if (request.method === "POST" && url.pathname === "/coffee-data/sync") {
        try {
            const body = await readBody(request);
            const authenticated = parseAuthenticatedCustomer(request, response);
            if (!authenticated) return;
            const customer = await resolveCustomerSession(authenticated, response);
            if (!customer) return;
            const deviceID = trimText(body.deviceID, 100);
            if (!deviceID) { sendJSON(response, 400, { error: "deviceID is required." }); return; }
            const result = await synchronizeCoffeeRecords(customer.email, deviceID, body.cursor, body.changes);
            sendJSON(response, 200, result);
        } catch (error) {
            console.error("Coffee data sync failed:", error);
            sendJSON(response, error.statusCode || 500, { error: error.statusCode ? "Invalid coffee sync payload." : "Coffee sync unavailable." });
        }
        return;
    }

    if (request.method === "GET" && url.pathname === "/customer-library") {
        const authenticated = parseAuthenticatedCustomer(request, response);
        if (!authenticated) return;

        const customer = await resolveCustomerSession(authenticated, response);
        if (!customer) return;

        sendJSON(response, 200, await customerLibraryPayload(customer.email));
        return;
    }

    if (request.method === "POST" && url.pathname === "/customer-library") {
        try {
            const body = await readBody(request);
            const authenticated = parseAuthenticatedCustomer(request, response);
            if (!authenticated) return;

            const customer = await resolveCustomerSession(authenticated, response);
            if (!customer) return;

            const library = await mutateCustomerLibrary(customer.email, body);
            if (!library) {
                sendJSON(response, 400, { error: "Invalid customer library payload." });
                return;
            }
            await awardMonthlyMissionIfComplete(customer.email, library.brewJournal);
            sendJSON(response, 200, library);
        } catch (error) {
            sendJSON(response, 400, { error: "Invalid customer library payload." });
        }
        return;
    }

    if (request.method === "GET" && url.pathname === "/community/recipes") {
        const authenticated = parseAuthenticatedCustomer(request, response);
        if (!authenticated) return;
        const customer = await resolveCustomerSession(authenticated, response);
        if (!customer) return;
        const store = readJSON(communityRecipesStorePath);
        const recipes = Array.isArray(store.recipes) ? store.recipes : [];
        sendJSON(response, 200, { recipes: recipes
            .filter((recipe) => recipe.status === "approved" || recipe.authorEmail === customer.email)
            .map(({ authorEmail, ...recipe }) => ({ ...recipe, canEdit: authorEmail === customer.email })) });
        return;
    }

    if (request.method === "POST" && url.pathname === "/community/recipes/brew-result") {
        try {
            const body = await readBody(request);
            const authenticated = parseAuthenticatedCustomer(request, response);
            if (!authenticated) return;
            const customer = await resolveCustomerSession(authenticated, response);
            if (!customer) return;
            const recipeID = trimText(body.id, 160);
            if (!recipeID) { sendJSON(response, 400, { error: "Recipe id is required." }); return; }
            const store = readJSON(communityRecipesStorePath);
            const recipe = (Array.isArray(store.recipes) ? store.recipes : []).find((item) => item.id === recipeID && (item.status === "approved" || item.authorEmail === customer.email));
            if (!recipe) { sendJSON(response, 404, { error: "Recipe not found." }); return; }
            recipe.totalBrews = Math.max(0, Math.round(Number(recipe.totalBrews) || 0)) + 1;
            recipe.successfulBrews = Math.min(recipe.totalBrews, Math.max(0, Math.round(Number(recipe.successfulBrews) || 0)) + (body.successful === true ? 1 : 0));
            recipe.lastBrewedAt = new Date().toISOString();
            writeJSON(communityRecipesStorePath, store);
            sendJSON(response, 200, { recipe: { ...recipe, canEdit: recipe.authorEmail === customer.email } });
        } catch (error) {
            sendJSON(response, 400, { error: "Invalid brew result payload." });
        }
        return;
    }

    if (request.method === "GET" && url.pathname === "/community/espresso/machines") {
        sendJSON(response, 200, { machines: espressoMachineCatalog });
        return;
    }

    if (request.method === "POST" && url.pathname === "/community/espresso/profiles") {
        try {
            const body = await readBody(request);
            const authenticated = parseAuthenticatedCustomer(request, response);
            if (!authenticated) return;
            const customer = await resolveCustomerSession(authenticated, response);
            if (!customer) return;
            const profile = normalizeProfile(body, customer.email);
            if (!profile) { sendJSON(response, 400, { error: "A profile title and machine are required." }); return; }
            const store = readJSON(espressoCommunityStorePath);
            store.profiles = Array.isArray(store.profiles) ? store.profiles : [];
            store.profiles = store.profiles.filter((item) => !(item.id === profile.id && item.ownerEmail === customer.email));
            store.profiles.unshift(profile);
            store.profiles = store.profiles.slice(0, 1_000);
            writeJSON(espressoCommunityStorePath, store);
            sendJSON(response, 201, { profile: { ...profile, canEdit: true } });
        } catch (error) {
            sendJSON(response, 400, { error: "Invalid espresso profile payload." });
        }
        return;
    }

    if (request.method === "POST" && url.pathname === "/community/espresso/videos") {
        try {
            const body = await readBody(request);
            const authenticated = parseAuthenticatedCustomer(request, response);
            if (!authenticated) return;
            const customer = await resolveCustomerSession(authenticated, response);
            if (!customer) return;
            const videoURL = trimText(body.videoURL, 500);
            if (!videoURL || !/^https:\/\//i.test(videoURL)) { sendJSON(response, 400, { error: "A secure video URL is required." }); return; }
            const assessment = {
                id: `bottomless_${Date.now()}_${crypto.randomBytes(5).toString("hex")}`,
                videoURL,
                diagnostics: Array.isArray(body.diagnostics) ? body.diagnostics.map((item) => trimText(item, 40)).filter(Boolean).slice(0, 10) : [],
                note: trimText(body.note, 1_000),
                ownerEmail: customer.email,
                status: "private",
                createdAt: new Date().toISOString()
            };
            const store = readJSON(espressoCommunityStorePath);
            store.videoAssessments = Array.isArray(store.videoAssessments) ? store.videoAssessments : [];
            store.videoAssessments.unshift(assessment);
            store.videoAssessments = store.videoAssessments.slice(0, 100);
            writeJSON(espressoCommunityStorePath, store);
            sendJSON(response, 201, { assessment: { ...assessment, ownerEmail: undefined } });
        } catch (error) {
            sendJSON(response, 400, { error: "Invalid bottomless-portafilter assessment payload." });
        }
        return;
    }

    if (request.method === "POST" && url.pathname === "/community/espresso/videos/upload") {
        try {
            const authenticated = parseAuthenticatedCustomer(request, response);
            if (!authenticated) return;
            const customer = await resolveCustomerSession(authenticated, response);
            if (!customer) return;
            const contentType = String(request.headers["content-type"] || "").split(";", 1)[0].toLowerCase();
            const allowedTypes = new Set(["video/mp4", "video/quicktime", "video/webm"]);
            if (!allowedTypes.has(contentType)) { sendJSON(response, 415, { error: "Upload an MP4, QuickTime, or WebM video." }); return; }
            const rawVideo = await readRawBody(request, 100 * 1024 * 1024);
            if (!rawVideo.length) { sendJSON(response, 400, { error: "The video upload was empty." }); return; }
            const storageDirectory = process.env.ESPRESSO_VIDEO_STORAGE_PATH || path.join(dataDirectory, "espresso-videos");
            fs.mkdirSync(storageDirectory, { recursive: true });
            const extension = contentType === "video/mp4" ? "mp4" : contentType === "video/webm" ? "webm" : "mov";
            const assessmentID = `video_${Date.now()}_${crypto.randomBytes(8).toString("hex")}`;
            const storageKey = `${assessmentID}.${extension}`;
            fs.writeFileSync(path.join(storageDirectory, storageKey), rawVideo, { flag: "wx" });
            const diagnostics = String(request.headers["x-video-diagnostics"] || "").split(",").map((item) => trimText(item, 80)).filter(Boolean).slice(0, 8);
            const note = trimText(request.headers["x-video-note"], 1_000);
            const store = readJSON(espressoCommunityStorePath);
            store.videoAssessments = Array.isArray(store.videoAssessments) ? store.videoAssessments : [];
            const assessment = { id: assessmentID, videoURL: null, storageKey, mimeType: contentType, sizeBytes: rawVideo.length, diagnostics, note, ownerEmail: customer.email, status: "pending", createdAt: new Date().toISOString() };
            store.videoAssessments.unshift(assessment);
            store.videoAssessments = store.videoAssessments.slice(0, 500);
            writeJSON(espressoCommunityStorePath, store);
            sendJSON(response, 201, { assessment: { ...assessment, videoURL: `/community/espresso/videos/${assessmentID}` } });
        } catch (error) {
            const tooLarge = error.code === "REQUEST_BODY_TOO_LARGE";
            sendJSON(response, tooLarge ? 413 : 400, { error: tooLarge ? "Video is larger than the 100 MB limit." : "Video upload failed." });
        }
        return;
    }

    const videoMatch = request.method === "GET" ? url.pathname.match(/^\/community\/espresso\/videos\/([^/]+)$/) : null;
    if (videoMatch) {
        const authenticated = parseAuthenticatedCustomer(request, response);
        if (!authenticated) return;
        const customer = await resolveCustomerSession(authenticated, response);
        if (!customer) return;
        const requestedID = decodeURIComponent(videoMatch[1]);
        const store = readJSON(espressoCommunityStorePath);
        const assessment = (Array.isArray(store.videoAssessments) ? store.videoAssessments : [])
            .find((item) => item.id === requestedID && item.ownerEmail === customer.email && item.storageKey);
        if (!assessment) { sendJSON(response, 404, { error: "Video assessment not found." }); return; }
        const storageDirectory = process.env.ESPRESSO_VIDEO_STORAGE_PATH || path.join(dataDirectory, "espresso-videos");
        const videoPath = path.resolve(storageDirectory, assessment.storageKey);
        if (path.dirname(videoPath) !== path.resolve(storageDirectory) || !fs.existsSync(videoPath)) {
            sendJSON(response, 404, { error: "Video file is unavailable." });
            return;
        }
        response.writeHead(200, {
            "Content-Type": assessment.mimeType || "application/octet-stream",
            "Content-Length": String(assessment.sizeBytes || fs.statSync(videoPath).size),
            "Cache-Control": "private, no-store",
            "Content-Disposition": `inline; filename="${assessment.storageKey}"`
        });
        fs.createReadStream(videoPath).pipe(response);
        return;
    }

    if (request.method === "GET" && url.pathname === "/social-coffee/groups") {
        const authenticated = parseAuthenticatedCustomer(request, response);
        if (!authenticated) return;
        const customer = await resolveCustomerSession(authenticated, response);
        if (!customer) return;
        const store = await readSocialCoffeeStore(response);
        if (!store) return;
        const groups = Object.values(store.groups || {})
            .filter((group) => group.moderationStatus !== "hidden" && group.moderationStatus !== "restricted" && group.memberEmails?.includes(customer.email) && Date.parse(group.expiresAt) > Date.now())
            .sort((left, right) => Date.parse(right.createdAt) - Date.parse(left.createdAt))
            .map((group) => ({ ...publicSocialCoffeeGroup(group), isHost: group.hostEmail === customer.email }));
        sendJSON(response, 200, { groups });
        return;
    }

    if (request.method === "POST" && url.pathname === "/social-coffee/groups") {
        try {
            const body = await readBody(request);
            const authenticated = parseAuthenticatedCustomer(request, response);
            if (!authenticated) return;
            const customer = await resolveCustomerSession(authenticated, response);
            if (!customer) return;
            const name = trimText(body.name, 100);
            const hostName = trimText(body.hostName, 80);
            if (!name || !hostName) {
                sendJSON(response, 400, { error: "Add names for the group order and host." });
                return;
            }
            const id = crypto.randomBytes(8).toString("hex");
            const inviteCode = crypto.randomBytes(16).toString("hex");
            const group = {
                id,
                name,
                hostEmail: customer.email,
                hostName,
                memberEmails: [customer.email],
                participants: [{ email: customer.email, name: hostName }],
                inviteCodeHash: crypto.createHash("sha256").update(inviteCode).digest("hex"),
                status: "open",
                items: [],
                createdAt: new Date().toISOString(),
                expiresAt: new Date(Date.now() + 48 * 60 * 60 * 1000).toISOString()
            };
            const stored = await mutateSocialCoffeeStore(response, (store) => {
                store.groups[id] = group;
                return { changed: true, result: null };
            });
            if (!stored) return;
            sendJSON(response, 201, { group: { ...publicSocialCoffeeGroup(group), inviteCode, isHost: true } });
        } catch (error) {
            sendJSON(response, 400, { error: "Invalid group order request." });
        }
        return;
    }

    const socialGroupMatch = url.pathname.match(/^\/social-coffee\/groups\/([a-f0-9]{16})(?:\/(join|items|close|invite))?$/i);
    if (socialGroupMatch && request.method === "POST" && socialGroupMatch[2] === "join") {
        try {
            const body = await readBody(request);
            const authenticated = parseAuthenticatedCustomer(request, response);
            if (!authenticated) return;
            const customer = await resolveCustomerSession(authenticated, response);
            if (!customer) return;
            const inviteCode = trimText(body.inviteCode, 64);
            const inviteHash = crypto.createHash("sha256").update(inviteCode).digest("hex");
            const name = trimText(body.name, 80);
            const stored = await mutateSocialCoffeeStore(response, (store) => {
                const group = store.groups[socialGroupMatch[1]];
                if (group?.memberEmails?.includes(customer.email) && Date.parse(group.expiresAt) > Date.now()) {
                    return { changed: false, result: { status: 200, body: { group: { ...publicSocialCoffeeGroup(group), isHost: customer.email === group.hostEmail } } } };
                }
                if (!group || group.moderationStatus === "hidden" || group.moderationStatus === "restricted" || group.status !== "open" || Date.parse(group.expiresAt) <= Date.now()
                    || inviteHash !== group.inviteCodeHash) {
                    return { changed: false, result: { status: 404, body: { error: "This group invite is invalid, closed, or expired." } } };
                }
                if (!name) {
                    return { changed: false, result: { status: 400, body: { error: "Add your name to join this group." } } };
                }
                if (group.memberEmails.length >= 100) {
                    return { changed: false, result: { status: 409, body: { error: "This group has reached its member limit." } } };
                }
                group.memberEmails.push(customer.email);
                group.participants.push({ email: customer.email, name });
                return { changed: true, result: { status: 200, body: { group: { ...publicSocialCoffeeGroup(group), isHost: customer.email === group.hostEmail } } } };
            });
            if (!stored) return;
            const outcome = stored.value;
            sendJSON(response, outcome.status, outcome.body);
        } catch (error) {
            sendJSON(response, 400, { error: "Invalid group invite." });
        }
        return;
    }

    if (socialGroupMatch && request.method === "GET" && !socialGroupMatch[2]) {
        const authenticated = parseAuthenticatedCustomer(request, response);
        if (!authenticated) return;
        const customer = await resolveCustomerSession(authenticated, response);
        if (!customer) return;
        const store = await readSocialCoffeeStore(response);
        if (!store) return;
        const group = store.groups?.[socialGroupMatch[1]];
        if (!group || group.moderationStatus === "hidden" || group.moderationStatus === "restricted" || !group.memberEmails.includes(customer.email)) {
            sendJSON(response, 404, { error: "Group order not found." });
            return;
        }
        if (new Date(group.expiresAt).getTime() <= Date.now()) {
            sendJSON(response, 410, { error: "This group order has expired." });
            return;
        }
        sendJSON(response, 200, { group: { ...publicSocialCoffeeGroup(group), isHost: customer.email === group.hostEmail } });
        return;
    }

    if (socialGroupMatch && request.method === "POST" && socialGroupMatch[2] === "items") {
        try {
            const body = await readBody(request);
            const authenticated = parseAuthenticatedCustomer(request, response);
            if (!authenticated) return;
            const customer = await resolveCustomerSession(authenticated, response);
            if (!customer) return;
            const productID = trimText(body.productID, 200);
            const variantID = trimText(body.variantID, 200);
            const stored = await mutateSocialCoffeeStore(response, (store) => {
                const group = store.groups[socialGroupMatch[1]];
                if (!group || group.moderationStatus === "hidden" || group.moderationStatus === "restricted" || !group.memberEmails.includes(customer.email)) {
                    return { changed: false, result: { status: 404, body: { error: "Group order not found." } } };
                }
                if (group.status !== "open" || Date.parse(group.expiresAt) <= Date.now()) {
                    return { changed: false, result: { status: 410, body: { error: "This group order is closed or expired." } } };
                }
                if (group.items.length >= 300) {
                    return { changed: false, result: { status: 409, body: { error: "This group order has reached its item limit." } } };
                }
                if (!productID || !variantID) {
                    return { changed: false, result: { status: 400, body: { error: "Select an available product and size." } } };
                }
                group.items.push({
                    id: crypto.randomBytes(8).toString("hex"),
                    participantEmail: customer.email,
                    participantName: group.participants.find((person) => person.email === customer.email)?.name || "Coffee guest",
                    productID,
                    variantID,
                    quantity: Math.min(20, Math.max(1, Math.round(Number(body.quantity) || 1))),
                    createdAt: new Date().toISOString()
                });
                return { changed: true, result: { status: 201, body: { group: { ...publicSocialCoffeeGroup(group), isHost: customer.email === group.hostEmail } } } };
            });
            if (!stored) return;
            const outcome = stored.value;
            sendJSON(response, outcome.status, outcome.body);
        } catch (error) {
            sendJSON(response, 400, { error: "Invalid group order item." });
        }
        return;
    }

    if (socialGroupMatch && request.method === "POST" && socialGroupMatch[2] === "close") {
        const authenticated = parseAuthenticatedCustomer(request, response);
        if (!authenticated) return;
        const customer = await resolveCustomerSession(authenticated, response);
        if (!customer) return;
        const stored = await mutateSocialCoffeeStore(response, (store) => {
            const group = store.groups[socialGroupMatch[1]];
            if (!group || group.hostEmail !== customer.email) {
                return { changed: false, result: { status: 404, body: { error: "Group order not found." } } };
            }
            if (Date.parse(group.expiresAt) <= Date.now()) {
                return { changed: false, result: { status: 410, body: { error: "This group order has expired." } } };
            }
            if (group.status !== "open") {
                return { changed: false, result: { status: 409, body: { error: "This group order is already closed." } } };
            }
            group.status = "closed";
            group.closedAt = new Date().toISOString();
            return { changed: true, result: { status: 200, body: { group: { ...publicSocialCoffeeGroup(group), isHost: true } } } };
        });
        if (!stored) return;
        const outcome = stored.value;
        sendJSON(response, outcome.status, outcome.body);
        return;
    }

    if (socialGroupMatch && request.method === "POST" && socialGroupMatch[2] === "invite") {
        const authenticated = parseAuthenticatedCustomer(request, response);
        if (!authenticated) return;
        const customer = await resolveCustomerSession(authenticated, response);
        if (!customer) return;
        const stored = await mutateSocialCoffeeStore(response, (store) => {
            const group = store.groups[socialGroupMatch[1]];
            if (!group || group.moderationStatus === "hidden" || group.moderationStatus === "restricted" || group.hostEmail !== customer.email || group.status !== "open" || Date.parse(group.expiresAt) <= Date.now()) {
                return { changed: false, result: { status: 404, body: { error: "Open group order not found." } } };
            }
            const inviteCode = crypto.randomBytes(16).toString("hex");
            group.inviteCodeHash = crypto.createHash("sha256").update(inviteCode).digest("hex");
            return { changed: true, result: { status: 200, body: { group: { ...publicSocialCoffeeGroup(group), inviteCode, isHost: true } } } };
        });
        if (!stored) return;
        const outcome = stored.value;
        sendJSON(response, outcome.status, outcome.body);
        return;
    }

    const socialGiftMatch = url.pathname.match(/^\/social-coffee\/gifts\/([A-Za-z0-9_-]{4,128})\/status$/);
    if (request.method === "GET" && socialGiftMatch) {
        response.setHeader("Cache-Control", "no-store");
        const orderID = socialGiftMatch[1];
        if (!validGiftToken(orderID, request.headers["x-talla-gift-token"], customerTokenSecret)) {
            sendJSON(response, 404, { error: "Coffee gift not found." });
            return;
        }
        try {
            const order = await findOrderByID(orderID);
            const pass = order?.details?.cafePass;
            if (pass?.giftedCoffee !== true || pass.suspendedCoffee !== true || Number(pass.creditCount) !== 1) {
                sendJSON(response, 404, { error: "Coffee gift not found." });
                return;
            }
            const paid = new Set(["Confirmed", "Completed", "Fulfilled", "Delivered", "Ready"]).has(order.status);
            const remainingCredits = Math.max(0, 1 - Number(pass.redeemedCredits || 0));
            const expiryTime = Date.parse(pass.expiresAt || "");
            const expired = !Number.isFinite(expiryTime) || expiryTime <= Date.now();
            const status = !paid ? "pending"
                : pass.status === "active" && !expired && remainingCredits > 0 ? "ready"
                : pass.status === "exhausted" || remainingCredits === 0 ? "redeemed"
                : pass.status === "expired" || (pass.status === "active" && expired) ? "expired" : "pending";
            sendJSON(response, 200, {
                gift: { status, drinkName: trimText(pass.drinkName, 180), remainingCredits: status === "ready" ? remainingCredits : 0, expiresAt: pass.expiresAt || null }
            });
        } catch {
            sendJSON(response, 503, { error: "Coffee gift status is temporarily unavailable." });
        }
        return;
    }

    if (request.method === "GET" && url.pathname === "/social-coffee/notes") {
        const store = await readSocialCoffeeStore(response);
        if (!store) return;
        const notes = Object.entries(store.customers || {}).flatMap(([email, state]) => {
            if (state.moderationStatus === "hidden" || state.moderationStatus === "restricted" || state.tastingNoteVisibility !== "Public" || !trimText(state.tastingNote, 2_000)) return [];
            return [{
                profileID: crypto.createHmac("sha256", customerTokenSecret).update(email).digest("hex").slice(0, 24),
                displayName: trimText(state.displayName, 80) || "Coffee lover",
                role: ["Friend", "Barista", "Roaster"].includes(state.role) ? state.role : "Friend",
                note: trimText(state.tastingNote, 2_000),
                updatedAt: state.updatedAt || ""
            }];
        }).sort((left, right) => right.updatedAt.localeCompare(left.updatedAt)).slice(0, 100);
        sendJSON(response, 200, { notes });
        return;
    }

    if (request.method === "GET" && url.pathname === "/social-coffee/profile") {
        const authenticated = parseAuthenticatedCustomer(request, response);
        if (!authenticated) return;
        const customer = await resolveCustomerSession(authenticated, response);
        if (!customer) return;
        const store = await readSocialCoffeeStore(response);
        if (!store) return;
        sendJSON(response, 200, { state: store.customers?.[customer.email] || null });
        return;
    }

    if (request.method === "PUT" && url.pathname === "/social-coffee/profile") {
        try {
            const body = await readBody(request);
            const authenticated = parseAuthenticatedCustomer(request, response);
            if (!authenticated) return;
            const customer = await resolveCustomerSession(authenticated, response);
            if (!customer) return;
            const normalizeList = (value, limit, maxLength) => [...new Set((Array.isArray(value) ? value : [])
                .map((item) => trimText(item, maxLength)).filter(Boolean))].slice(0, limit);
            const people = (Array.isArray(body.followedPeople) ? body.followedPeople : []).slice(0, 200)
                .map((person) => ({
                    name: trimText(person?.name, 100),
                    role: ["Friend", "Barista", "Roaster"].includes(person?.role) ? person.role : "Friend",
                    profileID: /^[a-f0-9]{24}$/i.test(person?.profileID || "") ? person.profileID.toLowerCase() : null
                }))
                .filter((person) => person.name);
            const state = {
                displayName: trimText(body.displayName, 80) || "Coffee lover",
                role: ["Friend", "Barista", "Roaster"].includes(body.role) ? body.role : "Friend",
                wishList: normalizeList(body.wishList, 100, 160),
                wishListEnabled: Boolean(body.wishListEnabled),
                followedPeople: [...new Map(people.map((person) => [person.profileID || person.name.toLocaleLowerCase(), person])).values()],
                tastingNote: trimText(body.tastingNote, 2_000),
                tastingNoteVisibility: body.tastingNoteVisibility === "Public" ? "Public" : "Private",
                updatedAt: new Date().toISOString()
            };
            const stored = await mutateSocialCoffeeStore(response, (store) => {
                store.customers[customer.email] = state;
                return { changed: true, result: null };
            });
            if (!stored) return;
            sendJSON(response, 200, { state });
        } catch (error) {
            sendJSON(response, 400, { error: "Invalid Social Coffee profile." });
        }
        return;
    }

    if (request.method === "GET" && url.pathname === "/cupping/entries") {
        const authenticated = parseAuthenticatedCustomer(request, response);
        if (!authenticated) return;
        const customer = await resolveCustomerSession(authenticated, response);
        if (!customer) return;
        const store = readJSON(cuppingRecordsStorePath);
        sendJSON(response, 200, { entries: (Array.isArray(store.entries) ? store.entries : []).filter((entry) => entry.ownerEmail === customer.email) });
        return;
    }

    if (request.method === "POST" && url.pathname === "/cupping/entries") {
        try {
            const body = await readBody(request);
            const authenticated = parseAuthenticatedCustomer(request, response);
            if (!authenticated) return;
            const customer = await resolveCustomerSession(authenticated, response);
            if (!customer) return;
            const entry = {
                id: trimText(body.id, 100) || `cupping_${Date.now()}_${crypto.randomBytes(5).toString("hex")}`,
                name: trimText(body.name, 120),
                aroma: Math.min(5, Math.max(1, Math.round(Number(body.aroma) || 3))),
                acidity: Math.min(5, Math.max(1, Math.round(Number(body.acidity) || 3))),
                sweetness: Math.min(5, Math.max(1, Math.round(Number(body.sweetness) || 3))),
                body: Math.min(5, Math.max(1, Math.round(Number(body.body) || 3))),
                clarity: Math.min(5, Math.max(1, Math.round(Number(body.clarity) || 3))),
                notes: trimText(body.notes, 1_000),
                createdAt: trimText(body.createdAt, 60) || new Date().toISOString(),
                ownerEmail: customer.email
            };
            const store = readJSON(cuppingRecordsStorePath);
            store.entries = Array.isArray(store.entries) ? store.entries.filter((item) => !(item.id === entry.id && item.ownerEmail === customer.email)) : [];
            store.entries.unshift(entry);
            store.entries = store.entries.slice(0, 500);
            writeJSON(cuppingRecordsStorePath, store);
            sendJSON(response, 201, { entry });
        } catch (error) {
            sendJSON(response, 400, { error: "Invalid cupping entry payload." });
        }
        return;
    }

    if (request.method === "POST" && url.pathname === "/community/recipes") {
        try {
            const body = await readBody(request);
            const authenticated = parseAuthenticatedCustomer(request, response);
            if (!authenticated) return;
            const customer = await resolveCustomerSession(authenticated, response);
            if (!customer) return;
            const title = trimText(body.title, 120);
            const method = trimText(body.method, 80);
            const detail = trimText(body.detail, 1_000);
            if (!title || !detail) {
                sendJSON(response, 400, { error: "Recipe title and detail are required." });
                return;
            }
            const store = readJSON(communityRecipesStorePath);
            store.recipes = Array.isArray(store.recipes) ? store.recipes : [];
            const recipe = {
                id: `community_${Date.now()}_${crypto.randomBytes(5).toString("hex")}`,
                title,
                method,
                detail,
                coffee: trimText(body.coffee, 120),
                brewer: trimText(body.brewer, 80),
                grinder: trimText(body.grinder, 120),
                tasteGoal: trimText(body.tasteGoal, 60),
                coffeeGrams: Number.isFinite(Number(body.coffeeGrams)) ? Number(body.coffeeGrams) : null,
                ratio: Number.isFinite(Number(body.ratio)) ? Number(body.ratio) : null,
                successfulBrews: Math.min(Math.max(0, Math.round(Number(body.successfulBrews) || 0)), Math.max(0, Math.round(Number(body.totalBrews) || 0))),
                totalBrews: Math.max(0, Math.round(Number(body.totalBrews) || 0)),
                beginnerFriendly: body.beginnerFriendly === true,
                roaster: trimText(body.roaster, 120),
                barista: trimText(body.barista, 120),
                author: trimText(body.author, 80) || customer.email.split("@")[0],
                authorEmail: customer.email,
                status: "pending",
                createdAt: new Date().toISOString()
            };
            store.recipes.unshift(recipe);
            store.recipes = store.recipes.slice(0, 500);
            writeJSON(communityRecipesStorePath, store);
            sendJSON(response, 201, { recipe: { ...recipe, canEdit: true } });
        } catch (error) {
            sendJSON(response, 400, { error: "Invalid community recipe payload." });
        }
        return;
    }

    if (request.method === "PUT" && url.pathname === "/community/recipes") {
        try {
            const body = await readBody(request);
            const authenticated = parseAuthenticatedCustomer(request, response);
            if (!authenticated) return;
            const customer = await resolveCustomerSession(authenticated, response);
            if (!customer) return;
            const recipeID = trimText(body.id, 160);
            const title = trimText(body.title, 120);
            const method = trimText(body.method, 80);
            const detail = trimText(body.detail, 1_000);
            if (!recipeID || !title || !detail) {
                sendJSON(response, 400, { error: "Recipe id, title, and detail are required." });
                return;
            }
            const store = readJSON(communityRecipesStorePath);
            const recipe = (Array.isArray(store.recipes) ? store.recipes : []).find((item) => item.id === recipeID && item.authorEmail === customer.email);
            if (!recipe) { sendJSON(response, 404, { error: "Recipe not found or not owned by this account." }); return; }
            recipe.title = title;
            recipe.method = method;
            recipe.detail = detail;
            recipe.coffee = trimText(body.coffee, 120);
            recipe.brewer = trimText(body.brewer, 80);
            recipe.grinder = trimText(body.grinder, 120);
            recipe.tasteGoal = trimText(body.tasteGoal, 60);
            recipe.coffeeGrams = Number.isFinite(Number(body.coffeeGrams)) ? Number(body.coffeeGrams) : null;
            recipe.ratio = Number.isFinite(Number(body.ratio)) ? Number(body.ratio) : null;
            recipe.totalBrews = Math.max(0, Math.round(Number(body.totalBrews) || 0));
            recipe.successfulBrews = Math.min(recipe.totalBrews, Math.max(0, Math.round(Number(body.successfulBrews) || 0)));
            recipe.beginnerFriendly = body.beginnerFriendly === true;
            recipe.roaster = trimText(body.roaster, 120);
            recipe.barista = trimText(body.barista, 120);
            recipe.status = "pending";
            recipe.updatedAt = new Date().toISOString();
            delete recipe.moderatedAt;
            delete recipe.moderatedBy;
            writeJSON(communityRecipesStorePath, store);
            sendJSON(response, 200, { recipe: { ...recipe, canEdit: true } });
        } catch (error) {
            sendJSON(response, 400, { error: "Invalid community recipe payload." });
        }
        return;
    }

    if (request.method === "POST" && url.pathname === "/orders/checkout-started") {
        try {
            const body = await readBody(request);
            const requestedEmail = normalizeEmail(body.email);
            const authenticated = parseAuthenticatedCustomer(request, response, requestedEmail || null);
            if (!authenticated) {
                return;
            }

            const customer = await resolveCustomerSession(authenticated, response);
            if (!customer) {
                return;
            }

            const customerAccount = await getAccountByEmail(customer.email);
            if (!customerAccount) {
                sendJSON(response, 404, { error: "Account not found" });
                return;
            }

            const pricingVersion = Number(body.pricingVersion) === 2 ? 2 : 1;
            const verifiedPricing = pricingVersion === 2
                ? await verifyCheckoutPricing(body, customer.email, typeof ensureLoyaltyAccount === "function" ? await ensureLoyaltyAccount(customer.email) : null)
                : null;
            const submittedItems = Array.isArray(body.items) ? body.items : [];
            let items = verifiedPricing?.items || submittedItems
                .map((item) => {
                    const variantID = String(item.variantId || item.variantID || "").trim();
                    return {
                        name: String(item.name || "Item").trim() || "Item",
                        quantity: Math.max(1, Math.round(Number(item.quantity || 1))),
                        ...(variantID.startsWith("gid://shopify/ProductVariant/") ? { variantId: variantID } : {})
                    };
                })
                .slice(0, 30);

            if (items.length === 0) {
                sendJSON(response, 400, { error: "Order items are required." });
                return;
            }

            if (!verifiedPricing && shopifyAdminConfigured()) {
                items = await snapshotCheckoutOptions(items, shopifyAdminGraphQLRequest);
            }

            const totalNumber = Number(body.total);
            const safeTotal = verifiedPricing?.total
                ?? (Number.isFinite(totalNumber) && totalNumber >= 0 ? totalNumber : 0);
            const createdAt = new Date().toISOString();
            const submittedFulfillment = body.fulfillment && typeof body.fulfillment === "object" ? body.fulfillment : {};
            if (String(body.fulfillmentMethod || submittedFulfillment.method || "").toLowerCase() === "pickup") {
                const reservation = typeof reservePickupSlot === "function"
                    ? await reservePickupSlot(submittedFulfillment.pickupLocationID, submittedFulfillment.pickupSlot)
                    : { locationID: submittedFulfillment.pickupLocationID || "", slot: submittedFulfillment.pickupSlot || "" };
                if (!reservation) {
                    sendJSON(response, 409, { error: "That pickup window is no longer available. Choose another slot." });
                    return;
                }
            }
            const requestedGift = body.gift && typeof body.gift === "object" ? body.gift : null;
            const gift = requestedGift ? {
                recipientName: trimText(requestedGift.recipientName, 120),
                recipientPhone: trimText(requestedGift.recipientPhone, 40),
                message: trimText(requestedGift.message, 240)
            } : null;
            const pendingOrder = {
                id: `checkout_${Date.now()}_${crypto.randomBytes(8).toString("hex")}`,
                email: customer.email,
                title: String(body.title || "Checkout started").trim() || "Checkout started",
                total: `BHD ${safeTotal.toFixed(3)}`,
                totalNumber: safeTotal,
                status: "Pending",
                items,
                details: normalizeOrderDetails({
                    source: trimText(body.source, 60) || "Talla app",
                    customer: body.customer,
                    fulfillment: {
                        ...(body.fulfillment && typeof body.fulfillment === "object" ? body.fulfillment : {}),
                        method: body.fulfillmentMethod || body.fulfillment?.method,
                        notes: [
                            verifiedPricing?.regionalPolicy?.heatSafePackaging
                                ? `Heat-safe packaging required: ${verifiedPricing.regionalPolicy.packagingEN || verifiedPricing.regionalPolicy.packagingAR}` : "",
                            body.fulfillment?.notes || ""
                        ].filter(Boolean).join(" · ")
                    },
                    payment: { method: body.paymentMethod },
                    gift: gift && (gift.recipientName || gift.recipientPhone || gift.message) ? gift : null,
                    coffeeClub: verifiedPricing?.coffeeClub ? {
                        ...verifiedPricing.coffeeClub,
                        coffeeItems: verifiedPricing.coffeeClubItems || items.map((item) => ({
                            coffeeName: item.name,
                            variantId: item.variantId,
                            quantity: Math.max(1, Math.round(Number(item.quantity) || 1))
                        })),
                        startedAt: createdAt,
                        termsAcceptedAt: createdAt,
                        status: "active"
                    } : null,
                    cafePass: verifiedPricing?.cafePass ? {
                        ...verifiedPricing.cafePass,
                        redeemedCredits: 0,
                        status: "pending_payment",
                        expiresAt: null,
                        redemptions: []
                    } : null
                }),
                createdAt
            };

            await upsertOrderRecord(pendingOrder);
            void recordTelemetry({
                id: `checkout_${pendingOrder.id}`,
                eventName: "checkout_started",
                category: "analytics",
                platform: "backend",
                anonymousId: `account:${crypto.createHash("sha256").update(customer.email).digest("hex").slice(0, 24)}`,
                sessionId: pendingOrder.id,
                appVersion: "server",
                occurredAt: pendingOrder.createdAt,
                properties: { itemCount: items.reduce((sum, item) => sum + item.quantity, 0), total: safeTotal }
            }, customer.email).catch((error) => {
                console.error("Checkout telemetry failed:", error.code || error.message || "TELEMETRY_FAILED");
            });
            sendJSON(response, 200, {
                orderID: pendingOrder.id,
                orders: await ordersPayload(customer.email),
                ...(verifiedPricing ? { pricingVersion: verifiedPricing.pricingVersion } : {})
            });
        } catch (error) {
            const statusCode = Number(error.statusCode);
            if (Number.isInteger(statusCode) && statusCode >= 400 && statusCode < 600) {
                console.error("Verified checkout rejected:", error.code || "CHECKOUT_PRICING_FAILED");
                sendJSON(response, statusCode, { error: error.message || "Checkout could not be verified." });
                return;
            }
            console.error("Checkout creation failed:", error.code || error.message || "CHECKOUT_CREATE_FAILED");
            sendJSON(response, 400, { error: "Invalid checkout order." });
        }
        return;
    }

    if (request.method === "GET" && url.pathname === "/alerts") {
        const requestedEmail = normalizeEmail(url.searchParams.get("email"));
        const authenticated = parseAuthenticatedCustomer(request, response, requestedEmail || null);
        if (!authenticated) {
            return;
        }

        const customer = await resolveCustomerSession(authenticated, response);
        if (!customer) {
            return;
        }

        const customerAccount = await getAccountByEmail(customer.email);
        if (!customerAccount) {
            sendJSON(response, 404, { error: "Account not found" });
            return;
        }

        sendJSON(response, 200, await stockAlertsFor(customer.email));
        return;
    }

    if (request.method === "GET" && url.pathname === "/alerts/inbox") {
        const requestedEmail = normalizeEmail(url.searchParams.get("email"));
        const authenticated = parseAuthenticatedCustomer(request, response, requestedEmail || null);
        if (!authenticated) {
            return;
        }

        const customer = await resolveCustomerSession(authenticated, response);
        if (!customer) {
            return;
        }

        const customerAccount = await getAccountByEmail(customer.email);
        if (!customerAccount) {
            sendJSON(response, 404, { error: "Account not found" });
            return;
        }

        sendJSON(response, 200, await alertInboxFor(customer.email));
        return;
    }

    if (request.method === "POST" && url.pathname === "/notifications/push/register") {
        try {
            const body = await readBody(request);
            const requestedEmail = normalizeEmail(body.email);
            const authenticated = parseAuthenticatedCustomer(request, response, requestedEmail || null);
            if (!authenticated) {
                return;
            }

            const customer = await resolveCustomerSession(authenticated, response);
            if (!customer) {
                return;
            }

            const customerAccount = await getAccountByEmail(customer.email);
            if (!customerAccount) {
                sendJSON(response, 404, { error: "Account not found" });
                return;
            }

            const deviceToken = normalizeDeviceToken(body.deviceToken);
            const platform = String(body.platform || "ios").trim().toLowerCase() || "ios";
            if (!deviceToken) {
                sendJSON(response, 400, { error: "Invalid push device token" });
                return;
            }
            if (!["ios", "android"].includes(platform)) {
                sendJSON(response, 400, { error: "Invalid push platform" });
                return;
            }

            const device = await registerPushDevice(customer.email, deviceToken, platform);
            sendJSON(response, 200, { status: "ok", device });
        } catch (error) {
            sendJSON(response, 400, { error: "Invalid JSON body" });
        }
        return;
    }

    if (request.method === "POST" && url.pathname === "/notifications/push/unregister") {
        try {
            const body = await readBody(request);
            const requestedEmail = normalizeEmail(body.email);
            const authenticated = parseAuthenticatedCustomer(request, response, requestedEmail || null);
            if (!authenticated) {
                return;
            }

            const customer = await resolveCustomerSession(authenticated, response);
            if (!customer) {
                return;
            }

            const customerAccount = await getAccountByEmail(customer.email);
            if (!customerAccount) {
                sendJSON(response, 404, { error: "Account not found" });
                return;
            }

            const deviceToken = normalizeDeviceToken(body.deviceToken);
            if (!deviceToken) {
                sendJSON(response, 400, { error: "Invalid push device token" });
                return;
            }

            await unregisterPushDevice(customer.email, deviceToken);
            sendJSON(response, 200, { status: "ok" });
        } catch (error) {
            sendJSON(response, 400, { error: "Invalid JSON body" });
        }
        return;
    }

    if (request.method === "POST" && url.pathname === "/alerts/watch") {
        try {
            const body = await readBody(request);
            const productID = String(body.productID || "").trim();
            const productName = String(body.productName || "").trim();
            const requestedEmail = normalizeEmail(body.email);
            const authenticated = parseAuthenticatedCustomer(request, response, requestedEmail || null);
            if (!authenticated) {
                return;
            }

            const customer = await resolveCustomerSession(authenticated, response);
            if (!customer) {
                return;
            }

            if (!productID || !productName) {
                sendJSON(response, 400, { error: "Invalid alert payload" });
                return;
            }

            const customerAccount = await getAccountByEmail(customer.email);
            if (!customerAccount) {
                sendJSON(response, 404, { error: "Account not found" });
                return;
            }

            const record = await upsertStockAlert(customer.email, {
                productID,
                productName,
                tag: body.tag ? String(body.tag).trim() : null,
                isAvailableForSale: Boolean(body.isAvailableForSale)
            });

            sendJSON(response, 200, record);
        } catch (error) {
            sendJSON(response, 400, { error: "Invalid JSON body" });
        }
        return;
    }

    if (request.method === "POST" && url.pathname === "/alerts/unwatch") {
        try {
            const body = await readBody(request);
            const productID = String(body.productID || "").trim();
            const requestedEmail = normalizeEmail(body.email);
            const authenticated = parseAuthenticatedCustomer(request, response, requestedEmail || null);
            if (!authenticated) {
                return;
            }

            const customer = await resolveCustomerSession(authenticated, response);
            if (!customer) {
                return;
            }

            if (!productID) {
                sendJSON(response, 400, { error: "Invalid alert payload" });
                return;
            }

            const customerAccount = await getAccountByEmail(customer.email);
            if (!customerAccount) {
                sendJSON(response, 404, { error: "Account not found" });
                return;
            }

            await removeStockAlert(customer.email, productID);
            sendJSON(response, 200, { status: "ok" });
        } catch (error) {
            sendJSON(response, 400, { error: "Invalid JSON body" });
        }
        return;
    }

    if (request.method === "POST" && url.pathname === "/alerts/sync") {
        try {
            const body = await readBody(request);
            const alerts = Array.isArray(body.alerts) ? body.alerts : [];
            const requestedEmail = normalizeEmail(body.email);
            const authenticated = parseAuthenticatedCustomer(request, response, requestedEmail || null);
            if (!authenticated) {
                return;
            }

            const customer = await resolveCustomerSession(authenticated, response);
            if (!customer) {
                return;
            }

            const customerAccount = await getAccountByEmail(customer.email);
            if (!customerAccount) {
                sendJSON(response, 404, { error: "Account not found" });
                return;
            }

            const synced = await syncStockAlerts(
                customer.email,
                alerts
                    .map((alert) => ({
                        productID: String(alert.productID || "").trim(),
                        productName: String(alert.productName || "").trim(),
                        tag: alert.tag ? String(alert.tag).trim() : null,
                        isAvailableForSale: Boolean(alert.isAvailableForSale)
                    }))
                    .filter((alert) => alert.productID && alert.productName)
            );

            sendJSON(response, 200, synced);
        } catch (error) {
            sendJSON(response, 400, { error: "Invalid JSON body" });
        }
        return;
    }

    if (request.method === "POST" && url.pathname === "/orders/sample") {
        try {
            const body = await readBody(request);
            const requestedEmail = normalizeEmail(body.email);
            const authenticated = parseAuthenticatedCustomer(request, response, requestedEmail || null);
            if (!authenticated) {
                return;
            }

            const customer = await resolveCustomerSession(authenticated, response);
            if (!customer) {
                return;
            }

            const customerAccount = await getAccountByEmail(customer.email);
            if (!customerAccount) {
                sendJSON(response, 404, { error: "Account not found" });
                return;
            }

            const newOrder = {
                id: `ord_${Date.now()}`,
                title: "Roastery Order",
                total: `BHD ${sampleOrderTotal.toFixed(3)}`,
                status: "Pending",
                items: sampleOrderItems,
                details: normalizeOrderDetails({ source: "Talla app", payment: { method: body.paymentMethod } }),
                createdAt: new Date().toISOString()
            };

            let orders;
            if (database.isEnabled()) {
                await database.query(
                    `INSERT INTO orders
                     (id, email, title, total, status, items, details, created_at, updated_at)
                     VALUES ($1, $2, $3, $4, $5, $6::jsonb, $7::jsonb, $8, $8)`,
                    [newOrder.id, customer.email, newOrder.title, newOrder.total, newOrder.status, JSON.stringify(newOrder.items), JSON.stringify(newOrder.details), newOrder.createdAt]
                );
                orders = await ordersPayload(customer.email);
            } else {
                const store = readJSON(ordersStorePath);
                orders = store.orders[customer.email] || [];
                orders.unshift(newOrder);
                store.orders[customer.email] = orders;
                writeJSON(ordersStorePath, store);
            }

            sendJSON(response, 200, orders);
        } catch (error) {
            sendJSON(response, 400, { error: "Invalid JSON body" });
        }
        return;
    }

    if (request.method === "GET" && url.pathname === "/addresses") {
        const requestedEmail = normalizeEmail(url.searchParams.get("email"));
        const authenticated = parseAuthenticatedCustomer(request, response, requestedEmail || null);
        if (!authenticated) {
            return;
        }

        const customer = await resolveCustomerSession(authenticated, response);
        if (!customer) {
            return;
        }

        const customerAccount = await getAccountByEmail(customer.email);
        if (!customerAccount) {
            sendJSON(response, 404, { error: "Account not found" });
            return;
        }

        sendJSON(response, 200, await addressesFor(customer.email));
        return;
    }

    if (request.method === "POST" && url.pathname === "/addresses/save") {
        try {
            const body = await readBody(request);
            const label = String(body.label || "").trim();
            const fullName = String(body.fullName || "").trim();
            const phone = String(body.phone || "").trim();
            const line1 = String(body.line1 || "").trim();
            const city = String(body.city || "").trim();
            const countryCode = normalizeCountryCode(body.countryCode);
            const requestedEmail = normalizeEmail(body.email);
            const authenticated = parseAuthenticatedCustomer(request, response, requestedEmail || null);
            if (!authenticated) {
                return;
            }

            const customer = await resolveCustomerSession(authenticated, response);
            if (!customer) {
                return;
            }

            if (!label || !fullName || !phone || !line1 || !city || !countryCode) {
                sendJSON(response, 400, { error: "Invalid address payload" });
                return;
            }

            const customerAccount = await getAccountByEmail(customer.email);
            if (!customerAccount) {
                sendJSON(response, 404, { error: "Account not found" });
                return;
            }

            sendJSON(response, 200, await saveAddress(customer.email, {
                label,
                fullName,
                phone,
                line1,
                city,
                countryCode,
                isPreferred: body.isPreferred !== false,
                notes: body.notes ? String(body.notes).trim() : null,
                details: normalizeAddressDetails(body.details)
            }));
        } catch (error) {
            sendJSON(response, 400, { error: "Invalid JSON body" });
        }
        return;
    }

    if (request.method === "POST" && url.pathname === "/addresses/delete") {
        try {
            const body = await readBody(request);
            const addressID = String(body.addressID || "").trim();
            const requestedEmail = normalizeEmail(body.email);
            const authenticated = parseAuthenticatedCustomer(request, response, requestedEmail || null);
            if (!authenticated) {
                return;
            }

            const customer = await resolveCustomerSession(authenticated, response);
            if (!customer) {
                return;
            }

            if (!addressID) {
                sendJSON(response, 400, { error: "Invalid address payload" });
                return;
            }

            const customerAccount = await getAccountByEmail(customer.email);
            if (!customerAccount) {
                sendJSON(response, 404, { error: "Account not found" });
                return;
            }

            sendJSON(response, 200, await deleteAddress(customer.email, addressID));
        } catch (error) {
            sendJSON(response, 400, { error: "Invalid JSON body" });
        }
        return;
    }

    if (request.method === "POST" && url.pathname === "/addresses/preferred") {
        try {
            const body = await readBody(request);
            const addressID = String(body.addressID || "").trim();
            const requestedEmail = normalizeEmail(body.email);
            const authenticated = parseAuthenticatedCustomer(request, response, requestedEmail || null);
            if (!authenticated) return;

            const customer = await resolveCustomerSession(authenticated, response);
            if (!customer) return;

            if (!addressID) {
                sendJSON(response, 400, { error: "Invalid address payload" });
                return;
            }

            const addresses = await setPreferredAddress(customer.email, addressID);
            if (!addresses) {
                sendJSON(response, 404, { error: "Address not found" });
                return;
            }
            sendJSON(response, 200, addresses);
        } catch (error) {
            sendJSON(response, 400, { error: "Invalid JSON body" });
        }
        return;
    }

    if (request.method === "GET" && url.pathname === "/wallet/pass") {
        const requestedEmail = normalizeEmail(url.searchParams.get("email"));
        const authenticated = parseAuthenticatedCustomer(request, response, requestedEmail || null);
        if (!authenticated) {
            return;
        }

        const customer = await resolveCustomerSession(authenticated, response);
        if (!customer) {
            return;
        }

        const customerAccount = await getAccountByEmail(customer.email);
        if (!customerAccount) {
            sendJSON(response, 404, { error: "Account not found" });
            return;
        }

        try {
            const generatedPass = await generateWalletPass(customer.email);

            response.writeHead(200, {
                "Content-Type": "application/vnd.apple.pkpass",
                "Content-Length": fs.statSync(generatedPass.path).size,
                "Access-Control-Allow-Origin": config.corsAllowedOrigin
            });

            const stream = fs.createReadStream(generatedPass.path);
            stream.on("close", () => generatedPass.cleanup());
            stream.on("error", () => generatedPass.cleanup());
            stream.pipe(response);
        } catch (error) {
            sendJSON(response, 500, { error: error.message || "Could not generate Wallet pass" });
        }
        return;
    }

    if (request.method === "POST" && url.pathname === "/loyalty/transactions/earn") {
        sendJSON(response, 403, { error: "Beans are awarded from verified server activity." });
        return;
    }

    if (request.method === "POST" && url.pathname === "/loyalty/activities/education-lesson") {
        try {
            const body = await readBody(request, 1_024);
            const authenticated = parseAuthenticatedCustomer(request, response, normalizeEmail(body.email) || null);
            if (!authenticated) return;
            const customer = await resolveCustomerSession(authenticated, response);
            if (!customer) return;
            sendJSON(response, 200, await educationActivity.recordLesson(customer.email, body.lessonID));
        } catch (error) {
            sendJSON(response, error.message === "INVALID_EDUCATION_LESSON" ? 400 : 503, {
                error: error.message === "INVALID_EDUCATION_LESSON" ? "Unknown lesson." : "Education progress could not be saved."
            });
        }
        return;
    }

    if (request.method === "POST" && url.pathname === "/loyalty/activities/education-answer") {
        try {
            const body = await readBody(request, 1_024);
            const authenticated = parseAuthenticatedCustomer(request, response, normalizeEmail(body.email) || null);
            if (!authenticated) return;
            const customer = await resolveCustomerSession(authenticated, response);
            if (!customer) return;
            sendJSON(response, 200, await educationActivity.recordAnswer(customer.email, body.questionID, body.answer));
        } catch (error) {
            if (error.message === "EDUCATION_QUIZ_COOLDOWN") {
                sendJSON(response, 429, {
                    error: "Quiz checks are paused after three incorrect answers. Try again later.",
                    retryAfterSeconds: error.retryAfterSeconds
                }, { "Retry-After": String(error.retryAfterSeconds) });
                return;
            }
            const invalid = ["INVALID_EDUCATION_ANSWER", "UNKNOWN_EDUCATION_QUESTION"].includes(error.message);
            sendJSON(response, invalid ? 400 : 503, { error: invalid ? "Unknown question or answer." : "Quiz answer could not be checked." });
        }
        return;
    }

    if (request.method === "POST" && url.pathname === "/loyalty/activities/education-claim") {
        try {
            const body = await readBody(request, 1_024);
            const authenticated = parseAuthenticatedCustomer(request, response, normalizeEmail(body.email) || null);
            if (!authenticated) return;
            const customer = await resolveCustomerSession(authenticated, response);
            if (!customer) return;
            const account = await ensureLoyaltyAccount(customer.email);
            const id = "phase6:education";
            if (account.transactions?.some((transaction) => transaction.id === id)) {
                sendJSON(response, 200, loyaltyPayload(account));
                return;
            }
            if (!educationProgressComplete(await educationActivity.progress(customer.email))) {
                sendJSON(response, 409, { error: "Complete all three lessons and answer two distinct quiz questions correctly." });
                return;
            }
            const updated = await updateLoyaltyAccount(customer.email, (working) => {
                if (working.transactions?.some((transaction) => transaction.id === id)) return;
                working.pointsBalance += 25;
                working.transactions = working.transactions || [];
                working.transactions.unshift({ id, type: "earn", points: 25, note: "Completed coffee education path", createdAt: new Date().toISOString() });
            });
            if (!updated) {
                sendJSON(response, 404, { error: "Account not found" });
                return;
            }
            sendJSON(response, 200, loyaltyPayload(updated));
        } catch (error) {
            sendJSON(response, 400, { error: "Invalid education reward payload." });
        }
        return;
    }

    if (request.method === "POST" && url.pathname === "/loyalty/transactions/redeem") {
        try {
            const body = await readBody(request);
            const requestedReward = String(body.reward || "").trim();
            const loyaltySettings = (await getAppSettings()).loyalty;
            const supportedRewards = new Set(["free drink", "pastry pairing", "crmb pairing", "coffee bag credit"]);
            const catalogReward = loyaltySettings.rewards.find((entry) => entry.enabled && supportedRewards.has(entry.reward.toLowerCase()) && (
                entry.id.toLowerCase() === requestedReward.toLowerCase()
                || entry.reward.toLowerCase() === requestedReward.toLowerCase()
            ));
            if (!catalogReward) {
                sendJSON(response, 409, { error: "This reward is no longer available." });
                return;
            }
            const points = catalogReward.points;
            const reward = catalogReward.reward;
            const requestedEmail = normalizeEmail(body.email);
            const authenticated = parseAuthenticatedCustomer(request, response, requestedEmail || null);
            if (!authenticated) {
                return;
            }

            const customer = await resolveCustomerSession(authenticated, response);
            if (!customer) {
                return;
            }

            const minimumTier = catalogReward.minimumTier || "Bronze";
            const customerTier = tierFor((await ensureLoyaltyAccount(customer.email)).pointsBalance);
            if (!tierMeetsMinimum(customerTier, minimumTier)) {
                sendJSON(response, 409, { error: `This reward requires ${minimumTier} tier.` });
                return;
            }

            const voucher = buildVoucherRecord(customer.email, reward, points);
            const updated = await redeemLoyaltyVoucher(customer.email, voucher, body.idempotencyKey);

            if (!updated) {
                sendJSON(response, 404, { error: "Account not found" });
                return;
            }

            sendJSON(response, 200, loyaltyPayload(updated));
        } catch (error) {
            if (error.message === "INSUFFICIENT_POINTS") {
                sendJSON(response, 409, { error: "Insufficient Beans" });
                return;
            }
            if (error.message === "REDEMPTION_KEY_CONFLICT") {
                sendJSON(response, 409, { error: "This redemption request belongs to a different reward." });
                return;
            }

            sendJSON(response, 400, { error: "Invalid JSON body" });
        }
        return;
    }

    if (request.method === "POST" && url.pathname === "/vouchers/consume") {
        try {
            const body = await readBody(request);
            const code = String(body.code || "").trim().toUpperCase();
            const requestedEmail = normalizeEmail(body.email);
            const authenticated = parseAuthenticatedCustomer(request, response, requestedEmail || null);
            if (!authenticated) {
                return;
            }

            const customer = await resolveCustomerSession(authenticated, response);
            if (!customer) {
                return;
            }

            if (!code) {
                sendJSON(response, 400, { error: "Missing voucher code" });
                return;
            }

            const voucher = await consumeVoucher(code, customer.email);
            sendJSON(response, 200, voucher);
        } catch (error) {
            const message = error.message || "Voucher could not be consumed";
            if (message === "VOUCHER_NOT_FOUND") {
                sendJSON(response, 404, { error: "Voucher not found" });
                return;
            }
            if (message === "VOUCHER_EMAIL_MISMATCH") {
                sendJSON(response, 403, { error: "Voucher does not belong to this account" });
                return;
            }
            if (message === "VOUCHER_ALREADY_USED") {
                sendJSON(response, 409, { error: "Voucher already used" });
                return;
            }
            if (message === "VOUCHER_EXPIRED") {
                sendJSON(response, 410, { error: "Voucher expired" });
                return;
            }

            sendJSON(response, 400, { error: "Invalid voucher payload" });
        }
        return;
    }

    if (request.method === "POST" && url.pathname === "/vouchers/preview") {
        try {
            const body = await readBody(request);
            const code = String(body.code || "").trim().toUpperCase();
            const requestedEmail = normalizeEmail(body.email);
            const authenticated = parseAuthenticatedCustomer(request, response, requestedEmail || null);
            if (!authenticated) {
                return;
            }

            const customer = await resolveCustomerSession(authenticated, response);
            if (!customer) {
                return;
            }

            if (!code) {
                sendJSON(response, 400, { error: "Missing voucher code" });
                return;
            }

            const voucher = await previewVoucher(code, customer.email);
            sendJSON(response, 200, voucher);
        } catch (error) {
            const message = error.message || "Voucher could not be previewed";
            if (message === "VOUCHER_NOT_FOUND") {
                sendJSON(response, 404, { error: "Voucher not found" });
                return;
            }
            if (message === "VOUCHER_EMAIL_MISMATCH") {
                sendJSON(response, 403, { error: "Voucher does not belong to this account" });
                return;
            }
            if (message === "VOUCHER_ALREADY_USED") {
                sendJSON(response, 409, { error: "Voucher already used" });
                return;
            }
            if (message === "VOUCHER_EXPIRED") {
                sendJSON(response, 410, { error: "Voucher expired" });
                return;
            }

            sendJSON(response, 400, { error: "Invalid voucher payload" });
        }
        return;
    }

    if (request.method === "GET" && url.pathname === "/vouchers") {
        const requestedEmail = normalizeEmail(url.searchParams.get("email"));
        const authenticated = parseAuthenticatedCustomer(request, response, requestedEmail || null);
        if (!authenticated) {
            return;
        }

        const customer = await resolveCustomerSession(authenticated, response);
        if (!customer) {
            return;
        }

        sendJSON(response, 200, await activeVouchersFor(customer.email));
        return;
    }

    if (request.method === "GET") {
        try {
            const payment = await findBenefitPaymentForBrowserReturn(url);
            if (payment) {
                sendHTML(
                    response,
                    200,
                    renderBenefitResultPage(payment),
                    benefitResultPageHeaders()
                );
                return;
            }
        } catch (error) {
            console.error(
                "BENEFIT fallback return lookup failed:",
                error.code || error.message || "BENEFIT_FALLBACK_RETURN_FAILED"
            );
        }
    }

    sendJSON(response, 404, { error: "Not found" });
});
};
