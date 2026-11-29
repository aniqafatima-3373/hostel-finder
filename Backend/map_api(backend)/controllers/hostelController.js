const db = require("../config/firebase");
const validateHostel = require("../utils/validateHostel");
const { reverseGeocode } = require("../utils/geocode");

const hostelsRef = db.collection("hostels");


// ======================================================
// 🔥 ADD HOSTEL
// POST /hostels/
// ======================================================
exports.addHostel = async (req, res) => {
  try {
    const { data, errors } = validateHostel(req.body || {});

    if (errors.length) {
      return res.status(400).json({
        success: false,
        message: errors[0],
        errors
      });
    }

    // Readable address from coordinates (null if lookup fails;
    // admin panel fills it in later)
    const geo = await reverseGeocode(data.latitude, data.longitude);

    const newHostel = {
      ...data,

      address: geo ? geo.address : null,
      addressFull: geo ? geo.addressFull : null,

      ratingAvg: 0,
      ratingCount: 0,

      // Owner = logged-in provider (never trust email from body)
      email: req.user.email,

      // New hostel requires admin approval
      status: "pending",

      // No edit request initially
      pendingUpdate: null,

      createdAt: new Date()
    };

    const result = await hostelsRef.add(newHostel);

    res.status(201).json({
      success: true,
      id: result.id,
      message: "Hostel added successfully"
    });

  } catch (err) {
    console.error("Add hostel error:", err);

    res.status(500).json({
      success: false,
      error: err.message
    });
  }
};


// ======================================================
// 🔥 GET APPROVED HOSTELS
// GET /hostels/
// ======================================================
exports.getHostels = async (req, res) => {
  try {
    const snapshot = await hostelsRef
      .where("status", "==", "approved")
      .get();

    const data = snapshot.docs.map((doc) => ({
      id: doc.id,
      ...doc.data()
    }));

    res.status(200).json(data);

  } catch (err) {
    console.error("Get hostels error:", err);

    res.status(500).json({
      success: false,
      error: err.message
    });
  }
};


// ======================================================
// 🔥 GET MY HOSTELS
// GET /hostels/my/list?email=provider@gmail.com
// ======================================================
exports.getMyHostels = async (req, res) => {
  try {

    // Only the logged-in provider's own hostels
    const snapshot = await hostelsRef
      .where("email", "==", req.user.email)
      .get();

    const data = snapshot.docs.map((doc) => ({
      id: doc.id,
      ...doc.data()
    }));

    res.status(200).json(data);

  } catch (err) {
    console.error("Get my hostels error:", err);

    res.status(500).json({
      success: false,
      error: err.message
    });
  }
};


// ======================================================
// 🔥 GET PENDING HOSTELS
// GET /hostels/pending/list
// ======================================================
exports.getPendingHostels = async (req, res) => {
  try {

    const snapshot = await hostelsRef
      .where("status", "==", "pending")
      .get();

    const data = snapshot.docs.map((doc) => ({
      id: doc.id,
      ...doc.data()
    }));

    res.status(200).json(data);

  } catch (err) {
    console.error("Get pending hostels error:", err);

    res.status(500).json({
      success: false,
      error: err.message
    });
  }
};


// ======================================================
// 🔥 GET SINGLE HOSTEL
// GET /hostels/:id
// ======================================================
exports.getHostelById = async (req, res) => {
  try {

    const id = req.params.id;

    const doc = await hostelsRef
      .doc(id)
      .get();

    if (!doc.exists || !canView(req, doc.data())) {
      return res.status(404).json({
        success: false,
        message: "Hostel not found"
      });
    }

    res.status(200).json({
      id: doc.id,
      ...doc.data()
    });

  } catch (err) {
    console.error("Get hostel error:", err);

    res.status(500).json({
      success: false,
      error: err.message
    });
  }
};


// ======================================================
// 🔥 DELETE HOSTEL
// DELETE /hostels/:id
// ======================================================
exports.deleteHostel = async (req, res) => {
  try {

    const id = req.params.id;

    const docRef = hostelsRef.doc(id);

    const doc = await docRef.get();

    if (!doc.exists) {
      return res.status(404).json({
        success: false,
        message: "Hostel not found"
      });
    }

    if (!req.isAdmin && !isOwner(req, doc.data())) {
      return res.status(403).json({
        success: false,
        message: "You can only delete your own hostels"
      });
    }

    await docRef.delete();

    res.status(200).json({
      success: true,
      message: "Hostel deleted successfully"
    });

  } catch (err) {
    console.error("Delete hostel error:", err);

    res.status(500).json({
      success: false,
      error: err.message
    });
  }
};


// ======================================================
// 🔥 APPROVE NEW HOSTEL
// PATCH /hostels/approve/:id
// ======================================================
exports.approveHostel = async (req, res) => {
  try {

    const id = req.params.id;

    const docRef = hostelsRef.doc(id);

    const doc = await docRef.get();

    if (!doc.exists) {
      return res.status(404).json({
        success: false,
        message: "Hostel not found"
      });
    }

    await docRef.update({
      status: "approved"
    });

    res.status(200).json({
      success: true,
      message: "Hostel approved successfully"
    });

  } catch (err) {
    console.error("Approve hostel error:", err);

    res.status(500).json({
      success: false,
      error: err.message
    });
  }
};


