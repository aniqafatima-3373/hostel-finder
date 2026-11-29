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
}
