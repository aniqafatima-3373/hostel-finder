// Reverse geocoding: latitude/longitude -> readable address
// Uses OpenStreetMap Nominatim (free, no API key).
// Policy: max 1 request/second, must send a User-Agent. We only call it when a
// hostel is created / its location changes, and store the result in Firestore.

const cache = new Map();

function validCoords(lat, lng) {
  lat = Number(lat);
  lng = Number(lng);
  return (
    Number.isFinite(lat) && Number.isFinite(lng) &&
    lat >= -90 && lat <= 90 && lng >= -180 && lng <= 180 &&
    !(lat === 0 && lng === 0)
  );
}

// Short, readable form: "House 12, Street 5, Model Town, Vehari, Punjab"
function shortAddress(a, fallback) {
  if (!a) return fallback || null;
  const parts = [
    [a.house_number, a.road].filter(Boolean).join(" "),
    a.neighbourhood || a.suburb || a.quarter || a.residential,
    a.city || a.town || a.village || a.municipality || a.county,
    a.state,
  ].filter(Boolean);
  const unique = parts.filter((p, i) => parts.indexOf(p) === i);
  return unique.length ? unique.join(", ") : fallback || null;
}

// Returns { address, addressFull } or null (never throws)
async function reverseGeocode(lat, lng) {
  if (!validCoords(lat, lng)) return null;

  const key = `${Number(lat).toFixed(5)},${Number(lng).toFixed(5)}`;
  if (cache.has(key)) return cache.get(key);

  try {
    const url =
      "https://nominatim.openstreetmap.org/reverse?format=jsonv2&zoom=18&addressdetails=1" +
      `&lat=${encodeURIComponent(lat)}&lon=${encodeURIComponent(lng)}`;

    const res = await fetch(url, {
      headers: {
        "User-Agent": "HostelFinder/1.0 (student FYP project)",
        "Accept-Language": "en",
      },
      signal: AbortSignal.timeout(5000),
    });

    if (!res.ok) return null;
    const data = await res.json();
    if (!data || data.error) return null;

    const result = {
      address: shortAddress(data.address, data.display_name),
      addressFull: data.display_name || null,
    };
    cache.set(key, result);
    return result;
  } catch (err) {
    console.error("Reverse geocode failed:", err.message);
    return null;
  }
}

module.exports = { reverseGeocode, validCoords };
