const db = require("../config/firebase");

const hostelsRef = db.collection("hostels");
const reviewsRef = db.collection("reviews");

// One review per student per hostel: doc id = <hostelId>_<uid>
const reviewId = (hostelId, uid) => `${hostelId}_${uid}`;

// Recalculate hostels/{id}.ratingAvg and ratingCount
async function recomputeRating(hostelId) {
  const snap = await reviewsRef.where("hostelId", "==", hostelId).get();
  const ratings = snap.docs.map((d) => Number(d.data().rating) || 0);
  const count = ratings.length;
  const avg = count ? Math.round((ratings.reduce((a, b) => a + b, 0) / count) * 10) / 10 : 0;

  const hostelRef = hostelsRef.doc(hostelId);
  if ((await hostelRef.get()).exists) {
    await hostelRef.update({ ratingAvg: avg, ratingCount: count });
  }
  return { ratingAvg: avg, ratingCount: count };
}

const toDate = (v) => (v && typeof v.toDate === "function" ? v.toDate() : v);

// ======================================================
// GET REVIEWS (public)
// GET /hostels/:id/reviews
// ======================================================
exports.getReviews = async (req, res) => {
  try {
    const hostel = await hostelsRef.doc(req.params.id).get();

    if (!hostel.exists || (hostel.data().status !== "approved" && !req.isAdmin)) {
      return res.status(404).json({ success: false, message: "Hostel not found" });
    }

    const snap = await reviewsRef.where("hostelId", "==", req.params.id).get();

    const reviews = snap.docs
      .map((d) => {
        const r = d.data();
        return {
          id: d.id,
          studentName: r.studentName,
          rating: r.rating,
          comment: r.comment,
          createdAt: toDate(r.createdAt),
          updatedAt: toDate(r.updatedAt),
          mine: !!(req.user && r.uid === req.user.uid),
        };
      })
      .sort((a, b) => new Date(b.createdAt) - new Date(a.createdAt));

    const h = hostel.data();

    return res.status(200).json({
      success: true,
      ratingAvg: h.ratingAvg || 0,
      ratingCount: h.ratingCount || 0,
      reviews,
    });
  } catch (err) {
    console.error("Get reviews error:", err);
    return res.status(500).json({ success: false, message: "Could not load reviews" });
  }
};

// ======================================================
// ADD / UPDATE MY REVIEW (students only)
// POST /hostels/:id/reviews   { rating: 1-5, comment }
// ======================================================
exports.addReview = async (req, res) => {
  try {
    const rating = Number(req.body && req.body.rating);
    const comment = String((req.body && req.body.comment) || "").trim();

    if (!Number.isInteger(rating) || rating < 1 || rating > 5) {
      return res.status(400).json({ success: false, message: "Rating must be 1 to 5 stars" });
    }

    if (comment.length > 500) {
      return res.status(400).json({ success: false, message: "Review must be under 500 characters" });
    }

    const hostel = await hostelsRef.doc(req.params.id).get();

    if (!hostel.exists || hostel.data().status !== "approved") {
      return res.status(404).json({ success: false, message: "Hostel not found" });
    }

    const ref = reviewsRef.doc(reviewId(req.params.id, req.user.uid));
    const existing = await ref.get();

    await ref.set({
      hostelId: req.params.id,
      uid: req.user.uid,
      studentName: req.student.name || "Student",
      rating,
      comment,
      createdAt: existing.exists ? existing.data().createdAt : new Date(),
      updatedAt: new Date(),
    });

    const stats = await recomputeRating(req.params.id);

    return res.status(existing.exists ? 200 : 201).json({
      success: true,
      message: existing.exists ? "Review updated" : "Review added",
      ...stats,
    });
  } catch (err) {
    console.error("Add review error:", err);
    return res.status(500).json({ success: false, message: "Could not save review" });
  }
};

// ======================================================
// DELETE MY REVIEW (students only)
// DELETE /hostels/:id/reviews/mine
// ======================================================
exports.deleteMyReview = async (req, res) => {
  try {
    const ref = reviewsRef.doc(reviewId(req.params.id, req.user.uid));

    if (!(await ref.get()).exists) {
      return res.status(404).json({ success: false, message: "Review not found" });
    }

    await ref.delete();
    const stats = await recomputeRating(req.params.id);

    return res.status(200).json({ success: true, message: "Review deleted", ...stats });
  } catch (err) {
    console.error("Delete review error:", err);
    return res.status(500).json({ success: false, message: "Could not delete review" });
  }
};

// ======================================================
// DELETE ANY REVIEW (admin moderation)
// DELETE /reviews/:reviewId   header x-admin-key
// ======================================================
exports.adminDeleteReview = async (req, res) => {
  try {
    const ref = reviewsRef.doc(req.params.reviewId);
    const doc = await ref.get();

    if (!doc.exists) {
      return res.status(404).json({ success: false, message: "Review not found" });
    }

    const { hostelId } = doc.data();
    await ref.delete();
    await recomputeRating(hostelId);

    return res.status(200).json({ success: true, message: "Review deleted" });
  } catch (err) {
    console.error("Admin delete review error:", err);
    return res.status(500).json({ success: false, message: "Could not delete review" });
  }
};

exports.recomputeRating = recomputeRating;
