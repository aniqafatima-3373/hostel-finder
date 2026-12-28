import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  static const String baseUrl = "https://hostel-finder-black-pi.vercel.app";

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
  static Future<Map<String, String>> authHeaders() async {
    final token = await FirebaseAuth.instance.currentUser?.getIdToken();

    return {
      if (token != null) "Authorization": "Bearer $token",
    };
  }
  // ======================================================
  // 🔥 GET MY HOSTELS (PROVIDER)
  // ======================================================
   static Future<List<dynamic>> getMyHostels(String email) async {
    try {
      final response = await http.get(
        Uri.parse("$baseUrl/hostels/my/list?email=$email"),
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
        headers: {"Content-Type": "application/json"},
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

  // ======================================================
  // 🔥 APPROVE EDIT REQUEST
  // ======================================================
  static Future<bool> approveEdit(String id) async {
    try {
      final response = await http.patch(
        Uri.parse("$baseUrl/hostels/approve-edit/$id"),
      );

      return response.statusCode == 200;
    } catch (e) {
      print("Approve Edit Error: $e");
      return false;
    }
  }

  // ======================================================
  // 🔥 APPROVE NEW HOSTEL
  // ======================================================
  static Future<bool> approveHostel(String id) async {
    try {
      final response = await http.patch(
        Uri.parse("$baseUrl/hostels/approve/$id"),
      );

      return response.statusCode == 200;
    } catch (e) {
      print("Approve Error: $e");
      return false;
    }
  }

  // Random ID created once per install, so each device rates a hostel once
  static Future<String> deviceId() async {
    final prefs = await SharedPreferences.getInstance();
    var id = prefs.getString("device_id");

    if (id == null) {
      final random = Random.secure();
      id = List.generate(
        16,
        (_) => random.nextInt(256).toRadixString(16).padLeft(2, "0"),
      ).join();
      await prefs.setString("device_id", id);
    }

    return id;
  }

    static Future<Map<String, dynamic>?> rateHostel(String id, int stars) async {
    try {
      final response = await http.post(
        Uri.parse("$baseUrl/hostels/$id/rate"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "rating": stars,
          "deviceId": await deviceId(),
        }),
      );

      if (response.statusCode == 200) {
        return Map<String, dynamic>.from(jsonDecode(response.body));
      }

      print("Rate error: ${response.body}");
      return null;
    } catch (e) {
      print("Rate API Error: $e");
      return null;
    }
  }
}