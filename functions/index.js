// ========================================
// IMPORTS
// ========================================

const { onSchedule } = require("firebase-functions/v2/scheduler");

const functions = require("firebase-functions");

const {
    onDocumentWritten,
    onDocumentCreated,
    onDocumentUpdated
} = require("firebase-functions/v2/firestore");

const admin = require("firebase-admin");
const { getFirestore, FieldValue, Timestamp } = require("firebase-admin/firestore");
const { getMessaging } = require("firebase-admin/messaging");
const { getAuth } = require("firebase-admin/auth");

const { onCall, onRequest, HttpsError } = require("firebase-functions/v2/https");
const { defineSecret } = require("firebase-functions/params");

const Razorpay = require("razorpay");

const crypto = require("crypto");

admin.initializeApp();


// ========================================
// RAZORPAY CONFIGURATION
// ========================================

// Store credentials in Firebase Secret Manager; do not hard-code credentials.
const RAZORPAY_KEY_ID = defineSecret("RAZORPAY_KEY_ID");
const RAZORPAY_KEY_SECRET = defineSecret("RAZORPAY_KEY_SECRET");
const RAZORPAY_WEBHOOK_SECRET = defineSecret("RAZORPAY_WEBHOOK_SECRET");

function getRazorpayClient() {
    return new Razorpay({
        key_id: RAZORPAY_KEY_ID.value(),
        key_secret: RAZORPAY_KEY_SECRET.value(),
    });
}


// ========================================
// CREATE RAZORPAY ORDER
// ========================================

exports.createRazorpayOrder = onCall(
    { region: "us-central1", secrets: [RAZORPAY_KEY_ID, RAZORPAY_KEY_SECRET] },
    async (request) => {
        if (!request.auth) {
            throw new HttpsError("unauthenticated", "Please sign in first.");
        }

        // App sends INR; Razorpay API expects paise.
        const amountInRupees = Number(request.data?.amount);
        if (!Number.isFinite(amountInRupees) || amountInRupees <= 0) {
            throw new HttpsError("invalid-argument", "A valid amount is required.");
        }

        const amount = Math.round(amountInRupees * 100);
        if (!Number.isSafeInteger(amount) || amount < 100) {
            throw new HttpsError("invalid-argument", "Minimum payment amount is ₹1.");
        }

        try {
            const order = await getRazorpayClient().orders.create({
                amount,
                currency: "INR",
                receipt: `receipt_${Date.now()}`,
                notes: { userId: request.auth.uid },
            });
            return { success: true, orderId: order.id, amount: order.amount, currency: order.currency };
        } catch (error) {
            console.error("RAZORPAY ORDER ERROR:", error);
            throw new HttpsError("internal", "Unable to create payment order.");
        }
    }
);


// ========================================
// RAZORPAY WEBHOOK
// ========================================

exports.razorpayWebhook = onRequest(
    { region: "us-central1", secrets: [RAZORPAY_WEBHOOK_SECRET] },
    async (req, res) => {

        try {

            const signature = req.headers["x-razorpay-signature"];

            if (!req.rawBody || !Buffer.isBuffer(req.rawBody)) {
                return res.status(400).send("Missing raw webhook body");
            }

            const expectedSignature = crypto
                .createHmac("sha256", RAZORPAY_WEBHOOK_SECRET.value())
                .update(req.rawBody)
                .digest("hex");

            const received = Buffer.from(String(signature || ""), "utf8");
            const expected = Buffer.from(expectedSignature, "utf8");
            if (received.length !== expected.length || !crypto.timingSafeEqual(received, expected)) {

                console.log("Invalid webhook signature");

                return res.status(400).send("Invalid signature");

            }

            console.log("Webhook verified");

            const event = req.body.event;

            console.log("EVENT:", event);

            switch (event) {

                case "payment.captured":

                    console.log("Payment captured");

                    break;

                case "payment.failed":

                    console.log("Payment failed");

                    break;

            }

            return res.status(200).send("Webhook received");

        } catch (error) {

            console.error(error);

            return res.status(500).send("Webhook Error");

        }

    });


// ========================================
// REFERRAL REWARD
// ========================================

exports.processReferralReward = onDocumentUpdated(
    {
        document: "users/{userId}",
        region: "us-central1",
    },
    async (event) => {

        const before = event.data.before.data();

        const after = event.data.after.data();

        if (!after) return;

        if (
            before?.profileCompleted === true ||
            after.profileCompleted !== true ||
            !after.referredBy
        ) {
            return;
        }

        const db = getFirestore();

        const referrerRef = db
            .collection("users")
            .doc(after.referredBy);

        const newUserRef = db
            .collection("users")
            .doc(event.params.userId);

        await db.runTransaction(async (t) => {

            const referrer = await t.get(referrerRef);

            const newUser = await t.get(newUserRef);

            t.update(referrerRef, {

                walletBalance:
                    (referrer.data()?.walletBalance || 0) + 50,

                referralCount: FieldValue.increment(1),

            });

            t.update(newUserRef, {

                walletBalance:
                    (newUser.data()?.walletBalance || 0) + 20,

                referralRewardGiven: true,

            });

            t.set(db.collection("referrals").doc(), {

                referrerUid: after.referredBy,

                newUserUid: event.params.userId,

                userName: after.name || "",

                userPhone: after.phone || "",

                userPhoto: after.profileImage || null,

                amount: 50,

                description: "Referral reward",

                rewardGiven: true,

                createdAt: FieldValue.serverTimestamp(),

            });

        });

        console.log("Referral reward processed");

    }
);


function toFirestoreTimestamp(value) {
    if (value == null || value === "") return null;
    if (value instanceof Timestamp) return value;
    if (value instanceof Date) {
        return Number.isNaN(value.getTime()) ? null : Timestamp.fromDate(value);
    }
    if (typeof value === "string" || typeof value === "number") {
        const date = new Date(value);
        return Number.isNaN(date.getTime()) ? null : Timestamp.fromDate(date);
    }
    if (typeof value === "object") {
        if (typeof value.toDate === "function") return value;
        const seconds = value.seconds ?? value._seconds;
        if (Number.isFinite(Number(seconds))) {
            return new Timestamp(
                Number(seconds),
                Number(value.nanoseconds ?? value._nanoseconds ?? 0)
            );
        }
    }
    return null;
}


// ========================================
// CREATE BOOKING WITH PROMO
// ========================================

