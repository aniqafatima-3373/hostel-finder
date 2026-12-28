import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/api_service.dart';
class FilterDetailScreen extends StatefulWidget {
  final dynamic hostel;

  const FilterDetailScreen({
    super.key,
    required this.hostel,
  });

  @override
  State<FilterDetailScreen> createState() => _FilterDetailScreenState();
}

class _FilterDetailScreenState extends State<FilterDetailScreen> {
  final PageController pageController = PageController();

  int currentImageIndex = 0;

  static const dark1 = Color(0xFF111827);
  static const teal = Color(0xFF0F766E);
  static const amber = Color(0xFFF59E0B);
  static const bgGrey = Color(0xFFF1F5F9);

  // =====================================
  // GET LOCATION
  // =====================================

  LatLng? getLocation() {
    final lat = double.tryParse(
      widget.hostel["latitude"]?.toString() ?? "",
    );

    final lng = double.tryParse(
      widget.hostel["longitude"]?.toString() ?? "",
    );

    if (lat == null || lng == null) {
      return null;
    }

    return LatLng(lat, lng);
  }

  // =====================================
  // GET IMAGES
  // =====================================

  List<String> getImages() {
    final images = widget.hostel["images"];

    if (images == null || images is! List) {
      return [];
    }

    return images
        .map((image) => image.toString())
        .where((image) => image.isNotEmpty)
        .toList();
  }

  // =====================================
  // OPEN WHATSAPP
  // =====================================

  Future<void> openWhatsApp() async {
    String phone = widget.hostel["whatsapp"]?.toString() ?? "";

    if (phone.isEmpty) {
      return;
    }

    // Remove spaces, brackets, hyphens, etc.
    phone = phone.replaceAll(
      RegExp(r'[^0-9+]'),
      '',
    );

    // Convert Pakistani number
    // 03001234567
    // into
    // 923001234567

    if (phone.startsWith("0")) {
      phone = "92${phone.substring(1)}";
    }

    // Remove +
    phone = phone.replaceAll("+", "");

    final Uri whatsappUrl = Uri.parse(
      "https://wa.me/$phone",
    );

    try {
      final launched = await launchUrl(
        whatsappUrl,
        mode: LaunchMode.externalApplication,
      );

      if (!launched) {
        throw Exception(
          "Could not open WhatsApp",
        );
      }
    } catch (e) {
      debugPrint(
        "WhatsApp Error: $e",
      );
    }
  }

  // =====================================
  // UI HELPERS
  // =====================================

  String formatRent(dynamic rent) {
    final value = int.tryParse(rent?.toString() ?? '');
    if (value == null) return rent == null ? '-' : 'Rs $rent';

    final withCommas = value.toString().replaceAllMapped(
          RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (m) => ',',
        );

    return 'Rs $withCommas';
  }

