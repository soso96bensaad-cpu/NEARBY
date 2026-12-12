const crypto = require("node:crypto");
const nodemailer = require("nodemailer");
const { initializeApp } = require("firebase-admin/app");
const { getAuth } = require("firebase-admin/auth");
const { getFirestore, Timestamp } = require("firebase-admin/firestore");
const { defineSecret } = require("firebase-functions/params");
const { HttpsError, onCall } = require("firebase-functions/v2/https");

initializeApp();

const SMTP_HOST = defineSecret("SMTP_HOST");
const SMTP_PORT = defineSecret("SMTP_PORT");
const SMTP_USER = defineSecret("SMTP_USER");
const SMTP_PASS = defineSecret("SMTP_PASS");
const SMTP_FROM = defineSecret("SMTP_FROM");
const OTP_HASH_SECRET = defineSecret("OTP_HASH_SECRET");

const REGION = "europe-west1";
const CODE_TTL_MS = 10 * 60 * 1000;
const RESEND_COOLDOWN_MS = 60 * 1000;
const MAX_ATTEMPTS = 5;

function normalizeEmail(value) {
  if (typeof value !== "string") {
    throw new HttpsError("invalid-argument", "Enter a valid email address.");
  }
  const email = value.trim().toLowerCase();
  if (email.length > 254 || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
    throw new HttpsError("invalid-argument", "Enter a valid email address.");
  }
  return email;
}

function codeHash(email, code, secret) {
  return crypto.createHmac("sha256", secret).update(email + ":" + code).digest("hex");
}

function safeEqual(a, b) {
  const left = Buffer.from(a, "hex");
  const right = Buffer.from(b, "hex");
  return left.length === right.length && crypto.timingSafeEqual(left, right);
}

function mailer() {
  const port = Number(SMTP_PORT.value() || 587);
  return nodemailer.createTransport({
    host: SMTP_HOST.value(),
    port,
    secure: port === 465,
    auth: { user: SMTP_USER.value(), pass: SMTP_PASS.value() },
  });
}

const secrets = [SMTP_HOST, SMTP_PORT, SMTP_USER, SMTP_PASS, SMTP_FROM, OTP_HASH_SECRET];

exports.sendEmailVerificationCode = onCall(
  { region: REGION, secrets, maxInstances: 10 },
  async (request) => {
    const email = normalizeEmail(request.data?.email);
    const purpose = request.data?.purpose;
    if (purpose !== "register" && purpose !== "login") {
      throw new HttpsError("invalid-argument", "Invalid verification purpose.");
    }

    const auth = getAuth();
    const isAnonymous = request.auth?.token?.firebase?.sign_in_provider === "anonymous";
    const currentUser = request.auth && isAnonymous
      ? await auth.getUser(request.auth.uid)
      : null;
    const guestUid = currentUser?.uid ?? null;

    let existingUser = null;
    try {
      existingUser = await auth.getUserByEmail(email);
    } catch (error) {
      if (error.code !== "auth/user-not-found") throw error;
    }

    if (purpose === "register" && existingUser && existingUser.uid !== guestUid) {
      throw new HttpsError("already-exists", "This email is already registered.");
    }
    if (purpose === "login" && !existingUser) {
      throw new HttpsError("not-found", "No account exists for this email.");
    }
    if (guestUid && existingUser && existingUser.uid !== guestUid) {
      throw new HttpsError("already-exists", "This email is already registered.");
    }

    const db = getFirestore();
    const key = crypto.createHash("sha256").update(email).digest("hex");
    const ref = db.collection("_emailVerificationCodes").doc(key);
    const old = await ref.get();
    const now = Date.now();
    if (old.exists && old.data().resendAfter?.toMillis() > now) {
      throw new HttpsError("resource-exhausted", "Please wait before requesting another code.");
    }

    const code = String(crypto.randomInt(0, 1000000)).padStart(6, "0");
    await ref.set({
      email,
      purpose,
      guestUid,
      codeHash: codeHash(email, code, OTP_HASH_SECRET.value()),
      expiresAt: Timestamp.fromMillis(now + CODE_TTL_MS),
      resendAfter: Timestamp.fromMillis(now + RESEND_COOLDOWN_MS),
      attempts: 0,
      createdAt: Timestamp.now(),
    });

    try {
      await mailer().sendMail({
        from: SMTP_FROM.value(),
        to: email,
        subject: "Votre code de vérification NEARBY",
        text: "Votre code NEARBY est : " + code + "\n\nCe code expire dans 10 minutes. Si vous n'avez pas demandé ce code, ignorez cet email.",
        html: "<div style=\"font-family:Arial,sans-serif;max-width:480px;margin:auto\"><h2>NEARBY</h2><p>Votre code de vérification :</p><div style=\"font-size:32px;font-weight:bold;letter-spacing:8px\">" + code + "</div><p>Ce code expire dans 10 minutes.</p><p>Si vous n'avez pas demandé ce code, ignorez cet email.</p></div>",
      });
    } catch (error) {
      await ref.delete();
      console.error("Email delivery failed:", error);
      throw new HttpsError("internal", "Could not send the verification email.");
    }

    return { sent: true, expiresInSeconds: CODE_TTL_MS / 1000 };
  }
);