exports.createBookingWithPromo = onCall(
    { region: "us-central1" },
    async (request) => {

        try {

            const { auth, data } = request;

            if (!auth) {
                throw new Error("Unauthorized");
            }

            const userId = auth.uid;

            // GET USER INFORMATION

            const userRecord = await getAuth().getUser(userId);

            const userName = userRecord.displayName || "";

            const phone = userRecord.phoneNumber || "";


            // BOOKING DATA

            const serviceId = data.serviceId || "";

            const serviceName = data.serviceName || "";

            const categories = Array.isArray(data.categories)
                ? data.categories
                : [];

            const addons = Array.isArray(data.addons)
                ? data.addons
                : [];

            const promoCode =
                typeof data.promoCode === "string"
                    ? data.promoCode.trim()
                    : "";


            // CALCULATE PRICES

            let price = 0;

            let addonsPrice = 0;

            for (const category of categories) {

                const itemPrice = Number(category.price || 0);

                const qty = Number(category.qty || 0);

                price += itemPrice * qty;

            }

            for (const addon of addons) {

                const addonPrice = Number(addon.price || 0);

                const qty = Number(addon.qty || 0);

                addonsPrice += addonPrice * qty;

            }

            const subtotal = price + addonsPrice;


            // PROMO CODE

            let discount = 0;

            let appliedPromoCode = "";

            if (promoCode !== "") {

                const promoSnap = await getFirestore()
                    .collection("promoCodes")
                    .where("code", "==", promoCode)
                    .limit(1)
                    .get();

                if (promoSnap.empty) {
                    throw new Error("Invalid promo code");
                }

                const promoDoc = promoSnap.docs[0];

                const promo = promoDoc.data();

                if (promo.isActive !== true) {
                    throw new Error("Promo inactive");
                }

                if (
                    promo.expiryDate &&
                    promo.expiryDate.toDate() < new Date()
                ) {
                    throw new Error("Promo expired");
                }

                if (
                    promo.usageLimit &&
                    (promo.usedCount || 0) >= promo.usageLimit
                ) {
                    throw new Error("Promo limit reached");
                }

                if (
                    Array.isArray(promo.applicableServices) &&
                    promo.applicableServices.length > 0 &&
                    !promo.applicableServices.includes(serviceId)
                ) {
                    throw new Error("Promo not valid for this service");
                }

                if (
                    promo.minimumOrder &&
                    subtotal < promo.minimumOrder
                ) {
                    throw new Error(
                        `Minimum order ₹${promo.minimumOrder} required`
                    );
                }

                const userPromoRef = getFirestore()
                    .collection("users")
                    .doc(userId)
                    .collection("usedPromos")
                    .doc(promoDoc.id);

                const userPromoSnap = await userPromoRef.get();

                if (userPromoSnap.exists) {
                    throw new Error("Promo already used");
                }

                if (promo.discountType === "percentage") {

                    discount =
                        subtotal *
                        (Number(promo.discountValue || 0) / 100);

                    if (promo.maxDiscount) {

                        discount = Math.min(
                            discount,
                            Number(promo.maxDiscount)
                        );

                    }

                } else {

                    discount = Number(promo.discountValue || 0);

                }

                appliedPromoCode = promo.code || "";

                await getFirestore().runTransaction(async (t) => {

                    const freshPromo = await t.get(promoDoc.ref);

                    const freshData = freshPromo.data();

                    if (
                        freshData.usageLimit &&
                        (freshData.usedCount || 0) >= freshData.usageLimit
                    ) {
                        throw new Error("Promo exhausted");
                    }

                    t.update(promoDoc.ref, {

                        usedCount: FieldValue.increment(1),

                    });

                    t.set(userPromoRef, {

                        usedAt: new Date(),

                        promoCode: appliedPromoCode,

                    });

                });

            }


            // FINAL AMOUNT

            let finalAmount = subtotal - discount;

            if (finalAmount < 0) {
                finalAmount = 0;
            }


            // GENERATE OTP

            const otp = Math.floor(
                1000 + Math.random() * 9000
            ).toString();


            // CREATE BOOKING

            const bookingRef = getFirestore()
                .collection("bookings")
                .doc();

            await bookingRef.set({

                bookingId: bookingRef.id,

                // USER

                userId,

                userName,

                phone,


                // SERVICE

                serviceId,

                serviceName,

                // Schedule and address are required by assignment and booking history.
                serviceDate: toFirestoreTimestamp(data.serviceDate),
                timeSlot: data.timeSlot || "",
                address: data.address || null,
                bookingDate: FieldValue.serverTimestamp(),

                // ITEMS

                categories,

                addons,


                // PRICE

                price,

                addonsPrice,

                subtotal,

                discount,

                finalAmount,


                // PROMO

                promoCode: appliedPromoCode,


                // STATUS

                status: "searching_agent",


                // OTP

                otp,

                otpVerified: false,


                // AGENT ASSIGNMENT

                assignmentMode: "automatic",

                requiresManualAssignment: false,
                assignmentVersion: 0,

                agentId: null,

                agentName: null,

                agentPhone: null,

                agentSnapshot: null,

                previousAgentSnapshot: null,


                // PAYMENT

                paymentStatus: "pending",

                paymentMethod: "cash",


                // REVIEW

                rating: null,

                review: null,


                // RETRY

                retryCount: 0,

                lastRetryAt: null,


                // ACTIVE

                isActive: true,


                // TIME

                createdAt: FieldValue.serverTimestamp(),

            });


            return {

                success: true,

                bookingId: bookingRef.id,

                finalAmount,

                discount,

                promoCode: appliedPromoCode,

            };

        } catch (error) {

            console.error("BOOKING ERROR:", error);

            return {

                success: false,

                message: error.message || "Something went wrong",

            };

        }

    }
);


// ========================================
// ⚙️ AGENT ASSIGNMENT SETTINGS
// ========================================

// Backward-compatible defaults: existing installations continue to assign
// automatically even if settings/agent_assignment only contains lastAgentId.
const DEFAULT_AGENT_ASSIGNMENT_SETTINGS = Object.freeze({
    autoAssignmentEnabled: true,
    initialAssignmentRadiusKm: 20,
    maxAssignmentRadiusKm: 20,
    expandSearchRadius: false,
    radiusExpansionStepKm: 5,
    maxRetryAttempts: 10,
    retryIntervalMinutes: 5,
    assignmentWindowHours: 24,
});

async function getAgentAssignmentSettings() {
    const defaults = { ...DEFAULT_AGENT_ASSIGNMENT_SETTINGS };
    try {
        const snap = await getFirestore().collection("settings").doc("agent_assignment").get();
        if (!snap.exists) return defaults;
        const data = snap.data() || {};
        const numberOrDefault = (value, fallback, min = 0) => {
            const n = Number(value);
            return Number.isFinite(n) && n >= min ? n : fallback;
        };
        const initialRadius = numberOrDefault(data.initialAssignmentRadiusKm, defaults.initialAssignmentRadiusKm);
        const maxRadius = numberOrDefault(data.maxAssignmentRadiusKm, defaults.maxAssignmentRadiusKm);
        return {
            ...defaults,
            autoAssignmentEnabled: data.autoAssignmentEnabled !== false,
            initialAssignmentRadiusKm: initialRadius,
            maxAssignmentRadiusKm: Math.max(initialRadius, maxRadius),
            expandSearchRadius: data.expandSearchRadius === true,
            radiusExpansionStepKm: numberOrDefault(data.radiusExpansionStepKm, defaults.radiusExpansionStepKm, 0.1),
            maxRetryAttempts: numberOrDefault(data.maxRetryAttempts, defaults.maxRetryAttempts),
            retryIntervalMinutes: numberOrDefault(data.retryIntervalMinutes, defaults.retryIntervalMinutes, 1),
            assignmentWindowHours: numberOrDefault(data.assignmentWindowHours, defaults.assignmentWindowHours),
        };
    } catch (error) {
        console.error("Unable to read agent assignment settings; using defaults:", error);
        return defaults;
    }
}

// ========================================
// ⚡ IMMEDIATE AUTO ASSIGN FOR NEW BOOKINGS
// ========================================

