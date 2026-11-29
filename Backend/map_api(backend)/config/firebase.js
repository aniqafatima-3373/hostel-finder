const admin = require("firebase-admin");

// On Vercel: set FIREBASE_SERVICE_ACCOUNT env var to the full JSON of the service account key.
// Locally: falls back to the JSON key file in this folder (gitignored).
let serviceAccount;
if (process.env.FIREBASE_SERVICE_ACCOUNT) {
  serviceAccount = JSON.parse(process.env.FIREBASE_SERVICE_ACCOUNT);
} else {
  serviceAccount = require("./hostel-finder-e4aef-firebase-adminsdk-fbsvc-76ead5cc1d.json");
}

if (!admin.apps.length) {
  admin.initializeApp({
    credential: admin.credential.cert(serviceAccount),
  });
}

const db = admin.firestore();

console.log("🔥 Firebase connected to:", serviceAccount.project_id);

module.exports = db;