  String capitalize(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  IconData facilityIcon(String name) {
    final n = name.toLowerCase();
    if (n.contains("wifi") || n.contains("wi-fi")) return Icons.wifi;
    if (n.contains("mess") || n.contains("meal") || n.contains("food")) {
      return Icons.restaurant;
    }
    if (n == "ac" || n.contains("air")) return Icons.ac_unit;
    if (n.contains("laundry")) return Icons.local_laundry_service;
    if (n.contains("parking")) return Icons.local_parking;
    if (n.contains("security")) return Icons.security;
    if (n.contains("generator") || n.contains("ups") || n.contains("power")) {
      return Icons.bolt;
    }
    if (n.contains("freezer") || n.contains("fridge")) return Icons.kitchen;
    return Icons.check_circle_outline;
  }

  Widget sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: dark1,
        ),
      ),
    );
  }

  Widget backButton() {
    return GestureDetector(
      onTap: () => Navigator.pop(context),
      child: Container(
        padding: const EdgeInsets.all(9),
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
        ),
        child: const Icon(
          Icons.arrow_back,
          color: Colors.black87,
          size: 20,
        ),
      ),
    );
  }

  // =====================================
  // RATING STARS (from "rating" field)
  // =====================================

    Widget ratingStars() {
    final rating = double.tryParse(
      widget.hostel["rating"]?.toString() ?? "",
    );
    final count = (widget.hostel["ratingVotes"] as num?)?.toInt() ?? 0;
        return GestureDetector(
      onTap: openRateSheet,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(5, (i) {
              final n = i + 1;

              IconData icon;

              if (rating != null && rating >= n) {
                icon = Icons.star_rounded;
              } else if (rating != null && rating >= n - 0.5) {
                icon = Icons.star_half_rounded;
              } else {
                icon = Icons.star_border_rounded;
              }

              return Icon(icon, color: amber, size: 20);
            }),
          ),
          const SizedBox(height: 2),
          Text(
            rating == null
                ? "Tap to rate"
                : "${rating.toStringAsFixed(1)} ($count)",
            style: const TextStyle(
              color: Colors.black54,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
    // =====================================
  // RATE HOSTEL (bottom sheet)
  // =====================================

  Future<void> openRateSheet() async {
    final id = widget.hostel["id"]?.toString() ?? "";
    if (id.isEmpty) return;

    int selected = 0;
    bool sending = false;

    await showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheet) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                24,
                20,
                24,
                24 + MediaQuery.of(context).padding.bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    "Rate this hostel",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: dark1,
                    ),
                  ),

                  const SizedBox(height: 16),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (i) {
                      final n = i + 1;

                      return GestureDetector(
                        onTap: () => setSheet(() => selected = n),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Icon(
                            n <= selected
                                ? Icons.star_rounded
                                : Icons.star_border_rounded,
                            color: amber,
                            size: 42,
                          ),
                        ),
                      );
                    }),
                  ),

                  const SizedBox(height: 20),

                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: selected == 0 || sending
                          ? null
                          : () async {
                              setSheet(() => sending = true);

                              final result = await ApiService.rateHostel(
                                id,
                                selected,
                              );

                              if (!mounted) return;

                              Navigator.pop(sheetContext);

                              if (result != null) {
                                setState(() {
                                   widget.hostel["rating"] = result["rating"];
                                  widget.hostel["ratingVotes"] =
                                      result["ratingVotes"];
                                });
                              }

                              ScaffoldMessenger.of(this.context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    result == null
                                        ? "Could not save rating"
                                        : result["updated"] == true
                                            ? "Your rating was updated"
                                            : "Thanks for rating!",
                                  ),
                                ),
                              );
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: teal,
                        disabledBackgroundColor: teal.withOpacity(0.35),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: sending
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Text(
                              "Submit",
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
  // =====================================
  // IMAGE SECTION
  // =====================================

  Widget imageSection(List<String> images) {
    // ===================================
    // NO IMAGES
    // ===================================

    if (images.isEmpty) {
      return Container(
        width: double.infinity,
        height: 260,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF0F766E), Color(0xFF14B8A6)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.apartment_rounded,
              color: Colors.white54,
              size: 64,
            ),
            SizedBox(height: 10),
            Text(
              "No images available",
              style: TextStyle(
                color: Colors.white70,
                fontSize: 15,
              ),
            ),
          ],
        ),
      );
    }

    // ===================================
    // IMAGE CAROUSEL
    // ===================================

    return SizedBox(
      width: double.infinity,
      height: 260,
      child: Stack(
        children: [

          PageView.builder(
            controller: pageController,
            itemCount: images.length,
            onPageChanged: (index) {
              setState(() {
                currentImageIndex = index;
              });
            },
            itemBuilder: (context, index) {
              final imageUrl = images[index];

              return Stack(
                fit: StackFit.expand,
                children: [

                  // =================================
                  // CLOUDINARY IMAGE
                  // =================================

                  Image.network(
                    imageUrl,
                    fit: BoxFit.cover,

                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) {
                        return child;
                      }

                      return Container(
                        color: const Color(0xFFE5E7EB),
                        child: const Center(
                          child: CircularProgressIndicator(
                            color: teal,
                          ),
                        ),
                      );
                    },

                    errorBuilder: (context, error, stackTrace) {
                      debugPrint(
                        "Hostel image error: $error",
                      );

                      return Container(
                        color: const Color(0xFFE5E7EB),
                        child: const Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.broken_image,
                                color: Colors.black38,
                                size: 50,
                              ),
                              SizedBox(height: 8),
                              Text(
                                "Image unavailable",
                                style: TextStyle(
                                  color: Colors.black45,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),

                  // =================================
                  // DARK GRADIENT
                  // =================================

                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Container(
                      height: 80,
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.black54,
                          ],
                        ),
                      ),
                    ),
                  ),

                  // =================================
                  // IMAGE NUMBER
                  // =================================

                  Positioned(
                    top: MediaQuery.of(context).padding.top + 10,
                    right: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        "${index + 1} / ${images.length}",
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),

          // ===================================
          // DOT INDICATOR
          // ===================================

          if (images.length > 1)
            Positioned(
              left: 0,
              right: 0,
              bottom: 36,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  images.length,
                  (index) {
                    final selected = index == currentImageIndex;

                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: selected ? 22 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: selected ? Colors.white : Colors.white54,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final location = getLocation();

    final images = getImages();

    final facilities = widget.hostel["facilities"] ?? {};

    final whatsapp = widget.hostel["whatsapp"]?.toString() ?? "";

    final address = (widget.hostel["address"] ?? "").toString();

    final category = (widget.hostel["category"] ?? "-").toString();
    final isGirls = category.toLowerCase() == "girls";
    final badgeColor = isGirls ? const Color(0xFFDB2777) : teal;

    // =====================================
    // NO LOCATION
    // =====================================

    if (location == null) {
      return Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: backButton(),
                ),
              ),
              const Expanded(
                child: Center(
                  child: Text(
                    "Location not available",
                    style: TextStyle(
                      color: Colors.black54,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,

      // =====================================
      // STICKY WHATSAPP BUTTON
      // =====================================

      bottomNavigationBar: Container(
        padding: EdgeInsets.fromLTRB(
          20,
          12,
          20,
          12 + MediaQuery.of(context).padding.bottom,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 12,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        child: SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton.icon(
            onPressed: whatsapp.isEmpty ? null : openWhatsApp,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF16A34A),
              foregroundColor: Colors.white,
              disabledBackgroundColor: Colors.grey.shade300,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: const Icon(Icons.chat, size: 20),
            label: const Text(
              "Chat on WhatsApp",
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ),

      // =====================================
      // BODY
      // =====================================

      body: SingleChildScrollView(
        child: Column(
          children: [

            // =================================
            // IMAGE + BACK BUTTON
            // =================================

            Stack(
              children: [
                imageSection(images),

                // ROUNDED OVERLAP
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Container(
                    height: 24,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(24),
                      ),
                    ),
                  ),
                ),

                // BACK BUTTON
                Positioned(
                  top: MediaQuery.of(context).padding.top + 8,
                  left: 12,
                  child: backButton(),
                ),
              ],
            ),

            // =================================
            // CONTENT
            // =================================

            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  // CATEGORY BADGE
                  Container(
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

                  const SizedBox(height: 12),

                  // HOSTEL NAME + RATING (right side)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          (widget.hostel["name"] ?? "No Name").toString(),
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: dark1,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      ratingStars(),
                    ],
                  ),

                  const SizedBox(height: 10),

                  // ADDRESS (from coordinates)
                  if (address.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(top: 2),
                            child: Icon(
                              Icons.location_on_outlined,
                              size: 16,
                              color: Colors.black45,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              address,
                              style: const TextStyle(
                                color: Colors.black54,
                                fontSize: 13,
                                height: 1.3,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                  // RENT
                  RichText(
                    text: TextSpan(
                      children: [
                        TextSpan(
                          text: formatRent(widget.hostel["rent"]),
                          style: const TextStyle(
                            color: amber,
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const TextSpan(
                          text: " / month",
                          style: TextStyle(
                            color: Colors.black45,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // =================================
                  // FACILITIES
                  // =================================

                  sectionTitle("Facilities"),

                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: (facilities as Map).entries.map<Widget>((e) {
                      final active = e.value == true;

                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: active
                              ? teal.withOpacity(0.1)
                              : Colors.grey.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: active ? teal : Colors.grey,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              facilityIcon(e.key.toString()),
                              size: 16,
                              color: active ? teal : Colors.grey,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              capitalize(e.key.toString()),
                              style: TextStyle(
                                color: active ? teal : Colors.grey,
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 24),

                  // =================================
                  // WHATSAPP CARD
                  // =================================

                  GestureDetector(
                    onTap: whatsapp.isEmpty ? null : openWhatsApp,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: bgGrey,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: const BoxDecoration(
                              color: Color(0xFF16A34A),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.chat,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),

                          const SizedBox(width: 12),

                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  "WhatsApp",
                                  style: TextStyle(
                                    color: Colors.black54,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  whatsapp.isEmpty
                                      ? "Not available"
                                      : whatsapp,
                                  style: const TextStyle(
                                    color: dark1,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          if (whatsapp.isNotEmpty)
                            const Icon(
                              Icons.open_in_new,
                              color: Color(0xFF16A34A),
                              size: 20,
                            ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // =================================
                  // LOCATION MAP
                  // =================================

                  sectionTitle("Location Map"),

                  Text(
                    "Latitude: ${widget.hostel["latitude"] ?? '-'}   •   "
                    "Longitude: ${widget.hostel["longitude"] ?? '-'}",
                    style: const TextStyle(
                      color: Colors.black45,
                      fontSize: 12,
                    ),
                  ),

                  const SizedBox(height: 10),

                  SizedBox(
                    height: 240,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: FlutterMap(
                        options: MapOptions(
                          initialCenter: location,
                          initialZoom: 15,
                        ),
                        children: [

                          TileLayer(
                            urlTemplate:
                                "https://tile.openstreetmap.org/{z}/{x}/{y}.png",
                            userAgentPackageName:
                                "com.example.hostel_finder_frontend",
                          ),

                          MarkerLayer(
                            markers: [
                              Marker(
                                point: location,
                                width: 50,
                                height: 50,
                                child: const Icon(
                                  Icons.location_on,
                                  color: Colors.red,
                                  size: 40,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    pageController.dispose();
    super.dispose();
  }
}