exports.autoAssignNewBooking = onDocumentCreated(
    {
        document: "bookings/{bookingId}",
        region: "us-central1",
    },
    async (event) => {
        try {
            const snapshot = event.data;
            if (!snapshot || !snapshot.exists) return;

            const booking = snapshot.data();
            const bookingId = event.params.bookingId;

            if (!booking) return;

            // Flutter currently creates bookings with status "pending". Treat
            // that as an automatically assignable initial state for backward
            // compatibility. Missing assignmentMode/requiresManualAssignment
            // fields mean automatic assignment; only explicit manual flags skip it.
            if (
                !["pending", "searching_agent"].includes(booking.status) ||
                booking.assignmentMode === "manual" ||
                booking.requiresManualAssignment === true ||
                booking.agentId
            ) {
                console.log("New booking skipped by auto assignment:", bookingId);
                return;
            }

            if (!booking.serviceId) {
                console.warn("New booking has no serviceId:", bookingId);
                return;
            }

            // Normalize newly created bookings into the existing assignment
            // lifecycle. Do this even for future bookings so the scheduled
            // retry worker can pick them up when they enter the assignment window.
            const db = getFirestore();
            const bookingRef = db.collection("bookings").doc(bookingId);
            const normalizedBooking = await db.runTransaction(async (tx) => {
                const freshSnap = await tx.get(bookingRef);
                if (!freshSnap.exists) return null;

                const freshBooking = freshSnap.data() || {};
                if (
                    !["pending", "searching_agent"].includes(freshBooking.status) ||
                    freshBooking.assignmentMode === "manual" ||
                    freshBooking.requiresManualAssignment === true ||
                    freshBooking.agentId
                ) {
                    return null;
                }

                if (freshBooking.status === "pending") {
                    tx.update(bookingRef, {
                        status: "searching_agent",
                        assignmentQueuedAt: FieldValue.serverTimestamp(),
                        assignmentMode: freshBooking.assignmentMode || "automatic",
                    });
                    return {
                        ...freshBooking,
                        status: "searching_agent",
                        assignmentMode: freshBooking.assignmentMode || "automatic",
                    };
                }

                return freshBooking;
            });

            if (!normalizedBooking) {
                console.log("New booking no longer eligible for auto assignment:", bookingId);
                return;
            }

            const assignmentSettings = await getAgentAssignmentSettings();
            if (!assignmentSettings.autoAssignmentEnabled) {
                console.log("Automatic assignment is disabled; booking remains queued:", bookingId);
                return;
            }

            // Future bookings remain in searching_agent so retryWaitingBookings
            // can assign them once they enter the configured assignment window.
            if (!shouldAssignNow(normalizedBooking, assignmentSettings.assignmentWindowHours)) {
                console.log("New booking queued for future assignment:", bookingId);
                return;
            }

            console.log("Starting immediate auto assignment:", bookingId);
            await assignAgent(bookingId, normalizedBooking);

        } catch (error) {
            console.error("New booking auto assignment error:", error);
            throw error;
        }
    }
);


// ========================================
// BOOKING STATUS NOTIFICATION
// ========================================

exports.sendBookingNotification = onDocumentWritten(
    {
        document: "bookings/{bookingId}",
        region: "us-central1",
    },
    async (event) => {

        try {

            if (!event.data) return;

            const before = event.data.before
                ? event.data.before.data()
                : null;

            const after = event.data.after
                ? event.data.after.data()
                : null;

            if (!after || !after.userId) {
                console.log("Booking notification skipped: missing after data/userId.");
                return;
            }

            const previousStatus = before ? before.status : null;
            const currentStatus = after.status;

            console.log("Booking notification trigger:", {
                bookingId: event.params.bookingId,
                userId: after.userId,
                previousStatus,
                currentStatus,
            });

            if (previousStatus === currentStatus) {
                console.log("Booking notification skipped: status unchanged.");
                return;
            }


            // Release the assigned agent on completion or cancellation.
            // agentReleasedAt prevents duplicate job increments on trigger retries.
            if (
                before &&
                before.status !== currentStatus &&
                ["completed", "cancelled"].includes(currentStatus) &&
                after.agentId &&
                after.agentReleasedAt == null
            ) {
                const db = getFirestore();
                const bookingRef = db.collection("bookings").doc(event.params.bookingId);
                const agentRef = db.collection("agents").doc(after.agentId);

                await db.runTransaction(async (tx) => {
                    const bookingSnap = await tx.get(bookingRef);
                    if (!bookingSnap.exists) return;
                    const freshBooking = bookingSnap.data();
                    if (
                        freshBooking.status !== currentStatus ||
                        freshBooking.agentReleasedAt != null ||
                        !freshBooking.agentId
                    ) return;

                    const agentSnap = await tx.get(agentRef);
                    if (
                        agentSnap.exists &&
                        agentSnap.data().currentBookingId === event.params.bookingId
                    ) {
                        tx.update(agentRef, {
                            isAvailable: true,
                            currentBookingId: null,
                            ...(currentStatus === "completed"
                                ? { jobs: FieldValue.increment(1) }
                                : {}),
                        });
                    }
                    tx.update(bookingRef, {
                        agentReleasedAt: FieldValue.serverTimestamp(),
                    });
                });
            }

            // SEND STATUS NOTIFICATIONS

            switch (currentStatus) {

                case "pending":
                case "searching_agent":

                    await sendNotification(
                        after.userId,
                        "Booking Received",
                        "We have received your booking and are finding the right service professional.",
                        "bookingUpdates",
                        event.params.bookingId
                    );

                    break;

                case "assigned":

                    await sendNotification(
                        after.userId,
                        "👨‍🔧 Service Expert Assigned",
                        `${after.agentName || "Our expert"} is on the way to handle your service professionally.`,
                        "bookingUpdates",
                        event.params.bookingId
                    );

                    break;


                case "accepted":

                    await sendNotification(
                        after.userId,
                        "✅ Booking Accepted",
                        `${after.agentName || "Your service professional"} has accepted your booking.`,
                        "bookingUpdates",
                        event.params.bookingId
                    );

                    break;


                case "on_the_way":

                    await sendNotification(
                        after.userId,
                        "🚗 Your Expert Is On The Way",
                        `${after.agentName || "Your service professional"} is on the way to your location.`,
                        "bookingUpdates",
                        event.params.bookingId
                    );

                    break;


                case "at_location":
                case "arrived":

                    await sendNotification(
                        after.userId,
                        "📍 Your Expert Has Arrived",
                        `${after.agentName || "Your service professional"} has arrived at your location.`,
                        "bookingUpdates",
                        event.params.bookingId
                    );

                    break;


                case "in_progress":

                    await sendNotification(
                        after.userId,
                        "🚿 Your Service Has Started",
                        `Our professional team has started your ${after.serviceName} service.`,
                        "bookingUpdates",
                        event.params.bookingId
                    );

                    break;


                case "payment_pending":

                    await sendNotification(
                        after.userId,
                        "💳 Payment Pending",
                        "Your service is completed successfully. Please complete the payment to finish your booking.",
                        "bookingUpdates",
                        event.params.bookingId
                    );

                    break;


                case "cancelled":

                    await sendNotification(
                        after.userId,
                        "❌ Booking Cancelled",
                        "Your booking has been cancelled. We hope to serve you again soon.",
                        "bookingUpdates",
                        event.params.bookingId
                    );

                    break;


                case "completed":

                    await sendNotification(
                        after.userId,
                        "🎉 Service Completed Successfully",
                        "Thank you for choosing The Wash. We hope you enjoyed your premium service experience ✨",
                        "bookingUpdates",
                        event.params.bookingId
                    );

                    break;

                default:

                    console.log(
                        "No notification for status:",
                        currentStatus
                    );

            }

        } catch (error) {
            console.error("sendBookingNotification trigger failed:", error);
            throw error;
        }

    }
);


