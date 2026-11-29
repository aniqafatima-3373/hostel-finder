import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../services/api_service.dart';
import 'search_screen.dart';
import 'provider_auth_screen.dart';
import 'filter_detail_screen.dart';
import 'student_auth_screen.dart';

class UserScreen extends StatefulWidget {
  const UserScreen({super.key});

  @override
  State<UserScreen> createState() => _UserScreenState();
}

class _UserScreenState extends State<UserScreen> {
  List hostels = [];
  List filteredHostels = [];

  bool mapReady = false;

  static const teal = Color(0xFF0F766E);
  static const amber = Color(0xFFF59E0B);

  @override
  void initState() {
    super.initState();
    fetchHostels();
  }

  // =====================================
  // FETCH ALL APPROVED HOSTELS
  // =====================================
  Future<void> fetchHostels() async {
    try {
      final data = await ApiService.getHostels();

      if (!mounted) return;

      setState(() {
        hostels = data;
        filteredHostels = List.from(data);
        mapReady = true;
      });
    } catch (e) {
      print("Error fetching hostels: $e");

      if (!mounted) return;

      setState(() {
        mapReady = true;
      });
    }
  }

  // =====================================
  // GET LAT LNG
  // =====================================
  LatLng? getLatLng(dynamic hostel) {
    final lat = double.tryParse(
      hostel['latitude']?.toString() ?? '',
    );

    final lng = double.tryParse(
      hostel['longitude']?.toString() ?? '',
    );

    if (lat == null || lng == null) {
      return null;
    }

    return LatLng(lat, lng);
  }

