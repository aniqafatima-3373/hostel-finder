import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import '../services/api_service.dart';

import 'provider_dashboard_screen.dart';

class EditHostelScreen extends StatefulWidget {
  final dynamic hostel;

  const EditHostelScreen({
    super.key,
    required this.hostel,
  });

  @override
  State<EditHostelScreen> createState() => _EditHostelScreenState();
}

class _EditHostelScreenState extends State<EditHostelScreen> {
  final String baseUrl = "https://hostel-finder-black-pi.vercel.app";

  bool isLoading = false;

  late TextEditingController nameController;
  late TextEditingController rentController;
  late TextEditingController latController;
  late TextEditingController lngController;
  late TextEditingController whatsappController;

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
  // IMAGES
  // ======================================================

  final ImagePicker imagePicker = ImagePicker();

  List<String> existingImages = [];

  List<XFile> newImages = [];

  static const int maxImages = 3;

  // ======================================================
  // COLORS
  // ======================================================

  static const dark1 = Color(0xFF111827);
  static const teal = Color(0xFF0F766E);
  static const bgGrey = Color(0xFFF1F5F9);

  @override
  void initState() {
    super.initState();

    final h = widget.hostel;

    nameController =
        TextEditingController(text: h["name"] ?? "");

    rentController =
        TextEditingController(text: "${h["rent"] ?? ""}");

    latController =
        TextEditingController(text: "${h["latitude"] ?? ""}");

    lngController =
        TextEditingController(text: "${h["longitude"] ?? ""}");

    whatsappController =
        TextEditingController(text: h["whatsapp"] ?? "");

    category =
        h["category"] ?? "boys";

    // ====================================================
    // LOAD EXISTING FACILITIES
    // ====================================================

    if (h["facilities"] != null) {
      final existingFacilities =
          Map<String, dynamic>.from(h["facilities"]);

      facilities.forEach((key, value) {
        if (existingFacilities[key] != null) {
          facilities[key] =
              existingFacilities[key] == true;
        }
      });
    }

    // ====================================================
    // LOAD EXISTING CLOUDINARY IMAGES
    // ====================================================

    if (h["images"] != null && h["images"] is List) {
      existingImages = List<String>.from(
        h["images"].map(
          (image) => image.toString(),
        ),
      );
    }

    print("EDIT HOSTEL");
    print("Hostel ID: ${h["id"]}");
    print("Existing images: $existingImages");
  }

  // ======================================================
  // MESSAGE
  // ======================================================

