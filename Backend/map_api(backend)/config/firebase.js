const admin = require("firebase-admin");

// On Vercel: set FIREBASE_SERVICE_ACCOUNT env var to the full JSON of the service account key.
// Locally: falls back to the JSON key file in this folder (gitignored).
let serviceAccount;
try {
  if (process.env.FIREBASE_SERVICE_ACCOUNT) {
    serviceAccount = JSON.parse(process.env.FIREBASE_SERVICE_ACCOUNT);
  } else {
    serviceAccount = require("./hostel-finder-e4aef-firebase-adminsdk-fbsvc-76ead5cc1d.json");
  }
} catch (err) {
  const reason = process.env.FIREBASE_SERVICE_ACCOUNT
    ? "FIREBASE_SERVICE_ACCOUNT is not valid JSON"
    : "FIREBASE_SERVICE_ACCOUNT env var is not set";
  console.error("❌ Firebase init failed:", reason, "-", err.message);

  // Don't crash the whole server: every DB call fails with a clear message instead.
  const fail = () => {
    throw new Error(`Firebase not configured: ${reason}`);
  };
  module.exports = new Proxy({}, { get: () => () => new Proxy({}, { get: () => fail }) });
  return;
}

if (!admin.apps.length) {
  admin.initializeApp({
    credential: admin.credential.cert(serviceAccount),
  });
}

const db = admin.firestore();

console.log("🔥 Firebase connected to:", serviceAccount.project_id);

module.exports = db;
