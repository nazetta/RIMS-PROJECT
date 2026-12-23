const { onCall, HttpsError } = require("firebase-functions/v2/https");
const { initializeApp } = require("firebase-admin/app");
const { getAuth } = require("firebase-admin/auth");
const { getFirestore, FieldValue } = require("firebase-admin/firestore");

initializeApp();

const db = getFirestore();
const auth = getAuth();

/**
 * Creates a Production Crew Firebase Authentication user and matching
 * Firestore profile. Only an authenticated, active Management user may call it.
 *
 * The role is fixed server-side and is never accepted from the client.
 */
exports.createProductionCrew = onCall(
  {
    region: "asia-southeast1",
    enforceAppCheck: false, // Enable after App Check is configured in all clients.
  },
  async (request) => {
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "Please sign in first.");
    }

    const callerUid = request.auth.uid;
    const callerSnapshot = await db.collection("users").doc(callerUid).get();
    const caller = callerSnapshot.data();

    if (
      !callerSnapshot.exists ||
      caller.role !== "management" ||
      caller.isActive !== true
    ) {
      throw new HttpsError(
        "permission-denied",
        "Only active Management users can register Production Crew."
      );
    }

    const name = typeof request.data?.name === "string"
      ? request.data.name.trim()
      : "";
    const email = typeof request.data?.email === "string"
      ? request.data.email.trim().toLowerCase()
      : "";
    const password = typeof request.data?.password === "string"
      ? request.data.password
      : "";

    if (!name || name.length > 100) {
      throw new HttpsError("invalid-argument", "Enter a valid crew member name.");
    }
    if (!/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(email)) {
      throw new HttpsError("invalid-argument", "Enter a valid email address.");
    }
    if (password.length < 8) {
      throw new HttpsError(
        "invalid-argument",
        "Temporary password must contain at least 8 characters."
      );
    }

    let createdUser;
    try {
      createdUser = await auth.createUser({
        email,
        password,
        displayName: name,
        disabled: false,
      });
    } catch (error) {
      if (error.code === "auth/email-already-exists") {
        throw new HttpsError("already-exists", "Email already in use.");
      }
      if (error.code === "auth/invalid-email") {
        throw new HttpsError("invalid-argument", "Enter a valid email address.");
      }
      throw new HttpsError("internal", "Unable to create the crew account.");
    }

    try {
      await db.collection("users").doc(createdUser.uid).set({
        uid: createdUser.uid,
        name,
        email,
        role: "production_crew",
        isActive: true,
        createdAt: FieldValue.serverTimestamp(),
        createdBy: callerUid,
      });
    } catch (error) {
      // Avoid leaving an Auth account without its required role/profile document.
      await auth.deleteUser(createdUser.uid);
      throw new HttpsError(
        "internal",
        "The crew profile could not be saved. The new account was rolled back."
      );
    }

    return {
      uid: createdUser.uid,
      email,
      role: "production_crew",
    };
  }
);
