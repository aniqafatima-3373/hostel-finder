const db = require("../config/firebase");

const usersRef = db.collection("users");
const codesRef = db.collection("verificationCodes");

const VERIFIED_WINDOW_MS = 30 * 60 * 1000; // register within 30 min of verifying email

// ======================================================
// REGISTER STUDENT
// POST /student/register   { name }
// Header: Authorization: Bearer <Firebase ID token>
// Flow in app: send-code -> verify-code -> create Firebase account -> register
// ======================================================
exports.register = async (req, res) => {
  try {
    const name = String((req.body && req.body.name) || "").trim();

    if (name.length < 2 || name.length > 50) {
      return res.status(400).json({
        success: false,
        message: "Name must be 2-50 characters",
      });
    }

    const userRef = usersRef.doc(req.user.uid);
    const existing = await userRef.get();

    if (existing.exists) {
      return res.status(200).json({
        success: true,
        user: publicUser(existing.data()),
      });
    }

    // Email must have been verified with the 4-digit code
    const codeDoc = await codesRef.doc(req.user.email).get();
    const verifiedAt = codeDoc.exists ? codeDoc.data().verifiedAt : null;

    if (!verifiedAt || Date.now() - verifiedAt > VERIFIED_WINDOW_MS) {
      return res.status(403).json({
        success: false,
        message: "Please verify your email first",
      });
    }

    // Provider accounts (that already own hostels) can't become students
    const owned = await db
      .collection("hostels")
      .where("email", "==", req.user.email)
      .limit(1)
      .get();

    if (!owned.empty) {
      return res.status(409).json({
        success: false,
        message: "This email is already used by a provider account",
      });
    }

    const user = {
      role: "student",
      name,
      email: req.user.email,
      createdAt: new Date(),
    };

    await userRef.set(user);
    await codesRef.doc(req.user.email).delete();

    return res.status(201).json({
      success: true,
      user: publicUser(user),
    });
  } catch (err) {
    console.error("Student register error:", err);
    return res.status(500).json({ success: false, message: "Registration failed" });
  }
};

// ======================================================
// CURRENT STUDENT
// GET /student/me
// ======================================================
exports.me = async (req, res) => {
  try {
    const doc = await usersRef.doc(req.user.uid).get();

    if (!doc.exists || doc.data().role !== "student") {
      return res.status(404).json({
        success: false,
        message: "Not a student account",
      });
    }

    return res.status(200).json({
      success: true,
      user: publicUser(doc.data()),
    });
  } catch (err) {
    console.error("Student me error:", err);
    return res.status(500).json({ success: false, message: "Could not load account" });
  }
};

function publicUser(u) {
  return { role: u.role, name: u.name, email: u.email };
}
