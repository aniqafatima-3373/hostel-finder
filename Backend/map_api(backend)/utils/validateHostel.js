// Validates hostel fields. `partial` = true for edit requests (only given fields are checked).
// Returns { data, errors } where data contains only allowed, cleaned fields.
function validateHostel(input, { partial = false } = {}) {
  const errors = [];
  const data = {};
  const has = (k) => input[k] !== undefined && input[k] !== null;

  if (typeof input !== "object" || Array.isArray(input) || input === null) {
    return { data, errors: ["Invalid data"] };
  }

  // name
  if (has("name")) {
    const name = String(input.name).trim();
    if (!name || name.length > 100) errors.push("Name must be 1-100 characters");
    else data.name = name;
  } else if (!partial) errors.push("Name is required");

  // rent
  if (has("rent")) {
    const rent = Number(input.rent);
    if (!Number.isFinite(rent) || rent < 0 || rent > 10000000) errors.push("Rent must be a valid positive number");
    else data.rent = rent;
  } else if (!partial) errors.push("Rent is required");

  // category
  if (has("category")) {
    const category = String(input.category).trim();
    if (!category || category.length > 30) errors.push("Category is invalid");
    else data.category = category;
  } else if (!partial) data.category = "";

  // facilities: { name: boolean }
  if (has("facilities")) {
    const f = input.facilities;
    if (typeof f !== "object" || Array.isArray(f) || Object.keys(f).length > 30) {
      errors.push("Facilities are invalid");
    } else {
      data.facilities = {};
      for (const [k, v] of Object.entries(f)) {
        if (String(k).length <= 40) data.facilities[String(k)] = v === true;
      }
    }
  } else if (!partial) data.facilities = {};

  // coordinates
  for (const [key, max] of [["latitude", 90], ["longitude", 180]]) {
    if (has(key)) {
      const n = Number(input[key]);
      if (!Number.isFinite(n) || n < -max || n > max) errors.push(`${key} must be between -${max} and ${max}`);
      else data[key] = n;
    } else if (!partial) errors.push(`${key} is required`);
  }

  // whatsapp
  if (has("whatsapp")) {
    const w = String(input.whatsapp).trim();
    if (w && !/^\+?[0-9 -]{7,20}$/.test(w)) errors.push("WhatsApp number is invalid");
    else data.whatsapp = w;
  } else if (!partial) data.whatsapp = "";

  // images: max 3 Cloudinary https URLs
  if (has("images")) {
    if (!Array.isArray(input.images)) errors.push("Images must be a list");
    else {
      const imgs = input.images.slice(0, 3).map(String);
      if (imgs.some((u) => !/^https:\/\/res\.cloudinary\.com\//.test(u))) errors.push("Images must be uploaded through the app");
      else data.images = imgs;
    }
  } else if (!partial) data.images = [];

  return { data, errors };
}

module.exports = validateHostel;
