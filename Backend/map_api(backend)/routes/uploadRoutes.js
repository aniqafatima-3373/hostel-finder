
const express = require("express");
const multer = require("multer");
const cloudinary = require("../config/cloudinary");
const { requireProvider } = require("../middleware/auth");

const router = express.Router();

// ======================================================
// IMAGE CHECK
// Checks the file's actual bytes, not its label: the Flutter app
// sends photos as "application/octet-stream", and labels can be faked.
// ======================================================

function isImage(buffer) {
  if (!buffer || buffer.length < 12) return false;
  const hex = buffer.subarray(0, 12).toString("hex");
  const ascii = buffer.subarray(0, 12).toString("latin1");
  return (
    hex.startsWith("ffd8ff") ||                                  // JPEG
    hex.startsWith("89504e470d0a1a0a") ||                        // PNG
    ascii.startsWith("GIF87a") || ascii.startsWith("GIF89a") ||  // GIF
    (ascii.startsWith("RIFF") && ascii.slice(8, 12) === "WEBP") || // WebP
    (ascii.slice(4, 8) === "ftyp" &&                             // HEIC/HEIF/AVIF (iPhone)
      /^(heic|heix|hevc|heim|heis|mif1|msf1|avif)$/.test(ascii.slice(8, 12)))
  );
}

// ======================================================
// MULTER CONFIGURATION
// ======================================================

const upload = multer({
  storage: multer.memoryStorage(),

  limits: {
    fileSize: 10 * 1024 * 1024, // 10 MB
  },

  fileFilter: (req, file, cb) => {
    console.log("Received file:", {
      originalname: file.originalname,
      mimetype: file.mimetype,
    });

    // Real check happens on the file bytes (isImage) after upload
    cb(null, true);
  },
});

// ======================================================
// UPLOAD HOSTEL IMAGES
// ======================================================

router.post(
  "/hostel-images",
  requireProvider,
  (req, res, next) => {
    upload.array("images", 3)(req, res, (err) => {
      if (err) {
        return res.status(400).json({
          success: false,
          message:
            err.code === "LIMIT_UNEXPECTED_FILE"
              ? "Maximum 3 images are allowed"
              : err.message,
        });
      }
      next();
    });
  },

  async (req, res) => {
    try {
      console.log(
        "Number of files received:",
        req.files ? req.files.length : 0
      );

      // ==================================================
      // CHECK FILES
      // ==================================================

      if (!req.files || req.files.length === 0) {
        return res.status(400).json({
          success: false,
          message: "No images uploaded",
        });
      }

      // ==================================================
      // MAXIMUM 3 IMAGES
      // ==================================================

      if (req.files.length > 3) {
        return res.status(400).json({
          success: false,
          message: "Maximum 3 images are allowed",
        });
      }

      // ==================================================
      // IMAGES ONLY
      // ==================================================

      if (req.files.some((file) => !isImage(file.buffer))) {
        return res.status(400).json({
          success: false,
          message: "Only image files (JPG, PNG, WebP, HEIC) are allowed",
        });
      }

      // ==================================================
      // UPLOAD TO CLOUDINARY
      // ==================================================

      const uploadPromises = req.files.map((file) => {
        return new Promise((resolve, reject) => {
          const stream = cloudinary.uploader.upload_stream(
            {
              folder: "hostels",
              resource_type: "image",
            },

            (error, result) => {
              if (error) {
                console.error(
                  "Cloudinary upload error:",
                  error
                );

                reject(error);
              } else {
                console.log(
                  "Cloudinary upload successful:",
                  result.secure_url
                );

                resolve(result.secure_url);
              }
            }
          );

          // Send image buffer to Cloudinary
          stream.end(file.buffer);
        });
      });

      // Wait for all images
      const imageUrls = await Promise.all(uploadPromises);

      // ==================================================
      // SEND URLs TO FLUTTER
      // ==================================================

      return res.status(200).json({
        success: true,
        message: "Images uploaded successfully",
        images: imageUrls,
      });
    } catch (err) {
      console.error(
        "Cloudinary upload error:",
        err
      );

      return res.status(500).json({
        success: false,
        message: err.message || "Image upload failed",
      });
    }
  }
);

// ======================================================
// EXPORT ROUTER
// ======================================================

module.exports = router;
