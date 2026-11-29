# run
npm install
node server.js
or
npm run dev

npm install nodemailer (for provider signup verification)
check on (http://localhost:5000/)

# firebase
https://console.firebase.google.com/u/2/project/hostel-finder-e4aef
 -> firestore
 ->authentication
 password added -> 123456

 # Routes

GET     /my/list             (Get all hostels added by the logged-in provider)
GET     /pending/list        (Get all pending hostels for admin)
PATCH   /approve/:id         (Admin approves a hostel)
PATCH   /approve-edit/:id   (Admin approves a hostel edit request)

POST    /                     (Add/create a new hostel)
GET     /                     (Get all hostels)
GET     /:id                  (Get a single hostel by ID)
PUT     /:id                  (Update a hostel)
DELETE  /:id                  (Delete a hostel)


### Grouped by purpose

# Provider:

GET /my/list    (Provider's own hostels)

# Admin:

GET   /pending/list       (View pending hostels)
PATCH /approve/:id        (Approve hostel)
PATCH /approve-edit/:id   (Approve hostel edit)


# General CRUD:

POST   /       (Create hostel)
GET    /       (Get all hostels)
GET    /:id    (Get hostel by ID)
PUT    /:id    (Update hostel)
DELETE /:id    (Delete hostel)

GET     http://localhost:5000/hostels/my/list
        (Get all hostels belonging to the provider)

GET     http://localhost:5000/hostels/pending/list
        (Get all pending hostels for admin)

PATCH   http://localhost:5000/hostels/approve/:id
        (Approve a hostel — Admin)

PATCH   http://localhost:5000/hostels/approve-edit/:id
        (Approve a hostel edit request — Admin)

POST    http://localhost:5000/hostels/
        (Create/Add a new hostel)

GET     http://localhost:5000/hostels/
        (Get all hostels)

GET     http://localhost:5000/hostels/:id
        (Get a specific hostel by ID)

PUT     http://localhost:5000/hostels/:id
        (Update a hostel)

DELETE  http://localhost:5000/hostels/:id
        (Delete a hostel)

GET     http://localhost:5000/
        (Check if backend is running — No login required)


# Security (Vercel env vars)

| Who | Header | Routes |
|---|---|---|
| Provider (logged in via Firebase Auth in the app) | `Authorization: Bearer <Firebase ID token>` | POST /hostels, GET /hostels/my/list, PUT /hostels/:id (own), DELETE /hostels/:id (own), POST /upload/hostel-images |
| Admin | `x-admin-key: <ADMIN_API_KEY>` | GET /hostels/pending/list, PATCH /hostels/approve/:id, PATCH /hostels/approve-edit/:id, DELETE /hostels/:id |
| Student (Firebase Auth + users/{uid}.role = "student") | `Authorization: Bearer <Firebase ID token>` | POST /hostels/:id/reviews, DELETE /hostels/:id/reviews/mine |
| Any logged-in user | `Authorization: Bearer <Firebase ID token>` | POST /student/register, GET /student/me |
| Public | none | GET /hostels, GET /hostels/:id (approved only), GET /hostels/:id/reviews, /provider/send-code, /provider/verify-code |

Admin also: POST /hostels/addresses/backfill (fills missing addresses, 8 per call), DELETE /reviews/:reviewId.

# Addresses (reverse geocoding)
Address is looked up from latitude/longitude with OpenStreetMap Nominatim (free, no key, 1 request/second)
when a hostel is added or its location is edited, and saved on the hostel as `address` (short) and `addressFull`.
The admin panel fills in any missing ones automatically.

# Student reviews
Student signup: send-code -> verify-code -> Firebase account -> POST /student/register { name }.
One review per student per hostel (1-5 stars + comment up to 500 chars); hostel keeps `ratingAvg` and `ratingCount`.

Env vars: FIREBASE_SERVICE_ACCOUNT, CLOUDINARY_CLOUD_NAME, CLOUDINARY_API_KEY, CLOUDINARY_API_SECRET, EMAIL_USER, EMAIL_PASSWORD, ADMIN_API_KEY.
Check setup at GET /health.
