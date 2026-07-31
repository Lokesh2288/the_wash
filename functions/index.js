const { onSchedule, } = require("firebase-functions/v2/scheduler");
const functions = require("firebase-functions");
const { onDocumentWritten, onDocumentCreated, onDocumentUpdated } = require("firebase-functions/v2/firestore");
const admin = require("firebase-admin");
const { FieldValue } = require("firebase-admin/firestore");
const { onCall, onRequest } = require("firebase-functions/v2/https");
const Razorpay = require("razorpay");

const razorpay = new Razorpay({
    key_id: "rzp_test_SrdK5588uLYlHA",
    key_secret: "7n72uuj2SuQ30aBRaRgR4HZ2",
});

const crypto = require("crypto");
const webhookSecret = "thewash@2026#razorpayWebhook";

admin.initializeApp();

exports.createRazorpayOrder = onCall(async (request) => {
    try {
        const amount = request.data.amount;
        const options = {
            amount: amount,
            currency: "INR",
            receipt: `receipt_${Date.now()}`,
        };
        const order = await razorpay.orders.create(options);
        return {
            success: true,
            orderId: order.id,
        };

    } catch (error) {

        console.error("RAZORPAY ORDER ERROR:", error);

        return {
            success: false,
            message: error.message,
        };
    }
});

exports.razorpayWebhook = onRequest(async (req, res) => {

    try {

        const signature =
            req.headers["x-razorpay-signature"];

        const body = JSON.stringify(req.body);

        const expectedSignature = crypto
            .createHmac("sha256", webhookSecret)
            .update(body)
            .digest("hex");

        /// VERIFY SIGNATURE
        if (signature !== expectedSignature) {

            console.log("Invalid webhook signature");

            return res.status(400).send("Invalid signature");
        }

        console.log("Webhook verified");

        const event = req.body.event;

        console.log("EVENT:", event);

        /// HANDLE EVENTS
        switch (event) {

            case "payment.captured":

                console.log("Payment captured");

                break;

            case "payment.failed":

                console.log("Payment failed");

                break;
        }

        res.status(200).send("Webhook received");

    } catch (e) {

        console.error(e);

        res.status(500).send("Webhook Error");
    }
});