  void showMsg(String msg) {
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
      final int remainingSlots =
          maxImages - existingImages.length;

      if (remainingSlots <= 0) {
        showMsg("Maximum 3 images allowed");
        return;
      }

      final List<XFile> picked =
          await imagePicker.pickMultiImage(
        imageQuality: 80,
        // Keep uploads small (Vercel limit is 4.5 MB per request)
        maxWidth: 1200,
        maxHeight: 1200,
      );

      if (picked.isEmpty) {
        return;
      }

      final List<XFile> selected =
          picked.take(remainingSlots).toList();

      setState(() {
        newImages.addAll(selected);
      });

      if (picked.length > remainingSlots) {
        showMsg(
          "Only $remainingSlots more image(s) can be added",
        );
      }
    } catch (e) {
      showMsg("Image selection error: $e");
    }
  }

  // ======================================================
  // REMOVE EXISTING IMAGE
  // ======================================================

  void removeExistingImage(int index) {
    setState(() {
      existingImages.removeAt(index);
    });
  }

  // ======================================================
  // REMOVE NEW IMAGE
  // ======================================================

  void removeNewImage(int index) {
    setState(() {
      newImages.removeAt(index);
    });
  }

  // ======================================================
  // UPLOAD NEW IMAGES TO CLOUDINARY
  // ======================================================

  Future<List<String>> uploadImages() async {
    if (newImages.isEmpty) {
      return [];
    }

    print(
      "Uploading ${newImages.length} new image(s)...",
    );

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

    for (final image in newImages) {
      request.files.add(
        await http.MultipartFile.fromPath(
          "images",
          image.path,
        ),
      );
    }

    final streamedResponse =
        await request.send();

    final response =
        await http.Response.fromStream(
      streamedResponse,
    );

    print(
      "Image upload status: ${response.statusCode}",
    );

    print(
      "Image upload response: ${response.body}",
    );

    if (response.statusCode != 200) {
      throw Exception(
        "Image upload failed: ${response.body}",
      );
    }

    final data =
        jsonDecode(response.body);

    if (data["success"] != true) {
      throw Exception(
        data["message"] ??
            "Image upload failed",
      );
    }

    final images =
        List<String>.from(
      data["images"] ?? [],
    );

    print(
      "Uploaded Cloudinary images: $images",
    );

    return images;
  }

  // ======================================================
  // SEND UPDATE REQUEST
  // ======================================================

  Future<void> submitUpdate() async {
    if (isLoading) return;

    setState(() {
      isLoading = true;
    });

    try {
      final original = widget.hostel;

      final Map<String, dynamic> pendingUpdate = {};

      // ==================================================
      // NAME
      // ==================================================

      if (nameController.text.trim() !=
          (original["name"] ?? "")) {
        pendingUpdate["name"] =
            nameController.text.trim();
      }

      // ==================================================
      // RENT
      // ==================================================

      final rent =
          int.tryParse(
        rentController.text.trim(),
      );

      if (rent != null &&
          rent != original["rent"]) {
        pendingUpdate["rent"] = rent;
      }

      // ==================================================
      // CATEGORY
      // ==================================================

      if (category !=
          (original["category"] ?? "")) {
        pendingUpdate["category"] =
            category;
      }

      // ==================================================
      // LATITUDE
      // ==================================================

      final lat =
          double.tryParse(
        latController.text.trim(),
      );

      if (lat != null &&
          lat != original["latitude"]) {
        pendingUpdate["latitude"] = lat;
      }

      // ==================================================
      // LONGITUDE
      // ==================================================

      final lng =
          double.tryParse(
        lngController.text.trim(),
      );

      if (lng != null &&
          lng != original["longitude"]) {
        pendingUpdate["longitude"] = lng;
      }

      // ==================================================
      // WHATSAPP
      // ==================================================

      if (whatsappController.text.trim() !=
          (original["whatsapp"] ?? "")) {
        pendingUpdate["whatsapp"] =
            whatsappController.text.trim();
      }

      // ==================================================
      // FACILITIES
      // ==================================================

      pendingUpdate["facilities"] =
          facilities;

      // ==================================================
      // IMAGES
      // ==================================================

      /*
        If the provider selected new images,
        upload them to Cloudinary.

        The final list will be:

        existing images
        +
        newly uploaded images
      */

      List<String> finalImages =
          List<String>.from(existingImages);

      if (newImages.isNotEmpty) {
        final uploadedImages =
            await uploadImages();

        finalImages.addAll(
          uploadedImages,
        );
      }

      // Maximum 3 images
      if (finalImages.length > 3) {
        finalImages =
            finalImages.take(3).toList();
      }

      /*
        Always send images.

        This means if the provider removes
        an old image, that change will also
        be sent to the backend.
      */

      pendingUpdate["images"] =
          finalImages;

      // ==================================================
      // CHECK CHANGES
      // ==================================================

      /*
        Because facilities and images are always
        included, pendingUpdate will not be empty.

        We therefore check whether anything actually
        changed before sending.
      */

      final originalImages =
          original["images"] is List
              ? List<String>.from(
                  original["images"].map(
                    (e) => e.toString(),
                  ),
                )
              : <String>[];

      final originalFacilities =
          original["facilities"] is Map
              ? Map<String, dynamic>.from(
                  original["facilities"],
                )
              : <String, dynamic>{};

      final imagesChanged =
          jsonEncode(finalImages) !=
          jsonEncode(originalImages);

      final facilitiesChanged =
          facilities.entries.any(
        (e) => e.value !=
            (originalFacilities[e.key] == true),
      );

      final otherChanges =
          pendingUpdate.keys.any(
        (key) => key != "images" &&
            key != "facilities",
      );

      if (!imagesChanged &&
          !facilitiesChanged &&
          !otherChanges) {
        setState(() {
          isLoading = false;
        });

        showMsg(
          "No changes detected",
        );

        return;
      }

      // ==================================================
      // SEND TO BACKEND
      // ==================================================

      print(
        "Sending hostel update...",
      );

      print(
        "Pending update: $pendingUpdate",
      );

      final response = await http.put(
        Uri.parse(
          "$baseUrl/hostels/${widget.hostel["id"]}",
        ),
        headers: {
          "Content-Type": "application/json",
          ...await ApiService.authHeaders(),
        },
        body: jsonEncode({
          "pendingUpdate":
              pendingUpdate,
        }),
      );

      print(
        "Update status: ${response.statusCode}",
      );

      print(
        "Update response: ${response.body}",
      );

      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      // ==================================================
      // SUCCESS
      // ==================================================

      if (response.statusCode == 200) {
        showMsg(
          "Update sent for approval",
        );

        await Future.delayed(
          const Duration(
            milliseconds: 700,
          ),
        );

        if (!mounted) return;

        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (_) =>
                const ProviderDashboardScreen(),
          ),
          (route) => false,
        );
      } else {
        showMsg(
          "Failed: ${response.body}",
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      print(
        "Update error: $e",
      );

      showMsg(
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
  // INPUT WIDGET
  // ======================================================

  Widget input(
    TextEditingController c,
    String label,
    IconData icon, {
    bool number = false,
  }) {
    return TextField(
      controller: c,
      keyboardType:
          number
              ? TextInputType.number
              : TextInputType.text,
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
  // REMOVE BUTTON (red close)
  // ======================================================

  Widget removeBadge(VoidCallback onTap) {
    return Positioned(
      top: 5,
      right: 5,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 26,
          height: 26,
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
    );
  }

  // ======================================================
  // IMAGE SECTION
  // ======================================================

  Widget imageSection() {
    final totalImages =
        existingImages.length +
            newImages.length;

    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [

        sectionLabel("Hostel photos"),

        Text(
          "$totalImages / 3 images",
          style: const TextStyle(
            color: Colors.grey,
            fontSize: 13,
          ),
        ),

        const SizedBox(height: 12),

        // ==============================================
        // EXISTING CLOUDINARY IMAGES
        // ==============================================

        if (existingImages.isNotEmpty)
          SizedBox(
            height: 100,
            child: ListView.builder(
              scrollDirection:
                  Axis.horizontal,
              itemCount:
                  existingImages.length,
              itemBuilder:
                  (context, index) {

                return Container(
                  width: 100,
                  margin:
                      const EdgeInsets.only(
                    right: 10,
                  ),
                  child: Stack(
                    children: [

                      ClipRRect(
                        borderRadius:
                            BorderRadius.circular(
                          12,
                        ),
                        child: Image.network(
                          existingImages[index],
                          width: 100,
                          height: 100,
                          fit: BoxFit.cover,

                          // ==================================
                          // IMAGE LOADING
                          // ==================================

                          loadingBuilder:
                              (
                            context,
                            child,
                            loadingProgress,
                          ) {
                            if (loadingProgress ==
                                null) {
                              return child;
                            }

                            return Container(
                              width: 100,
                              height: 100,
                              color:
                                  Colors.grey[200],
                              child:
                                  const Center(
                                child:
                                    CircularProgressIndicator(
                                  color: teal,
                                  strokeWidth: 2,
                                ),
                              ),
                            );
                          },

                          // ==================================
                          // IMAGE ERROR
                          // ==================================

                          errorBuilder:
                              (
                            context,
                            error,
                            stackTrace,
                          ) {
                            print(
                              "Image error: $error",
                            );

                            return Container(
                              width: 100,
                              height: 100,
                              color:
                                  Colors.grey[300],
                              child:
                                  const Icon(
                                Icons
                                    .broken_image,
                                size: 36,
                              ),
                            );
                          },
                        ),
                      ),

                      // ==================================
                      // DELETE BUTTON
                      // ==================================

                      removeBadge(() {
                        removeExistingImage(
                          index,
                        );
                      }),
                    ],
                  ),
                );
              },
            ),
          ),

        // ==============================================
        // NEW LOCAL IMAGES
        // ==============================================

        if (newImages.isNotEmpty)
          const SizedBox(
            height: 10,
          ),

        if (newImages.isNotEmpty)
          SizedBox(
            height: 100,
            child: ListView.builder(
              scrollDirection:
                  Axis.horizontal,
              itemCount:
                  newImages.length,
              itemBuilder:
                  (context, index) {

                return Container(
                  width: 100,
                  margin:
                      const EdgeInsets.only(
                    right: 10,
                  ),
                  child: Stack(
                    children: [

                      ClipRRect(
                        borderRadius:
                            BorderRadius.circular(
                          12,
                        ),
                        child: Image.file(
                          File(
                            newImages[index]
                                .path,
                          ),
                          width: 100,
                          height: 100,
                          fit: BoxFit.cover,
                        ),
                      ),

                      removeBadge(() {
                        removeNewImage(
                          index,
                        );
                      }),
                    ],
                  ),
                );
              },
            ),
          ),

        const SizedBox(height: 12),

        // ==============================================
        // ADD IMAGE BUTTON
        // ==============================================

        if (totalImages < maxImages)
          GestureDetector(
            onTap: pickImages,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 18),
              decoration: BoxDecoration(
                color: teal.withOpacity(0.06),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: teal.withOpacity(0.5),
                  width: 1.2,
                ),
              ),
              child: const Column(
                children: [
                  Icon(
                    Icons.add_photo_alternate_outlined,
                    size: 30,
                    color: teal,
                  ),
                  SizedBox(height: 6),
                  Text(
                    "Add / Change Images",
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: teal,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  // ======================================================
  // BUILD
  // ======================================================

  @override
  Widget build(
    BuildContext context,
  ) {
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
                      "Edit Hostel",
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

                    // PREVIEW
                    sectionLabel("Preview for students"),

                    previewCard(),

                    const SizedBox(height: 24),

                    // IMAGES
                    imageSection(),

                    const SizedBox(height: 24),

                    // NAME
                    sectionLabel("Hostel name"),

                    input(
                      nameController,
                      "Hostel Name",
                      Icons.home_outlined,
                    ),

                    const SizedBox(height: 20),

                    // RENT
                    sectionLabel("Monthly rent (Rs)"),

                    input(
                      rentController,
                      "Rent",
                      Icons.payments_outlined,
                      number: true,
                    ),

                    const SizedBox(height: 20),

                    // CATEGORY
                    sectionLabel("Category"),

                    categorySelector(),

                    const SizedBox(height: 24),

                    // FACILITIES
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

                    // LOCATION
                    sectionLabel("Hostel location"),

                    input(
                      latController,
                      "Latitude",
                      Icons.location_on_outlined,
                    ),

                    const SizedBox(height: 12),

                    input(
                      lngController,
                      "Longitude",
                      Icons.map_outlined,
                    ),

                    const SizedBox(height: 24),

                    // WHATSAPP
                    sectionLabel("Contact"),

                    input(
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
                  onPressed: isLoading ? null : submitUpdate,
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
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text(
                          "Send for Approval",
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
  // PREVIEW CARD
  // Shows how students will see the hostel after approval.
  // Text boxes are watched, so it changes while typing.
  // ======================================================

  Widget previewCard() {
    return ListenableBuilder(
      listenable: Listenable.merge([
        nameController,
        rentController,
        whatsappController,
      ]),
      builder: (context, child) {
        final name = nameController.text.trim();
        final whatsapp = whatsappController.text.trim();

        // A wrong rent is not sent, so the old rent stays
        final rent =
            int.tryParse(rentController.text.trim()) ?? widget.hostel["rent"];

        final badgeColor = category.toLowerCase() == "girls"
            ? const Color(0xFFDB2777)
            : teal;

        final available =
            facilities.keys.where((key) => facilities[key] == true).toList();

        return Container(
          width: double.infinity,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              // FIRST PHOTO + CATEGORY
              Stack(
                children: [
                  SizedBox(
                    height: 150,
                    width: double.infinity,
                    child: previewPhoto(),
                  ),
                  Positioned(
                    top: 12,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: badgeColor,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        capitalize(category),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name.isEmpty ? "No Name" : name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: dark1,
                      ),
                    ),

                    const SizedBox(height: 6),

                    Text(
                      "Rs ${rent ?? "-"} / month",
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFF59E0B),
                      ),
                    ),

                    if (whatsapp.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(
                            Icons.chat_bubble_outline,
                            size: 15,
                            color: Color(0xFF16A34A),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              whatsapp,
                              style: const TextStyle(
                                color: Colors.black54,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],

                    if (available.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 12,
                        runSpacing: 6,
                        children: available.map((key) {
                          return Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(facilityIcon(key), size: 15, color: teal),
                              const SizedBox(width: 4),
                              Text(
                                key == "ac" ? "AC" : capitalize(key),
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.black87,
                                ),
                              ),
                            ],
                          );
                        }).toList(),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // First saved photo, else first new photo, else a plain picture
  Widget previewPhoto() {
    const empty = ColoredBox(
      color: teal,
      child: Center(
        child: Icon(
          Icons.apartment_rounded,
          color: Colors.white54,
          size: 56,
        ),
      ),
    );

    if (existingImages.isNotEmpty) {
      return Image.network(
        existingImages.first,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => empty,
      );
    }

    if (newImages.isNotEmpty) {
      return Image.file(
        File(newImages.first.path),
        fit: BoxFit.cover,
      );
    }

    return empty;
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