  // =====================================
  // OPEN HOSTEL DETAILS
  // =====================================
  void openHostelDetails(dynamic hostel) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => FilterDetailScreen(
          hostel: hostel,
        ),
      ),
    );
  }

  // =====================================
  // FORMAT RENT  (8000 -> Rs 8,000)
  // =====================================
  String formatRent(dynamic rent) {
    final value = int.tryParse(rent?.toString() ?? '');
    if (value == null) return 'N/A';

    final withCommas = value.toString().replaceAllMapped(
          RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (m) => ',',
        );

    return 'Rs $withCommas';
  }

  String capitalize(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  // =====================================
  // BUILD MAP MARKERS (PRICE TAGS)
  // =====================================
  List<Marker> buildMarkers() {
    return filteredHostels
        .map((hostel) {
          final position = getLatLng(hostel);

          if (position == null) {
            return null;
          }

          return Marker(
            point: position,

            // Marker size
            width: 110,
            height: 50,

            child: GestureDetector(
              // =====================================
              // CLICK MARKER
              // =====================================
              onTap: () {
                openHostelDetails(hostel);
              },

              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [

                  // =====================================
                  // PRICE TAG
                  // =====================================
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),

                    decoration: BoxDecoration(
                      color: teal,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white, width: 2),

                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.25),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),

                    child: Text(
                      formatRent(hostel['rent']),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,

                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),

                  // =====================================
                  // POINTER
                  // =====================================
                  const Icon(
                    Icons.arrow_drop_down,
                    color: teal,
                    size: 22,
                  ),
                ],
              ),
            ),
          );
        })
        .whereType<Marker>()
        .toList();
  }

  // =====================================
  // OPEN SEARCH SCREEN
  // =====================================
  Future<void> openSearchScreen() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const SearchScreen(),
      ),
    );
  }

  // =====================================
  // OPEN PROVIDER LOGIN
  // =====================================
  void openProviderLogin() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ProviderAuthScreen(),
      ),
    );
  }

  // =====================================
  // STUDENT ACCOUNT (login / logout)
  // =====================================
  Future<void> openStudentAccount() async {
    final profile = await ApiService.getStudentProfile();

    if (!mounted) return;

    if (profile == null) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const StudentAuthScreen(),
        ),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.school_rounded, color: teal, size: 40),
              const SizedBox(height: 8),
              Text(
                profile["name"]?.toString() ?? "Student",
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              Text(
                profile["email"]?.toString() ?? "",
                style: const TextStyle(color: Colors.black54),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.logout),
                  label: const Text("Log out"),
                  onPressed: () async {
                    await FirebaseAuth.instance.signOut();
                    if (sheetContext.mounted) Navigator.pop(sheetContext);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // =====================================
  // HOSTEL CARD IMAGE (for bottom list)
  // =====================================
  Widget hostelThumb(dynamic hostel) {
    final images = hostel['images'] is List ? hostel['images'] as List : [];

    Widget placeholder() {
      return Container(
        width: 90,
        height: 90,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF0F766E), Color(0xFF14B8A6)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: const Icon(
          Icons.apartment_rounded,
          color: Colors.white54,
          size: 36,
        ),
      );
    }

    if (images.isEmpty) {
      return placeholder();
    }

    return Image.network(
      images.first.toString(),
      width: 90,
      height: 90,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) => placeholder(),
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;

        return Container(
          width: 90,
          height: 90,
          color: Colors.grey.shade200,
          child: const Center(
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: teal,
            ),
          ),
        );
      },
    );
  }

  // =====================================
  // HOSTEL CARD (bottom list)
  // =====================================
  Widget hostelListCard(dynamic hostel) {
    final name = hostel['name']?.toString() ?? 'Hostel';
    final category = (hostel['category'] ?? 'N/A').toString();
    final isGirls = category.toLowerCase() == 'girls';
    final badgeColor = isGirls ? const Color(0xFFDB2777) : teal;

    return GestureDetector(
      onTap: () {
        openHostelDetails(hostel);
      },
      child: Container(
        width: 270,
        margin: const EdgeInsets.only(right: 12),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [

            // IMAGE
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: hostelThumb(hostel),
            ),

            const SizedBox(width: 10),

            // INFO
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [

                  // CATEGORY BADGE
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: badgeColor,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      capitalize(category),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),

                  const SizedBox(height: 6),

                  // NAME
                  Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF111827),
                    ),
                  ),

                  const SizedBox(height: 6),

                  // RATING
                  if (((hostel['ratingCount'] as num?) ?? 0) > 0)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        children: [
                          const Icon(Icons.star_rounded, color: amber, size: 15),
                          const SizedBox(width: 2),
                          Text(
                            "${hostel['ratingAvg']} (${hostel['ratingCount']})",
                            style: const TextStyle(fontSize: 12, color: Colors.black54),
                          ),
                        ],
                      ),
                    ),
                  // RENT
                  Text(
                    "${formatRent(hostel['rent'])} / month",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: amber,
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

  // =====================================
  // BOTTOM HOSTEL LIST PANEL
  // =====================================
  Widget bottomHostelPanel() {
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: Container(
        padding: EdgeInsets.fromLTRB(
          16,
          10,
          0,
          14 + MediaQuery.of(context).padding.bottom,
        ),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(24),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.15),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // HANDLE
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(right: 16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            const SizedBox(height: 12),

            // TITLE
            Text(
              "${filteredHostels.length} hostels near you",
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: Color(0xFF111827),
              ),
            ),

            const SizedBox(height: 10),

            // HORIZONTAL LIST
            SizedBox(
              height: 106,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: filteredHostels.length,
                itemBuilder: (context, index) {
                  return hostelListCard(filteredHostels[index]);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =====================================
  // UI
  // =====================================
  @override
  Widget build(BuildContext context) {
    return Scaffold(

      // =====================================
      // BODY
      // =====================================
      body: !mapReady

          // Loading
          ? const Center(
              child: CircularProgressIndicator(color: teal),
            )

          : Stack(
              children: [

                // =====================================
                // MAP
                // =====================================
                FlutterMap(
                  options: const MapOptions(
                    initialCenter: LatLng(
                      30.0409,
                      72.3528,
                    ),

                    initialZoom: 13,
                  ),

                  children: [

                    // =====================================
                    // OPEN STREET MAP
                    // =====================================
                    TileLayer(
                      urlTemplate:
                          "https://tile.openstreetmap.org/{z}/{x}/{y}.png",

                      userAgentPackageName:
                          "com.example.hostel_finder_frontend",

                      tileProvider:
                          NetworkTileProvider(),

                      maxZoom: 19,

                      keepBuffer: 5,
                    ),

                    // =====================================
                    // HOSTEL MARKERS
                    // =====================================
                    MarkerLayer(
                      markers: buildMarkers(),
                    ),
                  ],
                ),

                // =====================================
                // FLOATING SEARCH BAR + PROVIDER BUTTON
                // =====================================
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: Row(
                      children: [

                        // =====================================
                        // SEARCH BAR
                        // =====================================
                        Expanded(
                          child: GestureDetector(
                            onTap: openSearchScreen,
                            child: Container(
                              height: 50,
                              padding: const EdgeInsets.only(
                                left: 14,
                                right: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(30),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.2),
                                    blurRadius: 10,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.search,
                                    color: Colors.black54,
                                  ),
                                  const SizedBox(width: 10),
                                  const Expanded(
                                    child: Text(
                                      "Search hostels near you",
                                      style: TextStyle(
                                        color: Colors.black45,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: const BoxDecoration(
                                      color: teal,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.tune,
                                      color: Colors.white,
                                      size: 18,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(width: 10),

                        // =====================================
                        // STUDENT ACCOUNT BUTTON
                        // =====================================
                        GestureDetector(
                          onTap: openStudentAccount,
                          child: Container(
                            height: 50,
                            width: 50,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.2),
                                  blurRadius: 10,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.school_outlined,
                              color: teal,
                            ),
                          ),
                        ),

                        const SizedBox(width: 10),

                        // =====================================
                        // PROVIDER LOGIN BUTTON
                        // =====================================
                        GestureDetector(
                          onTap: openProviderLogin,
                          child: Container(
                            height: 50,
                            width: 50,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.2),
                                  blurRadius: 10,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.person_outline,
                              color: teal,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // =====================================
                // BOTTOM HOSTEL LIST
                // =====================================
                if (filteredHostels.isNotEmpty) bottomHostelPanel(),
              ],
            ),
    );
  }
}