const express = require("express");
const router = express.Router();

const reviewController = require("../controllers/reviewController");
const { requireAdmin } = require("../middleware/auth");

// Admin moderation: DELETE /reviews/:reviewId   header x-admin-key
router.delete("/:reviewId", requireAdmin, reviewController.adminDeleteReview);

module.exports = router;