exports.createBookingWithPromo = onCall(
    { region: "us-central1" },
    async (request) => {
        try {
            const { auth, data } = request;

            // =========================
            // AUTH CHECK
            // =========================
            if (!auth) {
                throw new Error("Unauthorized");
            }

            const userId = auth.uid;

            // =========================
            // GET USER INFO
            // =========================
            const userRecord = await admin.auth().getUser(userId);

            const userName = userRecord.displayName || "";
            const phone = userRecord.phoneNumber || "";

            // =========================
            // GET DATA FROM FLUTTER
            // =========================
            const serviceId = data.serviceId || "";
            const serviceName = data.serviceName || "";

            const categories = Array.isArray(data.categories) ?
                data.categories :
                [];

            const addons = Array.isArray(data.addons) ?
                data.addons :
                [];

            // ✅ SAFE PROMO CODE
            const promoCode =
                typeof data.promoCode === "string" ?
                    data.promoCode.trim() :
                    "";

            // =========================
            // CALCULATE PRICES
            // =========================
            let price = 0;
            let addonsPrice = 0;

            for (const c of categories) {
                const itemPrice = Number(c.price || 0);
                const qty = Number(c.qty || 0);

                price += itemPrice * qty;
            }

            for (const a of addons) {
                const addonPrice = Number(a.price || 0);
                const qty = Number(a.qty || 0);

                addonsPrice += addonPrice * qty;
            }

            const subtotal = price + addonsPrice;

            // =========================
            // PROMO
            // =========================
            let discount = 0;
            let appliedPromoCode = "";

            if (promoCode !== "") {
                const promoSnap = await admin.firestore()
                    .collection("promoCodes")
                    .where("code", "==", promoCode)
                    .limit(1)
                    .get();

                if (promoSnap.empty) {
                    throw new Error("Invalid promo code");
                }

                const promoDoc = promoSnap.docs[0];
                const promo = promoDoc.data();

                // =========================
                // VALIDATIONS
                // =========================

                if (promo.isActive !== true) {
                    throw new Error("Promo inactive");
                }

                // expiry
                if (
                    promo.expiryDate &&
                    promo.expiryDate.toDate() < new Date()
                ) {
                    throw new Error("Promo expired");
                }

                // usage limit
                if (
                    promo.usageLimit &&
                    (promo.usedCount || 0) >= promo.usageLimit
                ) {
                    throw new Error("Promo limit reached");
                }

                // applicable services
                if (
                    Array.isArray(promo.applicableServices) &&
                    promo.applicableServices.length > 0 &&
                    !promo.applicableServices.includes(serviceId)
                ) {
                    throw new Error("Promo not valid for this service");
                }

                // minimum order
                if (
                    promo.minimumOrder &&
                    subtotal < promo.minimumOrder
                ) {
                    throw new Error(
                        `Minimum order ₹${promo.minimumOrder} required`,
                    );
                }

                // =========================
                // PER USER CHECK
                // =========================

                const userPromoRef = admin.firestore()
                    .collection("users")
                    .doc(userId)
                    .collection("usedPromos")
                    .doc(promoDoc.id);

                const userPromoSnap = await userPromoRef.get();

                if (userPromoSnap.exists) {
                    throw new Error("Promo already used");
                }

                // =========================
                // DISCOUNT
                // =========================

                if (promo.discountType === "percentage") {
                    discount =
                        subtotal * (Number(promo.discountValue || 0) / 100);

                    if (promo.maxDiscount) {
                        discount = Math.min(
                            discount,
                            Number(promo.maxDiscount),
                        );
                    }
                } else {
                    discount = Number(promo.discountValue || 0);
                }

                appliedPromoCode = promo.code || "";

                // =========================
                // LOCK PROMO USAGE
                // =========================

                await admin.firestore().runTransaction(async (t) => {
                    const freshPromo = await t.get(promoDoc.ref);

                    const freshData = freshPromo.data();

                    if (
                        freshData.usageLimit &&
                        (freshData.usedCount || 0) >= freshData.usageLimit
                    ) {
                        throw new Error("Promo exhausted");
                    }

                    t.update(promoDoc.ref, {
                        usedCount:
                            admin.firestore.FieldValue.increment(1),
                    });

                    t.set(userPromoRef, {
                        usedAt: new Date(),
                        promoCode: appliedPromoCode,
                    });
                });
            }

            // =========================
            // FINAL AMOUNT
            // =========================

            let finalAmount = subtotal - discount;

            if (finalAmount < 0) {
                finalAmount = 0;
            }

            // =========================
            // GENERATE OTP
            // =========================

            const otp = Math.floor(
                1000 + Math.random() * 9000,
            ).toString();

            // =========================
            // CREATE BOOKING
            // =========================

            const bookingRef = admin
                .firestore()
                .collection("bookings")
                .doc();

            await bookingRef.set({

                // BOOKING
                bookingId: bookingRef.id,

                // USER
                userId,
                userName,
                phone,

                // SERVICE
                serviceId,
                serviceName,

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

                // AGENT
                agentId: null,
                agentName: null,
                agentPhone: null,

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
                createdAt: admin.firestore.FieldValue.serverTimestamp(),
            });

            // =========================
            // SUCCESS
            // =========================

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
    },
);

// =============================
// 🔔 BOOKING STATUS NOTIFICATION
// =============================
exports.sendBookingNotification = onDocumentWritten(
    {
        document: "bookings/{bookingId}",
        region: "us-central1",
    },
    async (event) => {
        try {
            if (!event.data) return;

            const before = event.data.before ? event.data.before.data() : null;
            const after = event.data.after ? event.data.after.data() : null;

            if (!after || !after.userId) return;

            const previousStatus = before ? before.status : null;
            const currentStatus = after.status;

            if (previousStatus === currentStatus) return;

            if (
                before &&
                before.status !== "completed" &&
                currentStatus === "completed" &&
                after.agentId
            ) {
                await admin.firestore()
                    .collection("agents")
                    .doc(after.agentId)
                    .update({
                        isAvailable: true,
                        jobs: FieldValue.increment(1),
                    });

                console.log("Agent freed & job count incremented:", after.agentId);
            }
            switch (currentStatus) {

                case "assigned":
                    await sendNotification(
                        after.userId,
                        "👨‍🔧 Service Expert Assigned",
                        `${after.agentName || "Our expert"} is on the way to handle your service professionally.`,
                        "bookingUpdates",
                        event.params.bookingId,
                    );
                    break;


                case "in_progress":
                    await sendNotification(
                        after.userId,
                        "🚿 Your Service Has Started",
                        `Our professional team has started your ${after.serviceName} service.`,
                        "bookingUpdates",
                        event.params.bookingId,
                    );
                    break;


                case "payment":
                    await sendNotification(
                        after.userId,
                        "💳 Payment Pending",
                        `Your service is completed successfully. Please complete the payment to finish your booking.`,
                        "bookingUpdates",
                        event.params.bookingId,
                    );
                    break;


                case "cancelled":
                    await sendNotification(
                        after.userId,
                        "❌ Booking Cancelled",
                        `Your booking has been cancelled. We hope to serve you again soon.`,
                        "bookingUpdates",
                        event.params.bookingId,
                    );
                    break;


                case "completed":
                    await sendNotification(
                        after.userId,
                        "🎉 Service Completed Successfully",
                        `Thank you for choosing The Wash. We hope you enjoyed your premium service experience ✨`,
                        "bookingUpdates",
                        event.params.bookingId,
                    );
                    break;


                default:
                    console.log(
                        "No notification for status:",
                        currentStatus,
                    );
            }
        } catch (error) {
            console.error("Notification error:", error);
        }
    },
);


// =============================
// 🤖 AUTO ASSIGN ON BOOKING CREATE
// =============================
exports.autoAssignAgent = onDocumentCreated(
    {
        document: "bookings/{bookingId}",
        region: "us-central1",
    },
    async (event) => {
        try {
            const snap = event.data;
            if (!snap) return;

            const booking = snap.data();
            const bookingId = event.params.bookingId;

            if (!booking || !booking.serviceId) return;

            if (
                shouldAssignNow(booking)
            ) {

                await assignAgent(
                    bookingId,
                    booking,
                );

            } else {

                console.log(
                    "Future booking saved:",
                    bookingId,
                );
            }
        } catch (error) {
            console.error("Auto assign error:", error);
        }
    },
);

exports.assignWhenAgentAvailable =
    onDocumentUpdated(
        {
            document: "agents/{agentId}",
            region: "us-central1",
        },
        async (event) => {

            const before =
                event.data.before.data();

            const after =
                event.data.after.data();

            if (
                before.isAvailable === after.isAvailable
            ) {
                return;
            }

            if (after.isAvailable !== true) {
                return;
            }

            console.log(
                "Agent became available"
            );

            await assignWaitingBookings();

        });


function shouldAssignNow(booking) {

    if (!booking.serviceDate) {
        return true;
    }

    const serviceDate = booking.serviceDate.toDate();

    const now = new Date();

    const diffHours =
        (serviceDate.getTime() - now.getTime()) / 3600000;

    // Assign only within next 24 hours
    return diffHours <= 24;
}

async function hasTimeConflict(agentId, booking) {

    const snapshot = await admin.firestore()
        .collection("bookings")
        .where("agentId", "==", agentId)
        .where("serviceDate", "==", booking.serviceDate)
        .where("timeSlot", "==", booking.timeSlot)
        .where("status", "in", [
            "assigned",
            "accepted",
            "on_the_way",
            "arrived",
            "in_progress",
            "payment",
        ])
        .limit(1)
        .get();

    return !snapshot.empty;
}

// =============================
// ⚡ ASSIGN WAITING BOOKINGS WHEN AGENT BECOMES AVAILABLE
// =============================
async function assignWaitingBookings() {

    const snapshot = await admin.firestore()
        .collection("bookings")
        .where("status", "==", "searching_agent")
        .orderBy("createdAt", "asc")
        .get();

    if (snapshot.empty) {

        console.log("No waiting bookings");

        return;
    }

    for (const doc of snapshot.docs) {

        const booking = doc.data();

        // Skip future bookings
        if (!shouldAssignNow(booking)) {

            continue;
        }

        try {

            await assignAgent(
                doc.id,
                booking,
            );

        } catch (e) {

            console.error(
                "Assignment failed:",
                doc.id,
                e,
            );
        }
    }
}

exports.retryWaitingBookings =
    onSchedule(
        {
            schedule: "every 5 minutes",
            region: "us-central1",
            timeZone: "Asia/Kolkata",
        },
        async () => {

            console.log(
                "Retry waiting bookings..."
            );

            await assignWaitingBookings();

        });

// =============================
// 🧠 CORE ASSIGN FUNCTION
// =============================
async function assignAgent(bookingId, booking) {

    if (!shouldAssignNow(booking)) {

        console.log(
            "Future booking. Skip assignment:",
            bookingId,
        );

        return;
    }

    const serviceId = booking.serviceId;

    const agentsSnapshot = await admin.firestore()
        .collection("agents")
        .where("isActive", "==", true)
        .where("isAvailable", "==", true)
        .where("services", "array-contains", serviceId)
        .get();

    if (agentsSnapshot.empty) {

        console.log("No available agents");

        await admin.firestore()
            .collection("bookings")
            .doc(bookingId)
            .update({

                status: "searching_agent",

                retryCount:
                    FieldValue.increment(1),

                lastRetryAt:
                    FieldValue.serverTimestamp(),

            });

        return;
    }

    const settingsRef =
        admin.firestore()
            .collection("settings")
            .doc("agent_assignment");

    const settings =
        await settingsRef.get();

    let lastAgentId = null;

    if (settings.exists) {

        lastAgentId =
            settings.data().lastAgentId || null;
    }

    const agents =
        agentsSnapshot.docs.sort(
            (a, b) => a.id.localeCompare(b.id),
        );

    let startIndex = 0;

    if (lastAgentId) {

        const index =
            agents.findIndex(
                (a) => a.id === lastAgentId,
            );

        if (index !== -1) {

            startIndex =
                (index + 1) % agents.length;
        }
    }

    let selectedAgent = null;

    for (let i = 0; i < agents.length; i++) {

        const agent =
            agents[(startIndex + i) % agents.length];

        const conflict =
            await hasTimeConflict(
                agent.id,
                booking,
            );

        if (!conflict) {

            selectedAgent = agent;

            break;
        }
    }

    if (!selectedAgent) {

        console.log(
            "All agents busy in same slot",
        );

        await admin.firestore()
            .collection("bookings")
            .doc(bookingId)
            .update({

                status: "searching_agent",

                retryCount:
                    FieldValue.increment(1),

                lastRetryAt:
                    FieldValue.serverTimestamp(),

            });

        return;
    }

    const otp =
        Math.floor(
            1000 +
            Math.random() * 9000,
        ).toString();

    const agent =
        selectedAgent.data();

    await admin.firestore()
        .collection("bookings")
        .doc(bookingId)
        .update({

            agentId:
                selectedAgent.id,

            agentName:
                agent.name || "",

            agentPhone:
                agent.phone || "",

            status:
                "assigned",

            otp,

            assignedAt:
                FieldValue.serverTimestamp(),

        });

    await admin.firestore()
        .collection("agents")
        .doc(selectedAgent.id)
        .update({

            isAvailable: false,

            currentBookingId:
                bookingId,

        });

    await settingsRef.set({

        lastAgentId:
            selectedAgent.id,

    }, {

        merge: true,

    });

    console.log(
        "Assigned:",
        bookingId,
        selectedAgent.id,
    );
}


// =============================
// 🧠 PROMOCODE ADD/REMOVE FUNCTION
// =============================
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

            const db = admin.firestore();

            const bookingRef = db.collection("bookings").doc(bookingId);
            const bookingSnap = await bookingRef.get();

            if (!bookingSnap.exists) {
                throw new Error("Booking not found");
            }

            const booking = bookingSnap.data();

            if (booking.userId !== userId) {
                throw new Error("Permission denied");
            }

            // =========================
            // 🧾 CALCULATE SUBTOTAL
            // =========================

            const categories = booking.categories || [];
            const addons = booking.addons || [];

            let subtotal = 0;

            for (const cat of categories) {
                subtotal += (cat.price || 0) * (cat.qty || 1);
            }

            for (const addon of addons) {
                subtotal += (addon.price || 0) * (addon.qty || 1);
            }

            // =========================
            // 🔄 REMOVE OLD PROMO
            // =========================

            const oldPromo = booking.appliedPromo || null;

            await db.runTransaction(async (t) => {
                // REMOVE OLD PROMO COUNT
                if (oldPromo && oldPromo.code) {
                    const oldPromoQuery = await db
                        .collection("promoCodes")
                        .where("code", "==", oldPromo.code)
                        .limit(1)
                        .get();

                    if (!oldPromoQuery.empty) {
                        const oldPromoRef = oldPromoQuery.docs[0].ref;

                        t.update(oldPromoRef, {
                            usedCount: FieldValue.increment(-1),
                        });
                    }
                }

                // =========================
                // ❌ REMOVE PROMO ONLY
                // =========================

                if (!promoCode) {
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

                // =========================
                // 🎯 FIND PROMO
                // =========================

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

                // =========================
                // 🔐 SECURITY CHECKS
                // =========================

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
                        `Minimum order ₹${promo.minOrderValue}`,
                    );
                }

                const currentUsed = promo.usedCount || 0;
                const usageLimit = promo.usageLimit || 0;

                if (usageLimit > 0 && currentUsed >= usageLimit) {
                    throw new Error("Promo fully used");
                }

                // =========================
                // 👤 PER USER LIMIT
                // =========================

                const userUsageSnap = await db
                    .collection("bookings")
                    .where("userId", "==", userId)
                    .where("promoCode", "==", promoCode)
                    .get();

                const userLimit = promo.perUserLimit || 1;

                if (userUsageSnap.size >= userLimit) {
                    throw new Error("Promo usage limit reached");
                }

                // =========================
                // 💸 CALCULATE DISCOUNT
                // =========================

                let discount = 0;

                if (promo.discountType === "percentage") {
                    discount =
                        subtotal * ((promo.discountValue || 0) / 100);

                    if (promo.maxDiscount) {
                        discount = Math.min(
                            discount,
                            promo.maxDiscount,
                        );
                    }
                } else {
                    discount = promo.discountValue || 0;
                }

                if (discount > subtotal) {
                    discount = subtotal;
                }

                const taxableAmount = subtotal - discount;

                const gst = taxableAmount * 0.18;

                const finalAmount = taxableAmount + gst;

                // =========================
                // 🔼 INCREMENT USED COUNT
                // =========================

                t.update(promoDoc.ref, {
                    usedCount: FieldValue.increment(1),
                });

                // =========================
                // 💾 UPDATE BOOKING
                // =========================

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
            };
        } catch (e) {
            return {
                success: false,
                message: e.message,
            };
        }
    },
);


