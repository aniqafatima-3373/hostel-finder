const crypto = require("crypto");
const admin = require("firebase-admin");
const db = require("../config/firebase"); // also makes sure Firebase is initialized

// ------------------------------------------------------
// Admin: header  x-admin-key: <ADMIN_API_KEY>
// ------------------------------------------------------
function isAdminRequest(req) {
  const expected = process.env.ADMIN_API_KEY;
  const given = req.get("x-admin-key");
  if (!expected || !given) return false;
  const a = Buffer.from(given);
  const b = Buffer.from(expected);
  return a.length === b.length && crypto.timingSafeEqual(a, b);
}

// ------------------------------------------------------
// Provider: header  Authorization: Bearer <Firebase ID token>
// ------------------------------------------------------
async function getProvider(req) {
  const header = req.get("authorization") || "";
  if (!header.startsWith("Bearer ")) return null;
  try {
    const decoded = await admin.auth().verifyIdToken(header.slice(7));
    if (!decoded.email) return null;
    return { uid: decoded.uid, email: decoded.email.toLowerCase() };
  } catch (err) {
    return null;
  }
}

// Role from users/{uid} ("student"). Providers have no users doc.
async function getRole(uid) {
  try {
    const doc = await db.collection("users").doc(uid).get();
    return doc.exists ? doc.data().role || null : null;
  } catch (err) {
    return null;
  }
}

// Sets req.isAdmin and req.user (if any). Never rejects.
async function optionalAuth(req, res, next) {
  req.isAdmin = isAdminRequest(req);
  req.user = await getProvider(req);
  next();
}

function requireAdmin(req, res, next) {
  if (isAdminRequest(req)) {
    req.isAdmin = true;
    return next();
  }
  return res.status(401).json({ success: false, message: "Admin key required" });
}

async function requireProvider(req, res, next) {
  req.isAdmin = isAdminRequest(req);
  req.user = await getProvider(req);
  if (!req.user) {
    return res.status(401).json({ success: false, message: "Please log in again" });
  }
  if ((await getRole(req.user.uid)) === "student") {
    return res.status(403).json({ success: false, message: "Student accounts can't manage hostels" });
  }
  next();
}

// Any logged-in Firebase user (used for student registration)
async function requireLogin(req, res, next) {
  req.user = await getProvider(req);
  if (!req.user) {
    return res.status(401).json({ success: false, message: "Please log in again" });
  }
  next();
}

// Logged-in student (users/{uid}.role === "student")
async function requireStudent(req, res, next) {
  req.user = await getProvider(req);
  if (!req.user) {
    return res.status(401).json({ success: false, message: "Please log in as a student to continue" });
  }
  const doc = await db.collection("users").doc(req.user.uid).get().catch(() => null);
  if (!doc || !doc.exists || doc.data().role !== "student") {
    return res.status(403).json({ success: false, message: "Only student accounts can do this" });
  }
  req.student = doc.data();
  next();
}

// Provider login OR admin key
async function requireProviderOrAdmin(req, res, next) {
  req.isAdmin = isAdminRequest(req);
  req.user = await getProvider(req);
  if (!req.user && !req.isAdmin) {
    return res.status(401).json({ success: false, message: "Please log in again" });
  }
  if (!req.isAdmin && (await getRole(req.user.uid)) === "student") {
    return res.status(403).json({ success: false, message: "Student accounts can't manage hostels" });
  }
  next();
}

module.exports = {
  optionalAuth,
  requireAdmin,
  requireProvider,
  requireProviderOrAdmin,
  requireLogin,
  requireStudent,
};
