const crypto = require("crypto");
const admin = require("firebase-admin");
require("../config/firebase"); // make sure Firebase is initialized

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
  }   } catch (err) {
    console.error("verifyIdToken failed:", err.message);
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
  next();
}

// Provider login OR admin key
async function requireProviderOrAdmin(req, res, next) {
  req.isAdmin = isAdminRequest(req);
  req.user = await getProvider(req);
  if (!req.user && !req.isAdmin) {
    return res.status(401).json({ success: false, message: "Please log in again" });
  }
  next();
}

module.exports = { optionalAuth, requireAdmin, requireProvider, requireProviderOrAdmin };