// ========================================
// 🔄 AUTO ASSIGN AFTER ADMIN RESCHEDULE
// ========================================

exports.autoAssignAgentAfterRescheduleV2 = onDocumentUpdated(
    {
        document: "bookings/{bookingId}",
        region: "us-central1",
    },
    async (event) => {

        try {

            const before = event.data.before.data();
            const after = event.data.after.data();

            if (!before || !after) return;

            const bookingId = event.params.bookingId;

            const db = getFirestore();

            const bookingRef = db
                .collection("bookings")
                .doc(bookingId);


            // =================================
            // DETECT SCHEDULE CHANGES
            // =================================

            const dateChanged =
                timestampMillis(before.serviceDate) !==
                timestampMillis(after.serviceDate);

            const timeChanged =
                before.timeSlot !== after.timeSlot;

            if (!dateChanged && !timeChanged) {
                return;
            }


            // =================================
            // VALIDATE BOOKING
            // =================================

            if (
                ["completed", "cancelled"].includes(after.status)
            ) {
                return;
            }

            if (!after.serviceId) return;


            console.log(
                "Booking rescheduled:",
                bookingId
            );


            // =================================
            // RELEASE PREVIOUS AGENT
            // AND RESET BOOKING
            // =================================

            await db.runTransaction(async (tx) => {

                const freshBookingSnap =
                    await tx.get(bookingRef);

                if (!freshBookingSnap.exists) return;

                const booking = freshBookingSnap.data();


                // Ignore outdated trigger events.
                if (
                    timestampMillis(booking.serviceDate) !==
                    timestampMillis(after.serviceDate) ||
                    booking.timeSlot !== after.timeSlot
                ) {
                    return;
                }


                if (
                    ["completed", "cancelled"].includes(booking.status)
                ) {
                    return;
                }


                const previousAgentId = booking.agentId || null;

                const previousAgentSnapshot =
                    booking.agentSnapshot ||
                    (previousAgentId ? {
                        agentId: previousAgentId,
                        name: booking.agentName || "",
                        phone: booking.agentPhone || "",
                    } : null);


                // Read old agent before performing writes.
                let oldAgentRef = null;
                let oldAgentSnap = null;

                if (previousAgentId) {

                    oldAgentRef = db
                        .collection("agents")
                        .doc(previousAgentId);

                    oldAgentSnap = await tx.get(oldAgentRef);

                }


                // Release old agent only if still assigned
                // to this booking.

                if (
                    oldAgentSnap &&
                    oldAgentSnap.exists &&
                    oldAgentSnap.data().currentBookingId === bookingId
                ) {

                    tx.update(oldAgentRef, {

                        isAvailable: true,

                        currentBookingId: null,

                    });

                }


                // Reset booking.

                tx.update(bookingRef, {

                    status: "searching_agent",

                    assignmentMode: "automatic",

                    requiresManualAssignment: false,

                    previousAgentSnapshot,

                    agentId: null,

                    agentName: null,

                    agentPhone: null,

                    agentSnapshot: null,

                    retryCount: 0,

                    lastRetryAt: null,
                    assignmentVersion: FieldValue.increment(1),
                    agentReleasedAt: null,

                    rescheduledAt:
                        FieldValue.serverTimestamp(),

                });

            });


            // =================================
            // FETCH UPDATED BOOKING
            // =================================

            const refreshedSnap = await bookingRef.get();

            if (!refreshedSnap.exists) return;

            const refreshedBooking = refreshedSnap.data();


            // Verify that this event still represents
            // the latest booking schedule.

            if (
                timestampMillis(refreshedBooking.serviceDate) !==
                timestampMillis(after.serviceDate) ||
                refreshedBooking.timeSlot !== after.timeSlot
            ) {
                return;
            }

            if (
                refreshedBooking.status !== "searching_agent" ||
                refreshedBooking.agentId
            ) {
                return;
            }


            // =================================
            // START AUTOMATIC ASSIGNMENT
            // =================================

            const assignmentSettings = await getAgentAssignmentSettings();
            if (
                assignmentSettings.autoAssignmentEnabled &&
                shouldAssignNow(refreshedBooking, assignmentSettings.assignmentWindowHours)
            ) {

                await assignAgent(
                    bookingId,
                    refreshedBooking
                );

            } else {

                console.log(
                    "Future rescheduled booking. Waiting for assignment window:",
                    bookingId
                );

            }

        } catch (error) {

            console.error(
                "Reschedule auto assignment error:",
                error
            );

        }

    }
);


// ========================================
// 🕒 TIMESTAMP HELPER
// ========================================

function timestampMillis(value) {

    if (value == null) return null;

    if (typeof value.toMillis === "function") {
        return value.toMillis();
    }

    if (value instanceof Date) {
        return value.getTime();
    }

    // Support Timestamp values serialized through an API.
    if (typeof value === "object") {
        const seconds = value.seconds ?? value._seconds;
        const nanos = value.nanoseconds ?? value._nanoseconds ?? 0;

        if (Number.isFinite(Number(seconds))) {
            return Number(seconds) * 1000 + Math.floor(Number(nanos) / 1e6);
        }
    }

    if (typeof value === "string" || typeof value === "number") {
        const parsed = new Date(value).getTime();
        return Number.isNaN(parsed) ? null : parsed;
    }

    return null;

}


// ========================================
// ⏰ CHECK ASSIGNMENT TIME
// ========================================

function shouldAssignNow(booking, assignmentWindowHours = 24) {

    if (!booking.serviceDate) {
        return true;
    }

    const serviceDate =
        typeof booking.serviceDate.toDate === "function"
            ? booking.serviceDate.toDate()
            : new Date(booking.serviceDate);

    if (Number.isNaN(serviceDate.getTime())) {
        return false;
    }

    const diffHours =
        (serviceDate.getTime() - Date.now()) / 3600000;

    // Past bookings should not be assigned.
    // Assign only within the next 24 hours.

    return diffHours >= 0 && diffHours <= assignmentWindowHours;

}

// ========================================
// 📌 ACTIVE BOOKING STATUSES
// ========================================

const ACTIVE_BOOKING_STATUSES = [

    "assigned",

    "accepted",

    "on_the_way",

    "at_location",

    "arrived",

    "in_progress",

    "payment_pending",

];

// ========================================
// 🔍 CHECK AGENT TIME CONFLICT
// ========================================

async function hasTimeConflict(agentId, booking) {

    if (!booking.serviceDate || !booking.timeSlot) {
        return false;
    }

    const snapshot = await getFirestore()
        .collection("bookings")
        .where("agentId", "==", agentId)
        .where("serviceDate", "==", booking.serviceDate)
        .where("timeSlot", "==", booking.timeSlot)
        .where("status", "in", ACTIVE_BOOKING_STATUSES)
        .limit(1)
        .get();

    return !snapshot.empty;

}

// ========================================
// ⚡ ASSIGN WAITING BOOKINGS
// ========================================

