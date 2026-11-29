const express = require("express");
const router = express.Router();

const studentController = require("../controllers/studentController");
const { requireLogin } = require("../middleware/auth");

// Header: Authorization: Bearer <Firebase ID token>
router.post("/register", requireLogin, studentController.register);
router.get("/me", requireLogin, studentController.me);

module.exports = router;
