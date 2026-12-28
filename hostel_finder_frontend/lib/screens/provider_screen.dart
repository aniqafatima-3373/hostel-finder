import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';

import '../services/api_service.dart';

class ProviderScreen extends StatefulWidget {
  const ProviderScreen({super.key});

  @override
  State<ProviderScreen> createState() => _ProviderScreenState();
}

class _ProviderScreenState extends State<ProviderScreen> {
  final nameController = TextEditingController();

  final rentController = TextEditingController();

  final latController = TextEditingController();

  final lngController = TextEditingController();

  final whatsappController = TextEditingController();

  String category = "boys";

  Map<String, bool> facilities = {
    "wifi": false,
    "mess": false,
    "generator": false,
    "freezer": false,
    "parking": false,
    "ac": false,
    "laundry": false,
  };

  // ======================================================
  // NODE.JS SERVER
  // ======================================================

  final String baseUrl =
      "https://hostel-finder-black-pi.vercel.app";

  bool isLoading = false;

  // ======================================================
  // IMAGE PICKER
  // ======================================================

  final ImagePicker picker = ImagePicker();

  List<XFile> selectedImages = [];

  static const int maxImages = 3;

  static const dark1 = Color(0xFF111827);
  static const teal = Color(0xFF0F766E);
  static const bgGrey = Color(0xFFF1F5F9);

  // ======================================================
  // MESSAGE
  // ======================================================