async function assignWaitingBookings() {

    const assignmentSettings = await getAgentAssignmentSettings();
    if (!assignmentSettings.autoAssignmentEnabled) {
        console.log("Automatic assignment is disabled; waiting bookings remain queued.");
        return;
    }

    const db = getFirestore();

    // RECOVER LEGACY PENDING BOOKINGS
    // Older Flutter versions created bookings with status="pending". The
    // onDocumentCreated trigger cannot recover documents that already existed
    // before its deployment, so the scheduled worker normalizes eligible
    // legacy bookings into the normal searching_agent queue.
    const pendingSnapshot = await db
        .collection("bookings")
        .where("status", "==", "pending")
        .get();

    if (!pendingSnapshot.empty) {
        const pendingDocs = [...pendingSnapshot.docs].sort((a, b) => {
            const aTime = timestampMillis(a.data().createdAt) ?? 0;
            const bTime = timestampMillis(b.data().createdAt) ?? 0;
            return aTime - bTime;
        });

        let recoveredCount = 0;
        for (const pendingDoc of pendingDocs) {
            const bookingRef = pendingDoc.ref;
            try {
                const recovered = await db.runTransaction(async (tx) => {
                    const freshSnap = await tx.get(bookingRef);
                    if (!freshSnap.exists) return null;

                    const freshBooking = freshSnap.data() || {};
                    if (
                        freshBooking.status !== "pending" ||
                        !freshBooking.serviceId ||
                        freshBooking.agentId ||
                        freshBooking.assignmentMode === "manual" ||
                        freshBooking.requiresManualAssignment === true
                    ) {
                        return null;
                    }

                    // Do not change payment fields or any historical booking
                    // data. Cash bookings can legitimately have paymentStatus
                    // "pending" while waiting for the service.
                    const update = {
                        status: "searching_agent",
                        assignmentQueuedAt: freshBooking.assignmentQueuedAt || FieldValue.serverTimestamp(),
                    };
                    if (!freshBooking.assignmentMode) {
                        update.assignmentMode = "automatic";
                    }
                    tx.update(bookingRef, update);

                    return {
                        ...freshBooking,
                        ...update,
                        status: "searching_agent",
                        assignmentMode: freshBooking.assignmentMode || "automatic",
                    };
                });

                if (recovered) recoveredCount++;
            } catch (error) {
                console.error("Unable to recover pending booking:", pendingDoc.id, error);
            }
        }

        console.log("Legacy pending bookings recovered:", recoveredCount);
    }

    const snapshot = await db
        .collection("bookings")
        .where("status", "==", "searching_agent")
        .get();

    if (snapshot.empty) {

        console.log("No waiting bookings");

        return;

    }


    // Sort oldest-first in memory. This avoids requiring a composite
    // Firestore index for status + createdAt.
    const waitingDocs = [...snapshot.docs].sort((a, b) => {
        const aTime = timestampMillis(a.data().createdAt) ?? 0;
        const bTime = timestampMillis(b.data().createdAt) ?? 0;
        return aTime - bTime;
    });

    for (const doc of waitingDocs) {

        const booking = doc.data();

        // Skip manually controlled bookings.

        if (
            booking.assignmentMode === "manual" ||
            booking.requiresManualAssignment === true
        ) {
            continue;
        }

        if (booking.agentId) continue;

        if (!shouldAssignNow(booking, assignmentSettings.assignmentWindowHours)) continue;


        try {

            await assignAgent(
                doc.id,
                booking
            );

        } catch (error) {

            console.error(
                "Assignment failed:",
                doc.id,
                error
            );

        }

    }

}

// ========================================
// 🔁 RETRY WAITING BOOKINGS
// ========================================

exports.retryWaitingBookings = onSchedule(
    {
        schedule: "every 5 minutes",
        region: "us-central1",
        timeZone: "Asia/Kolkata",
    },
    async () => {

        console.log("Retrying waiting bookings...");

        await assignWaitingBookings();

    }
);

// ========================================
// 🔔 ASSIGN WHEN AGENT BECOMES AVAILABLE
// ========================================

exports.assignWhenAgentAvailable = onDocumentUpdated(
    {
        document: "agents/{agentId}",
        region: "us-central1",
    },
    async (event) => {

        const before = event.data.before.data();

        const after = event.data.after.data();

        if (!before || !after) return;

        // Check availability change.

        if (before.isAvailable === after.isAvailable) {
            return;
        }

        if (after.isAvailable !== true) {
            return;
        }

        console.log("Agent became available");

        await assignWaitingBookings();

    }
);

// Coordinate helpers: supports booking.address/location and agent lat/lng fields.
function getCoordinates(value) {
    if (!value || typeof value !== "object") return null;
    const lat = Number(value.latitude ?? value.lat);
    const lng = Number(value.longitude ?? value.lng ?? value.lon);
    if (!Number.isFinite(lat) || !Number.isFinite(lng) ||
        Math.abs(lat) > 90 || Math.abs(lng) > 180) return null;
    return { lat, lng };
}

function getBookingCoordinates(booking) {
    return getCoordinates(booking.location) ||
        getCoordinates(booking.address) ||
        getCoordinates(booking.customerLocation) ||
        getCoordinates(booking);
}

function distanceKm(a, b) {
    const rad = (v) => v * Math.PI / 180;
    const dLat = rad(b.lat - a.lat);
    const dLng = rad(b.lng - a.lng);
    const h = Math.sin(dLat / 2) ** 2 +
        Math.cos(rad(a.lat)) * Math.cos(rad(b.lat)) *
        Math.sin(dLng / 2) ** 2;
    return 6371 * 2 * Math.atan2(Math.sqrt(h), Math.sqrt(1 - h));
}

// ========================================
// 🧠 CORE AGENT ASSIGNMENT FUNCTION
// ========================================