// ======================================================
// 🔥 UPDATE HOSTEL
// PUT /hostels/:id
//
// Provider sends:
// {
//   "pendingUpdate": {
//      ...
//   }
// }
// ======================================================
exports.updateHostel = async (req, res) => {
  try {

    const id = req.params.id;

    const docRef = hostelsRef.doc(id);

    const doc = await docRef.get();

    if (!doc.exists) {
      return res.status(404).json({
        success: false,
        message: "Hostel not found"
      });
    }

    if (!isOwner(req, doc.data())) {
      return res.status(403).json({
        success: false,
        message: "You can only edit your own hostels"
      });
    }

    const { data: pendingUpdate, errors } = validateHostel(
      (req.body && req.body.pendingUpdate) || {},
      { partial: true }
    );

    if (errors.length) {
      return res.status(400).json({
        success: false,
        message: errors[0],
        errors
      });
    }

    if (Object.keys(pendingUpdate).length === 0) {
      return res.status(400).json({
        success: false,
        message: "No changes provided"
      });
    }

    // Location changed -> look up the new address
    if (
      pendingUpdate.latitude !== undefined ||
      pendingUpdate.longitude !== undefined
    ) {
      const current = doc.data();
      const geo = await reverseGeocode(
        pendingUpdate.latitude ?? current.latitude,
        pendingUpdate.longitude ?? current.longitude
      );
      pendingUpdate.address = geo ? geo.address : null;
      pendingUpdate.addressFull = geo ? geo.addressFull : null;
    }

    await docRef.update({
      pendingUpdate: pendingUpdate,

      status: "update_pending"
    });

    res.status(200).json({
      success: true,
      message: "Update request sent for admin approval"
    });

  } catch (err) {
    console.error("Update hostel error:", err);

    res.status(500).json({
      success: false,
      error: err.message
    });
  }
};


// ======================================================
// 🔥 APPROVE EDIT REQUEST
// PATCH /hostels/approve-edit/:id
// ======================================================
exports.approveHostelEdit = async (req, res) => {
  try {

    const id = req.params.id;

    const docRef = hostelsRef.doc(id);

    const doc = await docRef.get();

    if (!doc.exists) {
      return res.status(404).json({
        success: false,
        message: "Hostel not found"
      });
    }

    const data = doc.data();

    // ================================================
    // CHECK PENDING UPDATE
    // ================================================
    if (!data.pendingUpdate) {
      return res.status(400).json({
        success: false,
        message: "No pending update"
      });
    }

    const u = data.pendingUpdate;

    // ================================================
    // APPLY PENDING UPDATE
    // ================================================
    const updatedHostel = {

      ...data,

      name:
        u.name ?? data.name,

      rent:
        u.rent ?? data.rent,

      category:
        u.category ?? data.category,

      facilities:
        u.facilities ?? data.facilities,

      latitude:
        u.latitude ?? data.latitude,

      longitude:
        u.longitude ?? data.longitude,

      whatsapp:
        u.whatsapp ?? data.whatsapp,

      // Address (only present when location changed)
      address:
        u.address !== undefined ? u.address : (data.address ?? null),

      addressFull:
        u.addressFull !== undefined ? u.addressFull : (data.addressFull ?? null),

      // ================================================
      // CLOUDINARY IMAGES
      // MAXIMUM 3
      // ================================================
      images:
        Array.isArray(u.images)
          ? u.images.slice(0, 3)
          : (data.images || []),

      pendingUpdate: null,

      status: "approved"
    };

    await docRef.set(
      updatedHostel,
      {
        merge: true
      }
    );

    res.status(200).json({
      success: true,
      message: "Edit approved successfully"
    });

  } catch (err) {
    console.error(
      "Approve hostel edit error:",
      err
    );

    res.status(500).json({
      success: false,
      error: err.message
    });
  }
};


// ======================================================
// 🔥 FILL MISSING ADDRESSES (admin)
// POST /hostels/addresses/backfill
// Looks up up to 8 hostels without an address per call
// (Nominatim allows 1 request/second). Call again until remaining = 0.
// ======================================================
exports.backfillAddresses = async (req, res) => {
  try {
    const snapshot = await hostelsRef.get();
    const missing = snapshot.docs.filter((d) => !d.data().address);
    const batch = missing.slice(0, 8);
    const results = [];

    for (const doc of batch) {
      const h = doc.data();
      const geo = await reverseGeocode(h.latitude, h.longitude);
      if (geo) {
        await doc.ref.update({ address: geo.address, addressFull: geo.addressFull });
      }
      results.push({ id: doc.id, name: h.name, address: geo ? geo.address : null });
      await new Promise((r) => setTimeout(r, 1100));
    }

    res.status(200).json({
      success: true,
      updated: results.filter((r) => r.address).length,
      remaining: missing.length - batch.length,
      results
    });
  } catch (err) {
    console.error("Backfill addresses error:", err);
    res.status(500).json({ success: false, error: err.message });
  }
};


// ======================================================
// HELPERS
// ======================================================
function isOwner(req, hostel) {
  return !!(
    req.user &&
    hostel.email &&
    String(hostel.email).toLowerCase() === req.user.email
  );
}

function canView(req, hostel) {
  return hostel.status === "approved" || req.isAdmin || isOwner(req, hostel);
}
