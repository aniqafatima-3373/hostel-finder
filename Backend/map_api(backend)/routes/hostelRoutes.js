const express = require("express");

const router = express.Router();

const db = require("../config/firebase");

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
// QUICK STAR RATING (no login)
// POST /hostels/:id/rate   body: { "rating": 1-5 }
//
// Fields written on the hostel document:
//   rating       -> average (e.g. 4.3)   <- app shows stars from this
//   ratingSum    -> total of all stars
//   ratingVotes  -> number of quick ratings
// ======================================================
router.post("/:id/rate", async (req, res) => {
  try {
    const stars = Number(req.body.rating);

    if (!Number.isInteger(stars) || stars < 1 || stars > 5) {
      return res
        .status(400)
        .json({ success: false, message: "Rating must be 1 to 5" });
    }

    const ref = db.collection("hostels").doc(req.params.id);

    const result = await db.runTransaction(async (t) => {
      const snap = await t.get(ref);

      if (!snap.exists) return null;

      const d = snap.data();

      const votes = (Number(d.ratingVotes) || 0) + 1;
      const sum = (Number(d.ratingSum) || 0) + stars;
      const avg = Math.round((sum / votes) * 10) / 10;

      t.update(ref, {
        ratingVotes: votes,
        ratingSum: sum,
        rating: avg,
      });

      return { rating: avg, ratingVotes: votes };
    });

    if (!result) {
      return res
        .status(404)
        .json({ success: false, message: "Hostel not found" });
    }

    res.json({ success: true, ...result });
  } catch (err) {
    console.error("Rate error:", err);
    res
      .status(500)
      .json({ success: false, message: "Could not save rating" });
  }
});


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