async function assignAgent(bookingId, booking) {

    if (!booking || !booking.serviceId) return;

    // Do not automatically assign manually controlled bookings.

    if (
        booking.assignmentMode === "manual" ||
        booking.requiresManualAssignment === true
    ) {
        return;
    }

    if (booking.agentId) return;

    if (booking.status !== "searching_agent") return;

    const assignmentSettings = await getAgentAssignmentSettings();
    if (!assignmentSettings.autoAssignmentEnabled) return;
    if (!shouldAssignNow(booking, assignmentSettings.assignmentWindowHours)) return;

    const retryCount = Number(booking.retryCount || 0);
    if (assignmentSettings.maxRetryAttempts > 0 && retryCount >= assignmentSettings.maxRetryAttempts) {
        await getFirestore().collection("bookings").doc(bookingId).update({
            requiresManualAssignment: true,
            assignmentMode: "manual",
            assignmentFailureReason: "max_retry_attempts_reached",
            assignmentFailedAt: FieldValue.serverTimestamp(),
        });
        console.log("Booking escalated for manual assignment after max retries:", bookingId);
        return;
    }

    // The deployed scheduler remains every five minutes. This setting enforces
    // the minimum delay between attempts without requiring a redeployment.
    const lastRetryAt = timestampMillis(booking.lastRetryAt);
    if (lastRetryAt && Date.now() - lastRetryAt < assignmentSettings.retryIntervalMinutes * 60 * 1000) {
        return;
    }

    const db = getFirestore();

    const bookingRef = db
        .collection("bookings")
        .doc(bookingId);

    const settingsRef = db
        .collection("settings")
        .doc("agent_assignment");


    // =================================
    // FIND AVAILABLE AGENTS
    // =================================

    const agentsSnapshot = await db
        .collection("agents")
        .where("isActive", "==", true)
        .where("isAvailable", "==", true)
        .where("services", "array-contains", booking.serviceId)
        .get();


    if (agentsSnapshot.empty) {

        console.log("No available agents:", bookingId);

        await markBookingWaiting(bookingRef);

        return;

    }


    // =================================
    // ROUND ROBIN SELECTION
    // =================================

    const settingsSnap = await settingsRef.get();

    const lastAgentId = settingsSnap.exists
        ? settingsSnap.data().lastAgentId || null
        : null;

    const agents = agentsSnapshot.docs.sort(
        (a, b) => a.id.localeCompare(b.id)
    );

    const bookingCoordinates = getBookingCoordinates(booking);
    if (bookingCoordinates) {
        const retryExpansion = assignmentSettings.expandSearchRadius
            ? retryCount * assignmentSettings.radiusExpansionStepKm
            : 0;
        const searchRadiusKm = Math.min(
            assignmentSettings.maxAssignmentRadiusKm,
            assignmentSettings.initialAssignmentRadiusKm + retryExpansion
        );

        // Agents without coordinates remain eligible as a safe legacy fallback.
        const withinRadius = agents.filter((agent) => {
            const coords = getCoordinates(agent.data());
            return !coords || distanceKm(bookingCoordinates, coords) <= searchRadiusKm;
        });
        agents.splice(0, agents.length, ...withinRadius);

        if (agents.length === 0) {
            console.log("No agents found within assignment radius:", bookingId, searchRadiusKm);
            await markBookingWaiting(bookingRef);
            return;
        }

        agents.sort((a, b) => {
            const aCoords = getCoordinates(a.data());
            const bCoords = getCoordinates(b.data());
            const da = aCoords ? distanceKm(bookingCoordinates, aCoords) : Number.POSITIVE_INFINITY;
            const dbDistance = bCoords ? distanceKm(bookingCoordinates, bCoords) : Number.POSITIVE_INFINITY;
            return da - dbDistance || a.id.localeCompare(b.id);
        });
    }

    let startIndex = 0;

    if (lastAgentId && !bookingCoordinates) {

        const index = agents.findIndex(
            (agent) => agent.id === lastAgentId
        );

        if (index !== -1) {

            startIndex = (index + 1) % agents.length;

        }

    }


    // =================================
    // TRY AVAILABLE AGENTS
    // =================================

    for (let i = 0; i < agents.length; i++) {

        const selectedAgent = agents[
            (startIndex + i) % agents.length
        ];

        const agentRef = db
            .collection("agents")
            .doc(selectedAgent.id);


        const otp = Math.floor(
            1000 + Math.random() * 9000
        ).toString();


        // =================================
        // ATOMIC ASSIGNMENT
        // =================================

        const assigned = await db.runTransaction(async (tx) => {

            // READ BOOKING

            const bookingSnap = await tx.get(bookingRef);

            if (!bookingSnap.exists) {
                return false;
            }

            const freshBooking = bookingSnap.data();


            // READ AGENT

            const agentSnap = await tx.get(agentRef);

            if (!agentSnap.exists) {
                return false;
            }

            const freshAgent = agentSnap.data();


            // =================================
            // BOOKING VALIDATION
            // =================================

            if (
                freshBooking.status !== "searching_agent" ||
                freshBooking.agentId
            ) {
                return false;
            }

            if (
                Number(freshBooking.assignmentVersion || 0) !==
                Number(booking.assignmentVersion || 0)
            ) return false;

            if (
                freshBooking.assignmentMode === "manual" ||
                freshBooking.requiresManualAssignment === true
            ) {
                return false;
            }


            // Verify schedule is unchanged.

            if (
                timestampMillis(freshBooking.serviceDate) !==
                timestampMillis(booking.serviceDate) ||
                freshBooking.timeSlot !== booking.timeSlot
            ) {
                return false;
            }


            // =================================
            // AGENT VALIDATION
            // =================================

            if (
                freshAgent.isActive !== true ||
                freshAgent.isAvailable !== true
            ) {
                return false;
            }

            if (
                !Array.isArray(freshAgent.services) ||
                !freshAgent.services.includes(freshBooking.serviceId)
            ) {
                return false;
            }


            // =================================
            // CHECK TIME CONFLICT
            // =================================

            if (
                freshBooking.serviceDate &&
                freshBooking.timeSlot
            ) {

                const conflictQuery = db
                    .collection("bookings")
                    .where("agentId", "==", selectedAgent.id)
                    .where("serviceDate", "==", freshBooking.serviceDate)
                    .where("timeSlot", "==", freshBooking.timeSlot)
                    .where("status", "in", ACTIVE_BOOKING_STATUSES)
                    .limit(1);

                const conflicts = await tx.get(conflictQuery);

                if (!conflicts.empty) {
                    return false;
                }

            }


            // =================================
            // AGENT SNAPSHOT
            // =================================

            const agentSnapshot = {

                agentId: selectedAgent.id,
                businessAgentId: freshAgent.agentId || selectedAgent.id,

                name: freshAgent.name || "",

                phone: freshAgent.phone || "",

                photo: freshAgent.photo || "",

                rating: freshAgent.rating || 0,

                totalReviews: freshAgent.totalReviews || 0,

                jobs: freshAgent.jobs || 0,

                vehicleType: freshAgent.vehicleType || "",

                vehicleNumber: freshAgent.vehicleNumber || "",

            };


            // =================================
            // UPDATE BOOKING
            // =================================

            tx.update(bookingRef, {

                agentId: selectedAgent.id,

                agentName: freshAgent.name || "",

                agentPhone: freshAgent.phone || "",

                agentSnapshot,

                status: "assigned",

                assignmentMode: "automatic",

                requiresManualAssignment: false,

                otp,

                otpVerified: false,

                assignedAt:
                    FieldValue.serverTimestamp(),

                retryCount: 0,

                lastRetryAt: null,

            });


            // =================================
            // UPDATE AGENT
            // =================================

            tx.update(agentRef, {

                isAvailable: false,

                currentBookingId: bookingId,

            });


            // =================================
            // UPDATE ROUND ROBIN SETTINGS
            // =================================

            tx.set(
                settingsRef,
                {
                    lastAgentId: selectedAgent.id
                },
                {
                    merge: true
                }
            );


            return true;

        });


        if (assigned) {

            console.log(
                "Agent assigned successfully:",
                bookingId,
                selectedAgent.id
            );

            return;

        }

    }


    // =================================
    // NO SUITABLE AGENT FOUND
    // =================================

    console.log(
        "No conflict-free agent found:",
        bookingId
    );

    await markBookingWaiting(bookingRef);

}

// ========================================
// ⏳ MARK BOOKING AS WAITING
// ========================================

async function markBookingWaiting(bookingRef) {

    await getFirestore().runTransaction(async (tx) => {

        const snap = await tx.get(bookingRef);

        if (!snap.exists) return;

        const booking = snap.data();

        if (
            booking.status === "searching_agent" &&
            !booking.agentId &&
            booking.assignmentMode !== "manual" &&
            booking.requiresManualAssignment !== true
        ) {

            tx.update(bookingRef, {

                retryCount: FieldValue.increment(1),

                lastRetryAt:
                    FieldValue.serverTimestamp(),

            });

        }

    });

}

// ========================================
// 🎟️ APPLY PROMO CODE
// ========================================

