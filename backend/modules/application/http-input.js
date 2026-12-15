function clientIPAddress(request) {
    const forwarded = request.headers["x-forwarded-for"];
    if (typeof forwarded === "string" && forwarded.trim()) {
        return forwarded.split(",")[0].trim();
    }

    return request.socket?.remoteAddress || "unknown";
}

function normalizeEmail(email) {
    return String(email || "").trim().toLowerCase();
}

function normalizeCountryCode(value, fallback = "") {
    const countryCode = String(value || "").trim().toUpperCase();
    return /^[A-Z]{2}$/.test(countryCode) ? countryCode : fallback;
}

function normalizeAddressDetails(value) {
    if (!value || typeof value !== "object" || Array.isArray(value)) return null;
    const limits = {
        region: 100, district: 100, block: 80, building: 40,
        unit: 60, postalCode: 20, additionalNumber: 20, landmark: 180
    };
    const details = {};
    for (const [key, limit] of Object.entries(limits)) {
        const field = String(value[key] || "").trim().slice(0, limit);
        if (field) details[key] = field;
    }
    return Object.keys(details).length ? details : null;
}

function requestBodyTooLargeError() {
    const error = new Error("REQUEST_BODY_TOO_LARGE");
    error.code = "REQUEST_BODY_TOO_LARGE";
    return error;
}

function readRawBody(request, maxBytes = 1_048_576) {
    if (request.tallaRawBody !== undefined) {
        return Promise.resolve(request.tallaRawBody);
    }
    return new Promise((resolve, reject) => {
        let body = "";
        let bodyBytes = 0;
        let rejected = false;

        request.on("data", (chunk) => {
            bodyBytes += Buffer.byteLength(chunk);
            if (bodyBytes > maxBytes) {
                if (!rejected) {
                    rejected = true;
                    reject(requestBodyTooLargeError());
                }
                return;
            }

            body += chunk;
        });

        request.on("end", () => {
            if (rejected) return;
            request.tallaRawBody = body;
            resolve(body);
        });

        request.on("error", reject);
    });
}

async function readBody(request, maxBytes = 1_048_576) {
    const body = await readRawBody(request, maxBytes);
    if (!body) return {};
    return JSON.parse(body);
}

function parseCookies(headerValue) {
    if (!headerValue) return {};

    return headerValue.split(";").reduce((cookies, segment) => {
        const separator = segment.indexOf("=");
        if (separator < 0) return cookies;
        const key = segment.slice(0, separator).trim();
        const value = segment.slice(separator + 1).trim();
        cookies[key] = decodeURIComponent(value);
        return cookies;
    }, {});
}

module.exports = {
    clientIPAddress,
    normalizeAddressDetails,
    normalizeCountryCode,
    normalizeEmail,
    parseCookies,
    requestBodyTooLargeError,
    readBody,
    readRawBody
};
