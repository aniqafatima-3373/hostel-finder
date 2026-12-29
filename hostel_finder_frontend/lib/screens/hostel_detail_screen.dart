import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'edit_hostel_screen.dart';

class HostelDetailScreen extends StatefulWidget {
  final dynamic hostel;
  final VoidCallback onRefresh;

  const HostelDetailScreen({
    super.key,
    required this.hostel,
    required this.onRefresh,
  });

  @override
  State<HostelDetailScreen> createState() => _HostelDetailScreenState();
}

class _HostelDetailScreenState extends State<HostelDetailScreen> {
  dynamic hostelData;
  bool isLoading = true;

  static const dark1 = Color(0xFF111827);
  static const teal = Color(0xFF0F766E);
  static const amber = Color(0xFFF59E0B);
  static const bgGrey = Color(0xFFF1F5F9);

  @override
  void initState() {
    super.initState();
    fetchHostel();
  }

  Future<void> fetchHostel() async {
    try {
      final data = await ApiService.getHostelById(widget.hostel["id"]);

      setState(() {
        hostelData = data;
        isLoading = false;
      });
    } catch (e) {
      setState(() => isLoading = false);
    }
  }

  Future<void> deleteHostel(BuildContext context) async {
    await ApiService.deleteHostel(widget.hostel["id"]);

    widget.onRefresh();
    Navigator.pop(context);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Hostel deleted")),
    );
  }

  dynamic getValue(Map h, String key) {
    final pending = h["pendingUpdate"];
    if (pending != null && pending[key] != null) {
      return pending[key];
    }
    return h[key];
  }

  // ---------- UI HELPERS ----------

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
    if (n.contains("ac") || n.contains("air")) return Icons.ac_unit;
    if (n.contains("laundry")) return Icons.local_laundry_service;
    if (n.contains("parking")) return Icons.local_parking;
    if (n.contains("security")) return Icons.security;
    if (n.contains("ups") || n.contains("power")) return Icons.bolt;
    return Icons.check_circle_outline;
  }

  Widget infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: teal.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: teal, size: 18),
          ),
          const SizedBox(width: 12),
          Text(
            "$label",
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: Colors.black87,
              fontSize: 14,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(color: Colors.black54, fontSize: 14),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget statusBadge(String status) {
    Color color = status == "approved"
        ? Colors.green
        : status == "pending"
            ? Colors.orange
            : Colors.blue;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color, width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, size: 8, color: color),
          const SizedBox(width: 6),
          Text(
            status.toUpperCase(),
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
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

  // ---------- PHOTOS ----------

  // Shown when there is no photo, or a photo cannot be loaded
  Widget photoPlaceholder() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [teal, Color(0xFF14B8A6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: const Center(
        child: Icon(
          Icons.apartment_rounded,
          color: Colors.white54,
          size: 80,
        ),
      ),
    );
  }

  // Swipe left or right to see all photos of the hostel
  Widget photoGallery(Map h) {
    final value = getValue(h, "images");
    final List images = value is List ? value : [];

    if (images.isEmpty) return photoPlaceholder();

    return PageView.builder(
      itemCount: images.length,
      itemBuilder: (context, index) {
        return Stack(
          fit: StackFit.expand,
          children: [
            Image.network(
              images[index].toString(),
              fit: BoxFit.cover,
              loadingBuilder: (context, child, progress) {
                if (progress == null) return child;

                return const ColoredBox(
                  color: bgGrey,
                  child: Center(
                    child: CircularProgressIndicator(color: teal),
                  ),
                );
              },
              errorBuilder: (context, error, stackTrace) =>
                  photoPlaceholder(),
            ),

            // PHOTO NUMBER, for example 1 / 3
            if (images.length > 1)
              Positioned(
                right: 16,
                bottom: 36,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final h = hostelData ?? widget.hostel;
    final pending = h["pendingUpdate"] ?? {};
    final facilities = h["facilities"] ?? {};

    final category = (pending["category"] ?? h["category"] ?? "-").toString();
    final isGirls = category.toLowerCase() == "girls";
    final badgeColor = isGirls ? const Color(0xFFDB2777) : teal;

    return Scaffold(
      backgroundColor: Colors.white,

      // ================= BOTTOM BAR (EDIT / DELETE) =================
      bottomNavigationBar: isLoading
          ? null
          : Container(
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
              child: Row(
                children: [

                  Expanded(
                    child: SizedBox(
                      height: 50,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: teal,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () async {
                          final result = await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => EditHostelScreen(hostel: h),
                            ),
                          );

                          if (result == true) {
                            await fetchHostel();
                            widget.onRefresh();
                          }
                        },
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: const Text(
                          "Edit",
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(width: 12),

                  Expanded(
                    child: SizedBox(
                      height: 50,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () => deleteHostel(context),
                        icon: const Icon(Icons.delete_outline, size: 18),
                        label: const Text(
                          "Delete",
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

      body: isLoading
          ? const Center(child: CircularProgressIndicator(color: teal))
          : SingleChildScrollView(
              child: Column(
                children: [

                  // ================= HEADER IMAGE AREA =================
                  Stack(
                    children: [
                      SizedBox(
                        height: 240,
                        width: double.infinity,
                        child: photoGallery(h),
                      ),

                      // BACK BUTTON + STATUS BADGE
                      Positioned(
                        top: MediaQuery.of(context).padding.top + 8,
                        left: 12,
                        right: 16,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            GestureDetector(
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
                            ),
                            statusBadge(h["status"] ?? "unknown"),
                          ],
                        ),
                      ),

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
                    ],
                  ),

                  // ================= CONTENT =================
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

                        // NAME
                        Text(
                          (getValue(h, "name") ?? "Hostel Details").toString(),
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: dark1,
                          ),
                        ),

                        const SizedBox(height: 10),

                        // RENT
                        RichText(
                          text: TextSpan(
                            children: [
                              TextSpan(
                                text: formatRent(pending["rent"] ?? h["rent"]),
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

                        const SizedBox(height: 22),

                        // ================= INFORMATION =================
                        Container(
                          padding: const EdgeInsets.fromLTRB(14, 16, 14, 2),
                          decoration: BoxDecoration(
                            color: bgGrey,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            children: [
                              infoRow(
                                Icons.home,
                                "Name",
                                (pending["name"] ?? h["name"] ?? "-")
                                    .toString(),
                              ),
                              infoRow(
                                Icons.money,
                                "Rent",
                                "${pending["rent"] ?? h["rent"] ?? "-"}",
                              ),
                              infoRow(
                                Icons.category,
                                "Category",
                                category,
                              ),
                              infoRow(
                                Icons.phone,
                                "WhatsApp",
                                (pending["whatsapp"] ?? h["whatsapp"] ?? "-")
                                    .toString(),
                              ),
                              infoRow(
                                Icons.location_on,
                                "Latitude",
                                "${pending["latitude"] ?? h["latitude"] ?? "-"}",
                              ),
                              infoRow(
                                Icons.map,
                                "Longitude",
                                "${pending["longitude"] ?? h["longitude"] ?? "-"}",
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 24),

                        // ================= FACILITIES =================
                        sectionTitle("Facilities"),

                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: facilities.entries.map<Widget>((e) {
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
                                    e.key.toString(),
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
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}