exports.applyPromoCode = onCall(
    { region: "us-central1" },
    async (request) => {

        try {

            const { auth, data } = request;

            if (!auth) {
                throw new Error("Unauthorized");
            }

            const userId = auth.uid;

            const {
                bookingId,
                promoCode,
            } = data;

            if (!bookingId) {
                throw new Error("Booking ID missing");
            }

            const db = getFirestore();

            const bookingRef = db
                .collection("bookings")
                .doc(bookingId);

            const bookingSnap = await bookingRef.get();

            if (!bookingSnap.exists) {
                throw new Error("Booking not found");
            }

            const booking = bookingSnap.data();

            if (booking.userId !== userId) {
                throw new Error("Permission denied");
            }


            // =================================
            // CALCULATE SUBTOTAL
            // =================================

            const categories = booking.categories || [];

            const addons = booking.addons || [];

            let subtotal = 0;

            for (const category of categories) {

                subtotal +=
                    (Number(category.price) || 0) *
                    (Number(category.qty) || 1);

            }

            for (const addon of addons) {

                subtotal +=
                    (Number(addon.price) || 0) *
                    (Number(addon.qty) || 1);

            }


            // =================================
            // GET OLD PROMO
            // =================================

            const oldPromo = booking.appliedPromo || null;


            // =================================
            // REMOVE OLD PROMO / APPLY NEW PROMO
            // =================================

            await db.runTransaction(async (t) => {

                // Read old promo before writing.
                let oldPromoRef = null;

                if (oldPromo && oldPromo.code) {

                    const oldPromoQuery = await db
                        .collection("promoCodes")
                        .where("code", "==", oldPromo.code)
                        .limit(1)
                        .get();

                    if (!oldPromoQuery.empty) {

                        oldPromoRef = oldPromoQuery.docs[0].ref;

                    }

                }


                // REMOVE PROMO

                if (!promoCode) {

                    if (oldPromoRef) {

                        t.update(oldPromoRef, {

                            usedCount: FieldValue.increment(-1),

                        });

                    }

                    const gst = subtotal * 0.18;

                    const finalAmount = subtotal + gst;

                    t.update(bookingRef, {

                        appliedPromo: null,

                        promoCode: null,

                        discount: 0,

                        gst,

                        cgst: gst / 2,

                        sgst: gst / 2,

                        finalAmount,

                    });

                    return;

                }


                // =================================
                // FIND NEW PROMO
                // =================================

                const promoQuery = await db
                    .collection("promoCodes")
                    .where("code", "==", promoCode)
                    .limit(1)
                    .get();

                if (promoQuery.empty) {
                    throw new Error("Invalid promo code");
                }

                const promoDoc = promoQuery.docs[0];

                const promo = promoDoc.data();


                // =================================
                // VALIDATIONS
                // =================================

                if (!promo.isActive) {
                    throw new Error("Promo inactive");
                }

                if (
                    promo.expiryDate &&
                    promo.expiryDate.toDate() < new Date()
                ) {
                    throw new Error("Promo expired");
                }

                if (
                    promo.applicableServices &&
                    !promo.applicableServices.includes(booking.serviceId)
                ) {
                    throw new Error("Promo not valid for this service");
                }

                if (
                    promo.minOrderValue &&
                    subtotal < promo.minOrderValue
                ) {
                    throw new Error(
                        `Minimum order ₹${promo.minOrderValue}`
                    );
                }


                // =================================
                // USAGE LIMIT
                // =================================

                const currentUsed = promo.usedCount || 0;

                const usageLimit = promo.usageLimit || 0;

                // When replacing a promo with itself,
                // its previous usage is being released.

                const samePromo =
                    oldPromo &&
                    oldPromo.code === promoCode;

                const effectiveUsed =
                    samePromo
                        ? Math.max(0, currentUsed - 1)
                        : currentUsed;

                if (
                    usageLimit > 0 &&
                    effectiveUsed >= usageLimit
                ) {
                    throw new Error("Promo fully used");
                }


                // =================================
                // PER USER LIMIT
                // =================================

                const userUsageSnap = await db
                    .collection("bookings")
                    .where("userId", "==", userId)
                    .where("promoCode", "==", promoCode)
                    .get();

                const userLimit = promo.perUserLimit || 1;

                // Do not count this booking's existing use.
                const existingUseInCurrentBooking =
                    samePromo ? 1 : 0;

                if (
                    userUsageSnap.size - existingUseInCurrentBooking >=
                    userLimit
                ) {
                    throw new Error("Promo usage limit reached");
                }


                // =================================
                // CALCULATE DISCOUNT
                // =================================

                let discount = 0;

                if (promo.discountType === "percentage") {

                    discount =
                        subtotal *
                        ((promo.discountValue || 0) / 100);

                    if (promo.maxDiscount) {

                        discount = Math.min(
                            discount,
                            promo.maxDiscount
                        );

                    }

                } else {

                    discount = promo.discountValue || 0;

                }

                if (discount > subtotal) {
                    discount = subtotal;
                }


                // =================================
                // CALCULATE GST
                // =================================

                const taxableAmount = subtotal - discount;

                const gst = taxableAmount * 0.18;

                const finalAmount = taxableAmount + gst;


                // =================================
                // UPDATE PROMO COUNTS
                // =================================

                if (oldPromoRef && !samePromo) {

                    t.update(oldPromoRef, {

                        usedCount: FieldValue.increment(-1),

                    });

                }

                if (!samePromo) {

                    t.update(promoDoc.ref, {

                        usedCount: FieldValue.increment(1),

                    });

                }


                // =================================
                // UPDATE BOOKING
                // =================================

                t.update(bookingRef, {

                    appliedPromo: {

                        code: promo.code,

                        title: promo.title,

                        discountType: promo.discountType,

                        discountValue: promo.discountValue,

                        maxDiscount: promo.maxDiscount || 0,

                    },

                    promoCode: promo.code,

                    discount,

                    gst,

                    cgst: gst / 2,

                    sgst: gst / 2,

                    finalAmount,

                    promoAppliedAt:
                        FieldValue.serverTimestamp(),

                });

            });


            return {
                success: true,
                message: "Promo applied successfully",
            };

        } catch (error) {

            console.error("PROMO ERROR:", error);

            return {
                success: false,
                message: error.message,
            };

        }

    }
);

// ========================================
// 📩 SEND NOTIFICATION
// ========================================

