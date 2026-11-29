import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';

class ApiService {
  static const String baseUrl = "https://hostel-finder-black-pi.vercel.app";

  // ======================================================
  // 🔐 AUTH HEADERS (logged-in provider's Firebase token)
  // Backend requires this for add / edit / delete / my hostels / upload
  // ======================================================
  static Future<Map<String, String>> authHeaders() async {
    final headers = {"Content-Type": "application/json"};
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final token = await user.getIdToken();
      if (token != null) {
        headers["Authorization"] = "Bearer $token";
      }
    }
    return headers;
  }

  // ======================================================
  // 🔥 GET APPROVED HOSTELS
  // ======================================================
  static Future<List<dynamic>> getHostels() async {
    try {
      final response = await http.get(
        Uri.parse("$baseUrl/hostels"),
        headers: {"Content-Type": "application/json"},
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        print("Server Error: ${response.statusCode}");
        return [];
      }
    } catch (e) {
      print("API Error: $e");
      return [];
    }
  }

  // ======================================================
  // 🔥 GET MY HOSTELS (PROVIDER)
  // ======================================================
  static Future<List<dynamic>> getMyHostels(String email) async {
    try {
      // Backend gets the email from the login token
      final response = await http.get(
        Uri.parse("$baseUrl/hostels/my/list"),
        headers: await authHeaders(),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        print("Error: ${response.body}");
        return [];
      }
    } catch (e) {
      print("API Error: $e");
      return [];
    }
  }

  // ======================================================
  // 🔥 GET SINGLE HOSTEL (FIXED - YOU WERE MISSING THIS)
  // ======================================================
  static Future<dynamic> getHostelById(String id) async {
    try {
      final response = await http.get(
        Uri.parse("$baseUrl/hostels/$id"),
        headers: await authHeaders(),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        print("Get Hostel Error: ${response.body}");
        return null;
      }
    } catch (e) {
      print("GetById Error: $e");
      return null;
    }
  }

  // ======================================================
  // 🔥 DELETE HOSTEL
  // ======================================================
  static Future<void> deleteHostel(String id) async {
    try {
      await http.delete(
        Uri.parse("$baseUrl/hostels/$id"),
        headers: await authHeaders(),
      );
    } catch (e) {
      print("Delete Error: $e");
    }
  }

  // ======================================================
  // 🔥 GET EDIT REQUESTS (ADMIN)
  // ======================================================
  static Future<List<dynamic>> getEditRequests() async {
    try {
      final response = await http.get(
        Uri.parse("$baseUrl/hostels"),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        return data
            .where((h) => h["status"] == "update_pending")
            .toList();
      }

      return [];
    } catch (e) {
      print("Edit Requests Error: $e");
      return [];
    }
  }

  // Approving hostels is admin-only (admin panel), not done from the app.

  // ======================================================
  // 🎓 STUDENT ACCOUNT
  // Flow: sendCode -> verifyCode -> Firebase createUser -> registerStudent
  // ======================================================

  /// Decodes a backend response into a map with at least
  /// "success" (bool) and "message" (String).
  static Map<String, dynamic> _result(http.Response response) {
    try {
      final data = jsonDecode(response.body);
      if (data is Map<String, dynamic>) {
        data["success"] ??= response.statusCode < 300;
        data["message"] ??= "";
        data["statusCode"] = response.statusCode;
        return data;
      }
    } catch (_) {}
    return {
      "success": response.statusCode < 300,
      "message": "Unexpected server response",
      "statusCode": response.statusCode,
    };
  }

  static Map<String, dynamic> _networkError(Object e) {
    print("API Error: $e");
    return {
      "success": false,
      "message": "Network error. Check your internet connection.",
      "statusCode": 0,
    };
  }

  static Future<Map<String, dynamic>> sendCode(String email) async {
    try {
      final response = await http.post(
        Uri.parse("$baseUrl/provider/send-code"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"email": email}),
      );
      return _result(response);
    } catch (e) {
      return _networkError(e);
    }
  }

  static Future<Map<String, dynamic>> verifyCode(
    String email,
    String code,
  ) async {
    try {
      final response = await http.post(
        Uri.parse("$baseUrl/provider/verify-code"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"email": email, "code": code}),
      );
      return _result(response);
    } catch (e) {
      return _networkError(e);
    }
  }

  /// Creates the student profile for the logged-in Firebase user.
  static Future<Map<String, dynamic>> registerStudent(String name) async {
    try {
      final response = await http.post(
        Uri.parse("$baseUrl/student/register"),
        headers: await authHeaders(),
        body: jsonEncode({"name": name}),
      );
      return _result(response);
    } catch (e) {
      return _networkError(e);
    }
  }

  /// Returns {"name", "email", "role"} if the logged-in user is a
  /// student, otherwise null.
  static Future<Map<String, dynamic>?> getStudentProfile() async {
    if (FirebaseAuth.instance.currentUser == null) return null;
    try {
      final response = await http.get(
        Uri.parse("$baseUrl/student/me"),
        headers: await authHeaders(),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return Map<String, dynamic>.from(data["user"]);
      }
      return null;
    } catch (e) {
      print("Student profile error: $e");
      return null;
    }
  }

  // ======================================================
  // ⭐ REVIEWS
  // ======================================================

  /// {"ratingAvg", "ratingCount", "reviews": [...]} or null on error.
  static Future<Map<String, dynamic>?> getReviews(String hostelId) async {
    try {
      final response = await http.get(
        Uri.parse("$baseUrl/hostels/$hostelId/reviews"),
        headers: await authHeaders(),
      );
      if (response.statusCode == 200) {
        return Map<String, dynamic>.from(jsonDecode(response.body));
      }
      print("Get reviews error: ${response.body}");
      return null;
    } catch (e) {
      print("Get reviews error: $e");
      return null;
    }
  }

  /// Adds or updates the logged-in student's review.
  static Future<Map<String, dynamic>> submitReview(
    String hostelId,
    int rating,
    String comment,
  ) async {
    try {
      final response = await http.post(
        Uri.parse("$baseUrl/hostels/$hostelId/reviews"),
        headers: await authHeaders(),
        body: jsonEncode({"rating": rating, "comment": comment}),
      );
      return _result(response);
    } catch (e) {
      return _networkError(e);
    }
  }

  static Future<Map<String, dynamic>> deleteMyReview(String hostelId) async {
    try {
      final response = await http.delete(
        Uri.parse("$baseUrl/hostels/$hostelId/reviews/mine"),
        headers: await authHeaders(),
      );
      return _result(response);
    } catch (e) {
      return _networkError(e);
    }
  }
}
