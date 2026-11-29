const express = require("express");

const router = express.Router();

const hostelController =
  require("../controllers/hostelController");

const {
  optionalAuth,
  requireAdmin,
  requireProvider,
  requireProviderOrAdmin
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


module.exports = router;