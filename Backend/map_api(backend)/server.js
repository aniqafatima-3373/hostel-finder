require("dotenv").config();

const express = require("express");
const cors = require("cors");
const hostelRoutes = require("./routes/hostelRoutes");
const providerRoutes = require("./routes/providerRoutes");
const uploadRoutes = require("./routes/uploadRoutes");
const studentRoutes = require("./routes/studentRoutes");
const reviewRoutes = require("./routes/reviewRoutes");

const app = express();

app.use(cors({
  origin: "*"
}));

app.use(express.json());

// ======================================================
// HOSTEL ROUTES
// ======================================================

app.use("/hostels", hostelRoutes);

app.use("/upload", uploadRoutes);
// ======================================================
// PROVIDER ROUTES
// ======================================================

app.use("/provider", providerRoutes);

// ======================================================
// STUDENT + REVIEW ROUTES
// ======================================================

app.use("/student", studentRoutes);

app.use("/reviews", reviewRoutes);

// ======================================================
// HOME
// ======================================================

app.get("/", (req, res) => {
  res.send("Backend is running 🚀");
});

// ======================================================
// HEALTH: shows which env vars are missing (values never shown)
// ======================================================

app.get("/health", (req, res) => {
  const required = [
    "FIREBASE_SERVICE_ACCOUNT",
    "CLOUDINARY_CLOUD_NAME",
    "CLOUDINARY_API_KEY",
    "CLOUDINARY_API_SECRET",
    "EMAIL_USER",
    "EMAIL_PASSWORD",
    "ADMIN_API_KEY",
  ];
  const missing = required.filter((k) => !process.env[k]);
  let firebaseJsonValid = false;
  try {
    firebaseJsonValid = !!JSON.parse(process.env.FIREBASE_SERVICE_ACCOUNT || "null");
  } catch (e) {}
  res.json({ ok: missing.length === 0 && firebaseJsonValid, missing, firebaseJsonValid });
});

// ======================================================
// START SERVER
// ======================================================

if (process.env.NODE_ENV !== "production") {
  app.listen(5000, "0.0.0.0", () => {
    console.log("Server running on port 5000");
  });
}

module.exports = app;