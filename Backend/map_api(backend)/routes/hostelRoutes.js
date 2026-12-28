const express = require("express");

const router = express.Router();

const ratingController =
  require("../controllers/ratingController");

const hostelController =
  require("../controllers/hostelController");

const reviewController =
  require("../controllers/reviewController");

const {
  optionalAuth,
  requireAdmin,
  requireProvider,
  requireProviderOrAdmin,
  requireStudent
} = require("../middleware/auth");

// Provider routes: header  Authorization: Bearer <Firebase ID token>
// Admin routes:    header  x-admin-key: <ADMIN_API_KEY>


// ======================================================
// ADD HOSTEL
// POST /hostels/
// ======================================================
router.post(
  "/",
  requireProvider,
  hostelController.addHostel
);


// ======================================================
// GET APPROVED HOSTELS
// GET /hostels/
// ======================================================
router.get(
  "/",
  hostelController.getHostels
);


// ======================================================
// GET MY HOSTELS
// GET /hostels/my/list  (logged-in provider)
// ======================================================
router.get(
  "/my/list",
  requireProvider,
  hostelController.getMyHostels
);


// ======================================================
// GET PENDING HOSTELS
// GET /hostels/pending/list
// ======================================================
router.get(
  "/pending/list",
  requireAdmin,
  hostelController.getPendingHostels
);


// ======================================================
// APPROVE HOSTEL
// PATCH /hostels/approve/:id
// ======================================================
router.patch(
  "/approve/:id",
  requireAdmin,
  hostelController.approveHostel
);


// ======================================================
// APPROVE EDIT REQUEST
// PATCH /hostels/approve-edit/:id
// ======================================================
router.patch(
  "/approve-edit/:id",
  requireAdmin,
  hostelController.approveHostelEdit
);


// ======================================================
// FILL MISSING ADDRESSES (admin)
// POST /hostels/addresses/backfill
// ======================================================
router.post(
  "/addresses/backfill",
  requireAdmin,
  hostelController.backfillAddresses
);


// ======================================================
// GET SINGLE HOSTEL
// GET /hostels/:id
// ======================================================
router.get(
  "/:id",
  optionalAuth,
  hostelController.getHostelById
);


// ======================================================
// UPDATE HOSTEL
// PUT /hostels/:id
// ======================================================
router.put(
  "/:id",
  requireProvider,
  hostelController.updateHostel
);


// ======================================================
// DELETE HOSTEL
// DELETE /hostels/:id
// ======================================================
router.delete(
  "/:id",
  requireProviderOrAdmin,
  hostelController.deleteHostel
);


// ======================================================
// STAR RATING (no login)
// POST /hostels/:id/rate   body: { "rating": 1-5, "deviceId": "..." }
// One rating per device: rating again replaces the earlier one.
// ======================================================
router.post("/:id/rate", ratingController.rateHostel);


// ======================================================
// REVIEWS
// GET    /hostels/:id/reviews        (public)
// POST   /hostels/:id/reviews        (student login)
// DELETE /hostels/:id/reviews/mine   (student login)
// ======================================================
router.get(
  "/:id/reviews",
  optionalAuth,
  reviewController.getReviews
);

router.post(
  "/:id/reviews",
  requireStudent,
  reviewController.addReview
);

router.delete(
  "/:id/reviews/mine",
  requireStudent,
  reviewController.deleteMyReview
);


module.exports = router;