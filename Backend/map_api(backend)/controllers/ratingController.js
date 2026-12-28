const crypto = require("crypto");
const db = require("../config/firebase");

// ======================================================
// RATE A HOSTEL (no login)
//
// The app sends a random ID that it creates once per install. The rating is
// stored under a hash of that ID, so each device counts once per hostel.
//
// Fields kept on the hostel document:
//   rating       -> average, one decimal place
//   ratingSum    -> total of all stars
//   ratingVotes  -> number of ratings
// ======================================================
exports.rateHostel = async (req, res) => {
  try {
    const { rating, deviceId } = req.body || {};
    const stars = Number(rating);

    if (!Number.isInteger(stars) || stars < 1 || stars > 5) {
      return res.status(400).json({ success: false, message: "Rating must be 1 to 5" });
    }

    if (typeof deviceId !== "string" || !/^[A-Za-z0-9-]{16,64}$/.test(deviceId)) {
      return res.status(400).json({
        success: false,
        message: "Please update the app to rate hostels",
      });
    }

    const hostelRef = db.collection("hostels").doc(req.params.id);
    const voteRef = hostelRef
      .collection("ratings")
      .doc(crypto.createHash("sha256").update(deviceId).digest("hex"));

    const result = await db.runTransaction(async (t) => {
      const hostel = await t.get(hostelRef);
      if (!hostel.exists || hostel.data().status !== "approved") return null;

      const vote = await t.get(voteRef);
      const h = hostel.data();

      const ratingVotes = (Number(h.ratingVotes) || 0) + (vote.exists ? 0 : 1);
      const ratingSum =
        (Number(h.ratingSum) || 0) + stars - (vote.exists ? vote.data().rating : 0);
      const average = Math.round((ratingSum / ratingVotes) * 10) / 10;

      t.set(voteRef, { rating: stars, updatedAt: new Date() });
      t.update(hostelRef, { ratingVotes, ratingSum, rating: average });

      return { rating: average, ratingVotes, updated: vote.exists };
    });

    if (!result) {
      return res.status(404).json({ success: false, message: "Hostel not found" });
    }

    return res.json({ success: true, ...result });
  } catch (err) {
    console.error("Rate error:", err);
    return res.status(500).json({ success: false, message: "Could not save rating" });
  }
};
