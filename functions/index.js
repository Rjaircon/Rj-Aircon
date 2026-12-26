const { onCall, HttpsError } = require("firebase-functions/v2/https");
const { defineSecret } = require("firebase-functions/params");
const { initializeApp } = require("firebase-admin/app");
const { getAuth } = require("firebase-admin/auth");
const { getFirestore, Timestamp } = require("firebase-admin/firestore");
const nodemailer = require("nodemailer");
const crypto = require("crypto");

initializeApp();

const MAIL_USER = defineSecret("MAIL_USER");
const MAIL_APP_PASSWORD = defineSecret("MAIL_APP_PASSWORD");
const OTP_HMAC_SECRET = defineSecret("OTP_HMAC_SECRET");

const ADMIN_EMAIL = "rjaircon.knr@gmail.com";
const OTP_COLLECTION = "adminEmailOtps";
const OTP_TTL_MS = 5 * 60 * 1000;
const RESEND_WAIT_MS = 60 * 1000;

function otpHash(code) {
  return crypto.createHmac("sha256", OTP_HMAC_SECRET.value())
    .update(ADMIN_EMAIL + ":" + code).digest("hex");
}

exports.sendAdminEmailOtp = onCall(
  { region: "asia-south1", secrets: [MAIL_USER, MAIL_APP_PASSWORD, OTP_HMAC_SECRET] },
  async (request) => {
    const email = String(request.data?.email || "").trim().toLowerCase();
    if (email !== ADMIN_EMAIL) {
      throw new HttpsError("permission-denied", "This email is not authorized.");
    }

    const db = getFirestore();
    const ref = db.collection(OTP_COLLECTION).doc(ADMIN_EMAIL);
    const now = Date.now();
    const current = await ref.get();
    const lastSentAt = current.exists ? current.get("lastSentAt")?.toMillis() || 0 : 0;
    if (now - lastSentAt < RESEND_WAIT_MS) {
      throw new HttpsError("resource-exhausted", "Please wait one minute before requesting another OTP.");
    }

    const code = crypto.randomInt(100000, 1000000).toString();
    const expiresAt = Timestamp.fromMillis(now + OTP_TTL_MS);
    await ref.set({
      codeHash: otpHash(code),
      expiresAt,
      lastSentAt: Timestamp.fromMillis(now),
      attempts: 0,
    });

    const transporter = nodemailer.createTransport({
      service: "gmail",
      auth: { user: MAIL_USER.value(), pass: MAIL_APP_PASSWORD.value() },
    });

    try {
      await transporter.sendMail({
        from: '"RJ AIRCON" <' + MAIL_USER.value() + '>',
        to: ADMIN_EMAIL,
        subject: "RJ AIRCON Login OTP",
        text: "Your RJ AIRCON login OTP is " + code + ". It expires in 5 minutes. Do not share this code.",
        html: "<p>Your RJ AIRCON login OTP is <strong style=\"font-size:24px\">" + code +
          "</strong>.</p><p>This code expires in 5 minutes. Do not share it.</p>",
      });
    } catch (error) {
      await ref.delete();
      console.error("Email delivery failed:", error);
      throw new HttpsError("internal", "Could not send the email OTP. Check the configured Gmail sender.");
    }

    return { sent: true, expiresInSeconds: 300 };
  }
);

exports.verifyAdminEmailOtp = onCall(
  { region: "asia-south1", secrets: [OTP_HMAC_SECRET] },
  async (request) => {
    const email = String(request.data?.email || "").trim().toLowerCase();
    const code = String(request.data?.code || "").trim();
    if (email !== ADMIN_EMAIL || !/^\d{6}$/.test(code)) {
      throw new HttpsError("invalid-argument", "Enter the valid 6-digit OTP.");
    }

    const db = getFirestore();
    const ref = db.collection(OTP_COLLECTION).doc(ADMIN_EMAIL);
    const token = await db.runTransaction(async (tx) => {
      const snap = await tx.get(ref);
      if (!snap.exists) throw new HttpsError("not-found", "Request a new OTP first.");
      const data = snap.data();
      if (data.expiresAt.toMillis() < Date.now()) {
        tx.delete(ref);
        return "expired";
      }
      if ((data.attempts || 0) >= 5) {
        tx.delete(ref);
        return "locked";
      }
      const expected = Buffer.from(data.codeHash, "hex");
      const actual = Buffer.from(otpHash(code), "hex");
      if (expected.length !== actual.length || !crypto.timingSafeEqual(expected, actual)) {
        tx.update(ref, { attempts: (data.attempts || 0) + 1 });
        return "incorrect";
      }
      tx.delete(ref);
      return "verified";
    });

    if (token === "expired") throw new HttpsError("deadline-exceeded", "OTP expired. Request a new one.");
    if (token === "locked") throw new HttpsError("permission-denied", "Too many incorrect attempts. Request a new OTP.");
    if (token === "incorrect") throw new HttpsError("permission-denied", "Incorrect OTP.");
    if (token !== "verified") throw new HttpsError("internal", "OTP verification failed.");
    const user = await getAuth().getUserByEmail(ADMIN_EMAIL).catch(async (error) => {
      if (error.code === "auth/user-not-found") return getAuth().createUser({ email: ADMIN_EMAIL, emailVerified: true });
      throw error;
    });
    if (!user.emailVerified) await getAuth().updateUser(user.uid, { emailVerified: true });
    return { customToken: await getAuth().createCustomToken(user.uid) };
  }
);