exports.verifyEmailVerificationCode = onCall(
  { region: REGION, secrets: [OTP_HASH_SECRET], maxInstances: 10 },
  async (request) => {
    const email = normalizeEmail(request.data?.email);
    const code = request.data?.code;
    if (typeof code !== "string" || !/^\d{6}$/.test(code)) {
      throw new HttpsError("invalid-argument", "Enter the 6-digit code.");
    }

    const db = getFirestore();
    const key = crypto.createHash("sha256").update(email).digest("hex");
    const ref = db.collection("_emailVerificationCodes").doc(key);
    const verification = await db.runTransaction(async (tx) => {
      const snap = await tx.get(ref);
      if (!snap.exists) return { status: "missing" };
      const data = snap.data();
      if (data.expiresAt.toMillis() < Date.now()) {
        tx.delete(ref);
        return { status: "expired" };
      }
      if (data.attempts >= MAX_ATTEMPTS) {
        tx.delete(ref);
        return { status: "locked" };
      }
      const expected = codeHash(email, code, OTP_HASH_SECRET.value());
      if (!safeEqual(data.codeHash, expected)) {
        const attempts = data.attempts + 1;
        if (attempts >= MAX_ATTEMPTS) {
          tx.delete(ref);
          return { status: "locked" };
        }
        tx.update(ref, { attempts });
        return { status: "incorrect" };
      }
      tx.delete(ref);
      return { status: "verified", data };
    });

    if (verification.status === "missing") {
      throw new HttpsError("not-found", "The code is invalid or expired.");
    }
    if (verification.status === "expired") {
      throw new HttpsError("deadline-exceeded", "The code has expired. Request a new one.");
    }
    if (verification.status === "locked") {
      throw new HttpsError("resource-exhausted", "Too many attempts. Request a new code.");
    }
    if (verification.status === "incorrect") {
      throw new HttpsError("permission-denied", "The verification code is incorrect.");
    }
    const result = verification.data;

    const auth = getAuth();
    let user;
    if (result.purpose === "register") {
      if (result.guestUid) {
        if (!request.auth || request.auth.uid !== result.guestUid
            || request.auth.token.firebase?.sign_in_provider !== "anonymous") {
          throw new HttpsError("unauthenticated", "The guest session has changed. Please try again.");
        }
        user = await auth.updateUser(result.guestUid, { email, emailVerified: true });
      } else {
        user = await auth.createUser({ email, emailVerified: true });
      }
    } else {
      user = await auth.getUserByEmail(email);
      if (!user.emailVerified) user = await auth.updateUser(user.uid, { emailVerified: true });
    }

    const customToken = await auth.createCustomToken(user.uid);
    return { customToken, uid: user.uid, email: user.email };
  }
);