async function sendNotification(
    userId,
    title,
    body,
    notificationType = "booking_update",
    actionId = "",
    actionType = "booking_details"
) {
    const db = getFirestore();
    const userRef = db.collection("users").doc(userId);

    try {
        const [userSnap, settingsSnap] = await Promise.all([
            userRef.get(),
            db.collection("settings").doc(userId).get(),
        ]);

        const userData = userSnap.exists ? userSnap.data() : {};
        const settingsData = settingsSnap.exists ? settingsSnap.data() : {};

        const settings = {
            ...(userData.notificationSettings || {}),
            ...userData,
            ...(settingsData.notificationSettings || {}),
            ...settingsData,
        };

        // In-app notification is created before checking FCM settings/tokens.
        const notificationRef = await userRef.collection("notifications").add({
            title: String(title || "The Wash"),
            body: String(body || ""),
            type: String(notificationType || "booking_update"),
            actionType: String(actionType || ""),
            actionId: String(actionId || ""),
            isRead: false,
            createdAt: FieldValue.serverTimestamp(),
        });

        console.log("IN_APP_NOTIFICATION_CREATED", {
            userId,
            notificationId: notificationRef.id,
            notificationType,
            actionId,
        });

        const pushPreference = settings.channels?.push ?? settings.pushEnabled;
        if (pushPreference === false) {
            console.log("FCM skipped: push disabled by preference.", userId);
            return { inAppCreated: true, pushSent: false, reason: "push_disabled" };
        }

        const typePreference =
            settings.types?.[notificationType] ?? settings[notificationType];

        if (typePreference === false) {
            console.log("FCM skipped: notification type disabled.", {
                userId,
                notificationType,
            });
            return { inAppCreated: true, pushSent: false, reason: "type_disabled" };
        }

        // Read legacy root token (users/{uid}.fcmToken) AND token subcollection.
        const tokenSnapshot = await userRef.collection("tokens").get();
        const tokenSet = new Set();

        const legacyToken = userData.fcmToken || userData.token;
        if (typeof legacyToken === "string" && legacyToken.trim()) {
            tokenSet.add(legacyToken.trim());
        }

        for (const tokenDoc of tokenSnapshot.docs) {
            const tokenData = tokenDoc.data() || {};
            const token = tokenData.token || tokenData.fcmToken;
            if (typeof token === "string" && token.trim()) {
                tokenSet.add(token.trim());
            }
        }

        const tokens = [...tokenSet];

        if (tokens.length === 0) {
            console.warn("FCM skipped: no tokens found.", { userId });
            return { inAppCreated: true, pushSent: false, reason: "no_tokens" };
        }

        console.log("FCM_SEND_START", {
            userId,
            tokenCount: tokens.length,
            notificationType,
        });

        // ========================================
        // NOTIFICATION SOUND CONFIGURATION
        // ========================================

        const isBookingUpdate =
            notificationType === "bookingUpdates";

        const isServiceReminder =
            notificationType === "serviceReminder";

        const androidChannelId = isBookingUpdate
            ? "booking_updates_sound_v1"
            : isServiceReminder
                ? "service_reminders_sound_v1"
                : "high_importance_channel";

        const iosSound = (isBookingUpdate || isServiceReminder)
            ? "notification_sound.wav"
            : "default";


        // ========================================
        // FCM MESSAGE
        // ========================================

        const message = {
            tokens,

            notification: {
                title: String(title || "The Wash"),
                body: String(body || ""),
            },

            data: {
                title: String(title || "The Wash"),
                body: String(body || ""),
                type: String(notificationType || "booking_update"),
                serviceId: String(actionId || ""),
                actionId: String(actionId || ""),
                actionType: String(actionType || ""),
            },

            android: {
                priority: "high",

                notification: {
                    channelId: androidChannelId,
                    priority: "max",
                    defaultVibrateTimings: true,
                },
            },

            apns: {
                payload: {
                    aps: {
                        sound: iosSound,
                        badge: 1,
                    },
                },
            },
        };

        const response = await getMessaging().sendEachForMulticast(message);

        console.log("FCM_SEND_RESULT", {
            userId,
            successCount: response.successCount,
            failureCount: response.failureCount,
        });

        const invalidTokenDeletes = [];
        response.responses.forEach((result, index) => {
            if (result.success) return;

            const errorCode = result.error?.code || "";
            console.error("FCM_TOKEN_SEND_FAILED", {
                userId,
                tokenIndex: index,
                errorCode,
                errorMessage: result.error?.message,
            });

            if (
                errorCode.includes("registration-token-not-registered") ||
                errorCode.includes("invalid-registration-token")
            ) {
                const failedToken = tokens[index];

                for (const tokenDoc of tokenSnapshot.docs) {
                    const tokenData = tokenDoc.data() || {};
                    if ((tokenData.token || tokenData.fcmToken) === failedToken) {
                        invalidTokenDeletes.push(tokenDoc.ref.delete());
                    }
                }

                if (userData.fcmToken === failedToken) {
                    invalidTokenDeletes.push(
                        userRef.update({
                            fcmToken: FieldValue.delete(),
                            lastTokenUpdate: FieldValue.serverTimestamp(),
                        })
                    );
                }
            }
        });

        if (invalidTokenDeletes.length) {
            await Promise.allSettled(invalidTokenDeletes);
        }

        return {
            inAppCreated: true,
            pushSent: response.successCount > 0,
            successCount: response.successCount,
            failureCount: response.failureCount,
        };
    } catch (error) {
        console.error("sendNotification failed:", {
            userId,
            notificationType,
            actionId,
            message: error.message,
            code: error.code,
            stack: error.stack,
        });
        throw error;
    }
}

exports.sendRecurringServiceReminders = onSchedule(
    {
        schedule: "every 30 minutes",
        timeZone: "Asia/Kolkata",
        region: "us-central1",
    },
    async () => {

        const db = getFirestore();

        const now = Timestamp.now();


        // =================================
        // GET ACTIVE REMINDERS
        // =================================

        const snapshot = await db
            .collection("serviceReminders")
            .where("status", "==", "active")
            .where("nextReminderDate", "<=", now)
            .where("notificationSent", "==", false)
            .get();


        if (snapshot.empty) {

            console.log("No reminders today");

            return null;

        }


        // =================================
        // PROCESS REMINDERS
        // =================================

        for (const doc of snapshot.docs) {

            const reminder = doc.data();

            try {

                // =================================
                // SELECT NOTIFICATION CONTENT
                // =================================

                let title = "";

                let body = "";


                switch (reminder.serviceId?.toLowerCase()) {

                    case "watertank_cleaning":

                        title = "🚿 Time to refresh your water tank";

                        body =
                            "Keep your family safe with clean & hygienic water 💧";

                        break;


                    case "car_wash":

                        title = "🚗 Ready for a Premium Wash?";

                        body =
                            "Book your next professional car wash today ✨";

                        break;


                    case "ac_cleaning":

                        title = "❄️ AC Cleaning Reminder";

                        body =
                            "Improve cooling & air quality with timely AC servicing.";

                        break;


                    case "solar_cleaning":

                        title = "☀️ Boost solar efficiency";

                        body =
                            "Dust buildup reduces performance. Schedule your solar cleaning today.";

                        break;


                    case "pick&drop_laundry":

                        title = "🧺 Laundry pickup reminder";

                        body =
                            "Fresh clothes delivered to your doorstep with care.";

                        break;


                    default:

                        title = "🔔 Service Reminder";

                        body =
                            `Book your ${reminder.serviceName} service again.`;

                }


                // =================================
                // SEND NOTIFICATION
                // =================================

                await sendNotification(

                    reminder.userId,

                    title,

                    body,

                    "serviceReminder",

                    reminder.serviceId,

                    "service_details"

                );


                // =================================
                // CALCULATE NEXT REMINDER DATE
                // =================================

                const intervalDays =
                    Number(reminder.intervalDays || 30);

                const nextDate = new Date(
                    reminder.nextReminderDate.toDate().getTime() +
                    intervalDays * 24 * 60 * 60 * 1000
                );


                // =================================
                // UPDATE REMINDER
                // =================================

                await doc.ref.update({

                    notificationSent: false,

                    nextReminderDate:
                        Timestamp.fromDate(
                            nextDate
                        ),

                    lastNotificationAt:
                        FieldValue.serverTimestamp(),

                });


                console.log({

                    reminderId: doc.id,

                    user: reminder.userId,

                    service: reminder.serviceName,

                    nextReminder: nextDate,

                });

            } catch (error) {

                console.error(
                    "Reminder processing error:",
                    error
                );

            }

        }


        return null;

    }
);