// =============================
// 📩 SEND NOTIFICATION
// =============================
async function sendNotification(
    userId,
    title,
    body,
    notificationType = "booking_update",
    actionId = "",
    actionType = "booking_details",
) {

    try {

        // =========================
        // GET USER SETTINGS
        // =========================

        const settingsDoc = await admin.firestore()
            .collection("settings")
            .doc(userId)
            .get();

        if (!settingsDoc.exists) {
            console.log("No settings found");
            return;
        }

        const settings = settingsDoc.data();

        // =========================
        // SAVE IN-APP NOTIFICATION
        // =========================

        await admin.firestore()
            .collection("users")
            .doc(userId)
            .collection("notifications")
            .add({

                title,
                body,

                type: notificationType,

                actionType,

                actionId,

                isRead: false,

                createdAt:
                    admin.firestore.FieldValue.serverTimestamp(),

            });

        // =========================
        // CHECK PUSH CHANNEL
        // =========================

        /// SUPPORT OLD + NEW STRUCTURE
        const pushEnabled =

            (settings.channels &&
                settings.channels.push === true)

            ||

            settings.pushEnabled === true;
        if (!pushEnabled) {

            console.log(
                "Push disabled",
            );

            return;
        }

        const typeEnabled =
            (settings.types &&
                settings.types[
                notificationType
                ] === true)
            ||
            settings &&
            settings[
            notificationType
            ] === true;

        if (!typeEnabled) {

            console.log(
                "Notification type disabled",
            );

            return;
        }

        // =========================
        // GET USER TOKENS
        // =========================

        const tokensSnapshot = await admin.firestore()
            .collection("users")
            .doc(userId)
            .collection("tokens")
            .get();

        if (tokensSnapshot.empty) {
            console.log("No tokens found");
            return;
        }

        const tokens = [];

        tokensSnapshot.forEach((doc) => {

            const data = doc.data();

            if (data.token) {
                tokens.push(data.token);
            }
        });

        if (tokens.length === 0) {
            console.log("No valid tokens");
            return;
        }

        // =========================
        // SEND FCM
        // =========================

        const message = {
            tokens,
            notification: {
                title,
                body,
            },
            data: {
                title,
                body,
                type: notificationType,
                serviceId: String(actionId),
            },

            android: {
                priority: "high",
                notification: {
                    channelId: "high_importance_channel",
                    sound: "booking_notification",
                    priority: "max",
                    defaultVibrateTimings: true,
                },
            },

            apns: {
                payload: {
                    aps: {
                        sound: "default",
                        badge: 1,
                    },
                },
            },
        };

        const response =
            await admin.messaging()
                .sendEachForMulticast(message);

        console.log(
            "Notifications sent:",
            response.successCount,
        );

        // =========================
        // REMOVE INVALID TOKENS
        // =========================

        const removePromises = [];

        response.responses.forEach((resp, idx) => {

            if (!resp.success) {

                const errorCode = resp.error && resp.error.code || "";

                if (
                    errorCode.includes(
                        "registration-token-not-registered",
                    )
                ) {

                    removePromises.push(
                        tokensSnapshot.docs[idx].ref.delete(),
                    );
                }
            }
        });

        await Promise.all(removePromises);

    } catch (error) {

        console.error(
            "Notification error:",
            error,
        );
    }
}