  void showMessage(String msg) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
      ),
    );
  }

  // ======================================================
  // PICK IMAGES
  // ======================================================

  Future<void> pickImages() async {
    try {
      final List<XFile> images = await picker.pickMultiImage(
        imageQuality: 80,
        maxWidth: 1200,
        maxHeight: 1200,
      );

      if (images.isEmpty) {
        return;
      }

      if (images.length > maxImages) {
        showMessage(
          "Please select maximum 3 images",
        );

        return;
      }

      setState(() {
        selectedImages = images;
      });
    } catch (e) {
      showMessage(
        "Could not select images: $e",
      );
    }
  }

  // ======================================================
  // REMOVE IMAGE
  // ======================================================

  void removeImage(int index) {
    setState(() {
      selectedImages.removeAt(index);
    });
  }

  // ======================================================
  // UPLOAD IMAGES TO NODE.JS
  // ======================================================

  Future<List<String>> uploadImages() async {
    if (selectedImages.isEmpty) {
      throw Exception(
        "Please select at least one image",
      );
    }

    if (selectedImages.length > 3) {
      throw Exception(
        "Maximum 3 images are allowed",
      );
    }

    final request = http.MultipartRequest(
      "POST",
      Uri.parse(
        "$baseUrl/upload/hostel-images",
      ),
    );

    // Login token (backend only accepts uploads from logged-in providers)
    final auth = await ApiService.authHeaders();
    if (auth["Authorization"] != null) {
      request.headers["Authorization"] = auth["Authorization"]!;
    }

    // ==================================================
    // ADD IMAGES
    // ==================================================

    for (final XFile image in selectedImages) {
      final file = await http.MultipartFile.fromPath(
        "images",
        image.path,
      );

      request.files.add(file);
    }

    // ==================================================
    // SEND REQUEST
    // ==================================================

    final streamedResponse = await request.send();

    final response = await http.Response.fromStream(
      streamedResponse,
    );

    print(
      "Image upload status: "
      "${response.statusCode}",
    );

    print(
      "Image upload response: "
      "${response.body}",
    );

    if (response.statusCode != 200) {
      throw Exception(
        "Image upload failed: "
        "${response.body}",
      );
    }

    final Map<String, dynamic> data = jsonDecode(response.body);

    if (data["success"] != true) {
      throw Exception(
        data["message"] ?? "Image upload failed",
      );
    }

    final List<dynamic> images = data["images"] ?? [];

    return images
        .map(
          (image) => image.toString(),
        )
        .toList();
  }

  // ======================================================
  // SUBMIT HOSTEL
  // ======================================================

  Future<void> submitHostel() async {
    final user = FirebaseAuth.instance.currentUser;

    // ==================================================
    // CHECK LOGIN
    // ==================================================

    if (user == null) {
      showMessage(
        "Please login first",
      );

      return;
    }

    // ==================================================
    // CHECK IMAGES
    // ==================================================

    if (selectedImages.isEmpty) {
      showMessage(
        "Please add at least 1 hostel image",
      );

      return;
    }

    if (selectedImages.length > 3) {
      showMessage(
        "Maximum 3 images are allowed",
      );

      return;
    }

    try {
      setState(() {
        isLoading = true;
      });

      // ==================================================
      // UPLOAD IMAGES
      // ==================================================

      showMessage(
        "Uploading images...",
      );

      final List<String> imageUrls = await uploadImages();

      // ==================================================
      // HOSTEL DATA
      // ==================================================

      final Map<String, dynamic> body = {
        "name": nameController.text.trim(),
        "rent": int.tryParse(
              rentController.text.trim(),
            ) ??
            0,
        "category": category,
        "facilities": facilities,
        "latitude": double.tryParse(
              latController.text.trim(),
            ) ??
            0.0,
        "longitude": double.tryParse(
              lngController.text.trim(),
            ) ??
            0.0,
        "whatsapp": whatsappController.text.trim(),
        "email": user.email ?? "",

        // CLOUDINARY IMAGE URLS
        "images": imageUrls,
      };

      // ==================================================
      // SEND HOSTEL DATA TO NODE.JS
      // ==================================================

      showMessage(
        "Submitting hostel...",
      );

      final String? token = await user.getIdToken();

      print("ADD HOSTEL BODY: ${jsonEncode(body)}");

      final response = await http.post(
        Uri.parse(
          "$baseUrl/hostels",
        ),
        headers: {
          "Content-Type": "application/json",
          if (token != null) "Authorization": "Bearer $token",
        },
        body: jsonEncode(body),
      );

      print(
        "ADD HOSTEL STATUS: ${response.statusCode} ${response.body}",
      );

      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      // ==================================================
      // SUCCESS
      // ==================================================

      if (response.statusCode == 200 || response.statusCode == 201) {
        showMessage(
          "Hostel submitted successfully",
        );

        Navigator.pop(context);
      } else {
        showMessage(
          "Failed: ${response.body}",
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      print(
        "Submit hostel error: $e",
      );

      showMessage(
        "Error: $e",
      );
    }
  }

  // ======================================================
  // UI HELPERS
  // ======================================================

  String capitalize(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  IconData facilityIcon(String key) {
    switch (key) {
      case "wifi":
        return Icons.wifi;
      case "mess":
        return Icons.restaurant;
      case "generator":
        return Icons.bolt;
      case "freezer":
        return Icons.kitchen;
      case "parking":
        return Icons.local_parking;
      case "ac":
        return Icons.ac_unit;
      case "laundry":
        return Icons.local_laundry_service;
      default:
        return Icons.check_circle_outline;
    }
  }

  Widget sectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: dark1,
        ),
      ),
    );
  }

  // ======================================================
  // CATEGORY (segmented look, same "boys"/"girls" values)
  // ======================================================

  Widget categorySelector() {
    Widget tab(String value, String label) {
      final selected = category == value;

      return Expanded(
        child: GestureDetector(
          onTap: () {
            setState(() {
              category = value;
            });
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: selected ? teal : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: selected ? Colors.white : Colors.black54,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: bgGrey,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          tab("boys", "Boys"),
          tab("girls", "Girls"),
        ],
      ),
    );
  }

  // ======================================================
  // BUILD
  // ======================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [

            // ==================================================
            // HEADER
            // ==================================================

            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.black87),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const Expanded(
                    child: Text(
                      "Add Hostel",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: dark1,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const Divider(height: 1),

            // ==================================================
            // FORM
            // ==================================================

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                    // ==================================================
                    // IMAGES
                    // ==================================================

                    sectionLabel("Hostel photos"),

                    const Text(
                      "Add 1 to 3 images",
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 13,
                      ),
                    ),

                    const SizedBox(height: 10),

                    // SELECT IMAGES
                    GestureDetector(
                      onTap: selectedImages.length >= 3 ? null : pickImages,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        decoration: BoxDecoration(
                          color: selectedImages.length >= 3
                              ? bgGrey
                              : teal.withOpacity(0.06),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: selectedImages.length >= 3
                                ? Colors.grey.shade300
                                : teal.withOpacity(0.5),
                            width: 1.2,
                          ),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              Icons.add_photo_alternate_outlined,
                              size: 30,
                              color: selectedImages.length >= 3
                                  ? Colors.grey
                                  : teal,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              selectedImages.isEmpty
                                  ? "Select Hostel Images"
                                  : "Change Images",
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: selectedImages.length >= 3
                                    ? Colors.grey
                                    : teal,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // IMAGE PREVIEW
                    if (selectedImages.isNotEmpty)
                      SizedBox(
                        height: 100,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: selectedImages.length,
                          itemBuilder: (context, index) {
                            return Container(
                              width: 100,
                              margin: const EdgeInsets.only(right: 10),
                              child: Stack(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: Image.file(
                                      File(selectedImages[index].path),
                                      width: 100,
                                      height: 100,
                                      fit: BoxFit.cover,
                                    ),
                                  ),

                                  // REMOVE
                                  Positioned(
                                    top: 5,
                                    right: 5,
                                    child: GestureDetector(
                                      onTap: () {
                                        removeImage(index);
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.all(4),
                                        decoration: const BoxDecoration(
                                          color: Colors.red,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.close,
                                          color: Colors.white,
                                          size: 16,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),

                    const SizedBox(height: 24),

                    // ==================================================
                    // NAME
                    // ==================================================

                    sectionLabel("Hostel name"),

                    _input(
                      nameController,
                      "Hostel Name",
                      Icons.home_outlined,
                    ),

                    const SizedBox(height: 20),

                    // ==================================================
                    // RENT
                    // ==================================================

                    sectionLabel("Monthly rent (Rs)"),

                    _input(
                      rentController,
                      "Rent",
                      Icons.payments_outlined,
                      number: true,
                    ),

                    const SizedBox(height: 20),

                    // ==================================================
                    // CATEGORY
                    // ==================================================

                    sectionLabel("Category"),

                    categorySelector(),

                    const SizedBox(height: 24),

                    // ==================================================
                    // FACILITIES
                    // ==================================================

                    sectionLabel("Available facilities"),

                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: facilities.keys.map((key) {
                        final bool selected = facilities[key]!;

                        return GestureDetector(
                          onTap: () {
                            setState(() {
                              facilities[key] = !selected;
                            });
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              color: selected ? teal : Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: selected
                                    ? teal
                                    : Colors.grey.shade300,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  facilityIcon(key),
                                  size: 16,
                                  color: selected
                                      ? Colors.white
                                      : Colors.black54,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  key == "ac" ? "AC" : capitalize(key),
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: selected
                                        ? Colors.white
                                        : Colors.black87,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),

                    const SizedBox(height: 24),

                    // ==================================================
                    // LOCATION
                    // ==================================================

                    sectionLabel("Hostel location"),

                    _input(
                      latController,
                      "Latitude",
                      Icons.location_on_outlined,
                    ),

                    const SizedBox(height: 12),

                    _input(
                      lngController,
                      "Longitude",
                      Icons.map_outlined,
                    ),

                    const SizedBox(height: 24),

                    // ==================================================
                    // WHATSAPP
                    // ==================================================

                    sectionLabel("Contact"),

                    _input(
                      whatsappController,
                      "WhatsApp",
                      Icons.phone_outlined,
                    ),

                    const SizedBox(height: 10),
                  ],
                ),
              ),
            ),

            // ==================================================
            // SUBMIT (STICKY)
            // ==================================================

            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.06),
                    blurRadius: 10,
                    offset: const Offset(0, -3),
                  ),
                ],
              ),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: isLoading ? null : submitHostel,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: teal,
                    disabledBackgroundColor: teal.withOpacity(0.5),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: isLoading
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text(
                          "Submit for approval",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ======================================================
  // INPUT
  // ======================================================

  Widget _input(
    TextEditingController controller,
    String label,
    IconData icon, {
    bool number = false,
  }) {
    return TextField(
      controller: controller,
      keyboardType: number ? TextInputType.number : TextInputType.text,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.black54),
        prefixIcon: Icon(icon, color: Colors.black45),
        filled: true,
        fillColor: bgGrey,
        contentPadding: const EdgeInsets.symmetric(vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: teal, width: 1.5),
        ),
      ),
    );
  }

  // ======================================================
  // DISPOSE
  // ======================================================

  @override
  void dispose() {
    nameController.dispose();

    rentController.dispose();

    latController.dispose();

    lngController.dispose();

    whatsappController.dispose();

    super.dispose();
  }
}