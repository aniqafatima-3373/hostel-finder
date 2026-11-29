
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../widgets/reviews_section.dart';

class FilterDetailScreen extends StatefulWidget {
  final dynamic hostel;

  const FilterDetailScreen({
    super.key,
    required this.hostel,
  });

  @override
  State<FilterDetailScreen> createState() =>
      _FilterDetailScreenState();
}

class _FilterDetailScreenState
    extends State<FilterDetailScreen> {

  final PageController pageController =
      PageController();

  int currentImageIndex = 0;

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
    String phone =
        widget.hostel["whatsapp"]?.toString() ?? "";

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
  // IMAGE SECTION
  // =====================================

  Widget imageSection(List<String> images) {
    // ===================================
    // NO IMAGES
    // ===================================

    if (images.isEmpty) {
      return Container(
        width: double.infinity,
        height: 220,
        decoration: BoxDecoration(
          color: const Color(0xFF1F2937),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Column(
          mainAxisAlignment:
              MainAxisAlignment.center,
          children: [
            Icon(
              Icons.image_not_supported,
              color: Colors.white54,
              size: 55,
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

    return Column(
      children: [

        SizedBox(
          width: double.infinity,
          height: 240,
          child: ClipRRect(
            borderRadius:
                BorderRadius.circular(16),

            child: PageView.builder(
              controller:
                  pageController,

              itemCount:
                  images.length,

              onPageChanged: (index) {
                setState(() {
                  currentImageIndex =
                      index;
                });
              },

              itemBuilder:
                  (context, index) {

                final imageUrl =
                    images[index];

                return Stack(
                  fit: StackFit.expand,
                  children: [

                    // =================================
                    // CLOUDINARY IMAGE
                    // =================================

                    Image.network(
                      imageUrl,
                      fit: BoxFit.cover,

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
                          color:
                              const Color(
                            0xFF1F2937,
                          ),

                          child:
                              const Center(
                            child:
                                CircularProgressIndicator(
                              color:
                                  Colors.white,
                            ),
                          ),
                        );
                      },

                      errorBuilder:
                          (
                        context,
                        error,
                        stackTrace,
                      ) {
                        debugPrint(
                          "Hostel image error: $error",
                        );

                        return Container(
                          color:
                              const Color(
                            0xFF1F2937,
                          ),

                          child:
                              const Center(
                            child:
                                Column(
                              mainAxisAlignment:
                                  MainAxisAlignment
                                      .center,
                              children: [

                                Icon(
                                  Icons
                                      .broken_image,
                                  color:
                                      Colors.white54,
                                  size: 50,
                                ),

                                SizedBox(
                                  height: 8,
                                ),

                                Text(
                                  "Image unavailable",
                                  style:
                                      TextStyle(
                                    color:
                                        Colors.white70,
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

                      child:
                          Container(
                        height: 70,

                        decoration:
                            const BoxDecoration(
                          gradient:
                              LinearGradient(
                            begin:
                                Alignment
                                    .topCenter,
                            end:
                                Alignment
                                    .bottomCenter,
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
                      top: 12,
                      right: 12,

                      child:
                          Container(
                        padding:
                            const EdgeInsets
                                .symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),

                        decoration:
                            BoxDecoration(
                          color:
                              Colors.black54,

                          borderRadius:
                              BorderRadius
                                  .circular(
                            20,
                          ),
                        ),

                        child: Text(
                          "${index + 1} / ${images.length}",

                          style:
                              const TextStyle(
                            color:
                                Colors.white,
                            fontSize: 12,
                            fontWeight:
                                FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),

        // ===================================
        // DOT INDICATOR
        // ===================================

        if (images.length > 1)
          Padding(
            padding:
                const EdgeInsets.only(
              top: 10,
            ),

            child: Row(
              mainAxisAlignment:
                  MainAxisAlignment.center,

              children:
                  List.generate(
                images.length,
                (index) {

                  final selected =
                      index ==
                          currentImageIndex;

                  return AnimatedContainer(
                    duration:
                        const Duration(
                      milliseconds: 200,
                    ),

                    margin:
                        const EdgeInsets
                            .symmetric(
                      horizontal: 4,
                    ),

                    width:
                        selected
                            ? 22
                            : 8,

                    height: 8,

                    decoration:
                        BoxDecoration(
                      color: selected
                          ? Colors.white
                          : Colors.white38,

                      borderRadius:
                          BorderRadius
                              .circular(
                        10,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {

    final location =
        getLocation();

    final images =
        getImages();

    final facilities =
        widget.hostel["facilities"] ?? {};

    final whatsapp =
        widget.hostel["whatsapp"]
                ?.toString() ??
            "";

    return Scaffold(
      backgroundColor:
          const Color(0xFF0F172A),

      // =====================================
      // APP BAR
      // =====================================

      appBar: AppBar(
        backgroundColor:
            const Color(0xFF111827),

        title: Text(
          widget.hostel["name"] ??
              "Hostel Details",

          style:
              const TextStyle(
            color: Colors.white,
          ),
        ),

        iconTheme:
            const IconThemeData(
          color: Colors.white,
        ),

        centerTitle: true,
      ),

      // =====================================
      // BODY
      // =====================================

      body: location == null
          ? const Center(
              child: Text(
                "Location not available",

                style: TextStyle(
                  color:
                      Colors.white70,
                  fontSize: 16,
                ),
              ),
            )

          : Column(
              children: [

                // =================================
                // SCROLLABLE DETAILS
                // =================================

                Expanded(
                  child:
                      SingleChildScrollView(
                    padding:
                        const EdgeInsets
                            .all(12),

                    child: Column(
                      children: [

                        // =================================
                        // IMAGE SECTION
                        // =================================

                        imageSection(
                          images,
                        ),

                        const SizedBox(
                          height: 14,
                        ),

                        // =================================
                        // INFO CARD
                        // =================================

                        Container(
                          width:
                              double.infinity,

                          padding:
                              const EdgeInsets
                                  .all(16),

                          decoration:
                              BoxDecoration(
                            gradient:
                                const LinearGradient(
                              colors: [
                                Color(
                                  0xFF111827,
                                ),
                                Color(
                                  0xFF374151,
                                ),
                              ],
                            ),

                            borderRadius:
                                BorderRadius
                                    .circular(
                              16,
                            ),
                          ),

                          child:
                              Column(
                            crossAxisAlignment:
                                CrossAxisAlignment
                                    .start,

                            children: [

                              // ===============================
                              // HOSTEL NAME
                              // ===============================

                              Text(
                                widget.hostel[
                                        "name"] ??
                                    "No Name",

                                style:
                                    const TextStyle(
                                  fontSize:
                                      22,
                                  fontWeight:
                                      FontWeight
                                          .bold,
                                  color:
                                      Colors.white,
                                ),
                              ),

                              // ===============================
                              // RATING
                              // ===============================

                              if (((widget.hostel["ratingCount"] as num?) ?? 0) > 0)
                                Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.star_rounded,
                                        color: Color(0xFFF59E0B),
                                        size: 18,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        "${widget.hostel["ratingAvg"]} (${widget.hostel["ratingCount"]} reviews)",
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                              const SizedBox(
                                height: 10,
                              ),

                              // ===============================
                              // ADDRESS (from coordinates)
                              // ===============================

                              if ((widget.hostel["address"] ?? "").toString().isNotEmpty)
                                _info(
                                  "Address",
                                  widget.hostel["address"],
                                ),

                              // ===============================
                              // CATEGORY
                              // ===============================

                              _info(
                                "Category",
                                widget.hostel[
                                    "category"],
                              ),

                              // ===============================
                              // RENT
                              // ===============================

                              _info(
                                "Rent",
                                "Rs ${widget.hostel["rent"]}",
                              ),

                              const SizedBox(
                                height: 4,
                              ),

                              // ===============================
                              // LATITUDE
                              // ===============================

                              _info(
                                "Latitude",
                                widget.hostel[
                                    "latitude"],
                              ),

                              // ===============================
                              // LONGITUDE
                              // ===============================

                              _info(
                                "Longitude",
                                widget.hostel[
                                    "longitude"],
                              ),

                              const SizedBox(
                                height: 10,
                              ),

                              // ===============================
                              // FACILITIES
                              // ===============================

                              const Text(
                                "Facilities",

                                style:
                                    TextStyle(
                                  color:
                                      Colors.white,
                                  fontSize:
                                      14,
                                  fontWeight:
                                      FontWeight
                                          .bold,
                                ),
                              ),

                              const SizedBox(
                                height: 8,
                              ),

                              Wrap(
                                spacing: 8,
                                runSpacing: 8,

                                children:
                                    (facilities
                                            as Map)
                                        .entries
                                        .map<
                                            Widget>(
                                  (e) {

                                    final active =
                                        e.value ==
                                            true;

                                    return Container(
                                      padding:
                                          const EdgeInsets
                                              .symmetric(
                                        horizontal:
                                            10,
                                        vertical:
                                            6,
                                      ),

                                      decoration:
                                          BoxDecoration(
                                        color: active
                                            ? Colors
                                                .green
                                                .withOpacity(
                                                0.2,
                                              )
                                            : Colors
                                                .grey
                                                .withOpacity(
                                                0.2,
                                              ),

                                        borderRadius:
                                            BorderRadius
                                                .circular(
                                          20,
                                        ),

                                        border:
                                            Border.all(
                                          color: active
                                              ? Colors
                                                  .green
                                              : Colors
                                                  .grey,
                                        ),
                                      ),

                                      child:
                                          Text(
                                        e.key
                                            .toString(),

                                        style:
                                            TextStyle(
                                          color: active
                                              ? Colors
                                                  .green
                                              : Colors
                                                  .grey,

                                          fontWeight:
                                              FontWeight
                                                  .w600,
                                        ),
                                      ),
                                    );
                                  },
                                ).toList(),
                              ),

                              const SizedBox(
                                height: 16,
                              ),

                              // ===============================
                              // WHATSAPP
                              // ===============================

                              GestureDetector(
                                onTap:
                                    whatsapp
                                            .isEmpty
                                        ? null
                                        : openWhatsApp,

                                child:
                                    Container(
                                  width:
                                      double.infinity,

                                  padding:
                                      const EdgeInsets
                                          .symmetric(
                                    horizontal:
                                        10,
                                    vertical:
                                        8,
                                  ),

                                  decoration:
                                      BoxDecoration(
                                    color: Colors
                                        .green
                                        .withOpacity(
                                      0.12,
                                    ),

                                    borderRadius:
                                        BorderRadius
                                            .circular(
                                      10,
                                    ),

                                    border:
                                        Border.all(
                                      color: Colors
                                          .green
                                          .withOpacity(
                                        0.35,
                                      ),
                                    ),
                                  ),

                                  child:
                                      Row(
                                    children: [

                                      Container(
                                        width:
                                            32,
                                        height:
                                            32,

                                        decoration:
                                            const BoxDecoration(
                                          color:
                                              Colors.green,
                                          shape:
                                              BoxShape
                                                  .circle,
                                        ),

                                        child:
                                            const Icon(
                                          Icons
                                              .chat,
                                          color:
                                              Colors.white,
                                          size:
                                              18,
                                        ),
                                      ),

                                      const SizedBox(
                                        width:
                                            10,
                                      ),

                                      Expanded(
                                        child:
                                            Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment
                                                  .start,

                                          children: [

                                            const Text(
                                              "WhatsApp",

                                              style:
                                                  TextStyle(
                                                color:
                                                    Colors.white70,
                                                fontSize:
                                                    12,
                                              ),
                                            ),

                                            const SizedBox(
                                              height:
                                                  2,
                                            ),

                                            Text(
                                              whatsapp
                                                      .isEmpty
                                                  ? "Not available"
                                                  : whatsapp,

                                              style:
                                                  const TextStyle(
                                                color:
                                                    Colors.white,
                                                fontSize:
                                                    14,
                                                fontWeight:
                                                    FontWeight
                                                        .w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),

                                      if (whatsapp
                                          .isNotEmpty)
                                        const Icon(
                                          Icons
                                              .open_in_new,
                                          color:
                                              Colors.green,
                                          size:
                                              20,
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(
                          height: 16,
                        ),

                        // =================================
                        // MAP TITLE
                        // =================================

                        const Align(
                          alignment:
                              Alignment
                                  .centerLeft,

                          child:
                              Text(
                            "Location Map",

                            style:
                                TextStyle(
                              color:
                                  Colors.white,
                              fontSize:
                                  16,
                              fontWeight:
                                  FontWeight
                                      .bold,
                            ),
                          ),
                        ),

                        const SizedBox(
                          height: 8,
                        ),

                        // =================================
                        // MAP
                        // =================================

                        SizedBox(
                          height: 300,

                          child:
                              ClipRRect(
                            borderRadius:
                                BorderRadius
                                    .circular(
                              16,
                            ),

                            child:
                                FlutterMap(
                              options:
                                  MapOptions(
                                initialCenter:
                                    location,

                                initialZoom:
                                    15,
                              ),

                              children: [

                                // =========================
                                // MAP
                                // =========================

                                TileLayer(
                                  urlTemplate:
                                      "https://tile.openstreetmap.org/{z}/{x}/{y}.png",

                                  userAgentPackageName:
                                      "com.example.hostel_finder_frontend",
                                ),

                                // =========================
                                // MARKER
                                // =========================

                                MarkerLayer(
                                  markers: [

                                    Marker(
                                      point:
                                          location,

                                      width:
                                          50,

                                      height:
                                          50,

                                      child:
                                          const Icon(
                                        Icons
                                            .location_on,

                                        color:
                                            Colors.red,

                                        size:
                                            40,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(
                          height: 16,
                        ),

                        // =================================
                        // STUDENT REVIEWS
                        // =================================

                        if (widget.hostel["id"] != null)
                          ReviewsSection(
                            hostelId: widget.hostel["id"].toString(),
                          ),

                        const SizedBox(
                          height: 20,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  // =====================================
  // INFO WIDGET
  // =====================================

  Widget _info(
    String title,
    dynamic value,
  ) {
    return Padding(
      padding:
          const EdgeInsets.only(
        bottom: 6,
      ),

      child: Text(
        "$title: ${value ?? '-'}",

        style:
            const TextStyle(
          color: Colors.white70,
          fontSize: 14,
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