exports.sendRecurringServiceReminders =
    onSchedule(
        {
            // schedule: "every day 10:00",
            //            schedule: "every 5 minutes",
            schedule: "every 30 minutes",
            timeZone: "Asia/Kolkata",
            region: "us-central1",
        },
        async () => {

            const db = admin.firestore();
            const now = admin.firestore.Timestamp.now();

            /// GET ACTIVE REMINDERS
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

            for (const doc of snapshot.docs) {

                const reminder = doc.data();

                try {

                    /// GET USER TOKENS
                    const tokensSnapshot = await db
                        .collection("users")
                        .doc(reminder.userId)
                        .collection("tokens")
                        .get();

                    const tokens = tokensSnapshot.docs.map(
                        (d) => d.data().token,
                    );

                    if (tokens.length === 0) {
                        console.log("No tokens");
                        continue;
                    }

                    let title = "";
                    let body = "";

                    switch (reminder.serviceId?.toLowerCase()) {

                        /// WATER TANK
                        case "watertank_cleaning":
                            title = "🚿 Time to refresh your water tank";
                            body = "Keep your family safe with clean & hygienic water 💧";
                            break;


                        /// CAR WASH
                        case "car_wash":
                            title = "🚗 Ready for a Premium Wash?";
                            body = "Book your next professional car wash today ✨";
                            break;


                        /// AC CLEANING
                        case "ac_cleaning":
                            title = "❄️ AC Cleaning Reminder";
                            body = "Improve cooling & air quality with timely AC servicing.";
                            break;


                        /// SOLAR CLEANING
                        case "solar_cleaning":
                            title = "☀️ Boost solar efficiency";
                            body = "Dust buildup reduces performance. Schedule your solar cleaning today.";
                            break;


                        /// LAUNDRY
                        case "pick&drop_laundry":
                            title = "🧺 Laundry pickup reminder";
                            body = "Fresh clothes delivered to your doorstep with care.";
                            break;


                        /// DEFAULT
                        default:
                            title = "🔔 Service Reminder";
                            body = `Book your ${reminder.serviceName} service again.`;
                    }

                    await sendNotification(

                        reminder.userId,

                        title,

                        body,

                        "serviceReminder",

                        reminder.serviceId,

                        "service_details",

                    );

                    /// UPDATE REMINDER
                    const intervalDays = Number(reminder.intervalDays || 30);

                    const nextDate =
                        new Date(
                            reminder.nextReminderDate
                                .toDate()
                                .getTime() +
                            intervalDays *
                            24 *
                            60 *
                            60 *
                            1000,
                        );

                    await doc.ref.update({

                        notificationSent: false,

                        nextReminderDate:
                            admin.firestore.Timestamp.fromDate(
                                nextDate,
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

                } catch (e) {
                    console.error(e);
                }
            }

            return null;
        });