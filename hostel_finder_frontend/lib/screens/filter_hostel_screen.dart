import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'filter_detail_screen.dart';

class FilterHostelScreen extends StatefulWidget {
  final String hostelName;
  final String category;
  final String priceRange;
  final List<String> facilities;

  const FilterHostelScreen({
    super.key,
    required this.hostelName,
    required this.category,
    required this.priceRange,
    this.facilities = const [],
  });

  @override
  State<FilterHostelScreen> createState() => _FilterHostelScreenState();
}

class _FilterHostelScreenState extends State<FilterHostelScreen> {
  List<dynamic> hostels = [];
  bool isLoading = true;

  static const teal = Color(0xFF0F766E);
  static const amber = Color(0xFFF59E0B);
  static const bgGrey = Color(0xFFF1F5F9);

  @override
  void initState() {
    super.initState();
    fetchFilteredHostels();
  }

  Future<void> fetchFilteredHostels() async {
    try {
      final data = await ApiService.getHostels();

      List<dynamic> filtered = data;

      // NAME FILTER
      if (widget.hostelName.isNotEmpty) {
        filtered = filtered.where((h) {
          final name = (h["name"] ?? "").toString().toLowerCase();
          return name.contains(widget.hostelName.toLowerCase());
        }).toList();
      }

      // CATEGORY FILTER
      if (widget.category != "All") {
        filtered = filtered.where((h) {
          return (h["category"] ?? "").toString().toLowerCase() ==
              widget.category.toLowerCase();
        }).toList();
      }

      // PRICE FILTER
      if (widget.priceRange != "All") {
        filtered = filtered.where((h) {
          final rent = int.tryParse(h["rent"].toString()) ?? 0;

          switch (widget.priceRange) {
            case "0-5000":
              return rent <= 5000;
            case "5000-10000":
              return rent > 5000 && rent <= 10000;
            case "10000-15000":
              return rent > 10000 && rent <= 15000;
            case "15000+":
              return rent > 15000;
            default:
              return true;
          }
        }).toList();
      }

      // FACILITIES FILTER
      if (widget.facilities.isNotEmpty) {
        filtered = filtered.where((h) {
          final f = h["facilities"];
          if (f is! Map) return false;

          final available = <String, bool>{
            for (final e in f.entries)
              e.key.toString().toLowerCase(): e.value == true,
          };

          return widget.facilities
              .every((name) => available[name.toLowerCase()] == true);
        }).toList();
      }

      setState(() {
        hostels = filtered;
        isLoading = false;
      });
    } catch (e) {
      setState(() => isLoading = false);
    }
  }

  // ---------- UI HELPERS ----------

  String formatRent(dynamic rent) {
    final value = int.tryParse(rent?.toString() ?? '');
    if (value == null) return 'Rs ${rent ?? "0"}';

    final withCommas = value.toString().replaceAllMapped(
          RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (m) => ',',
        );

    return 'Rs $withCommas';
  }

  String capitalize(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  Widget buildCard(dynamic hostel) {
    final category = (hostel["category"] ?? "N/A").toString();
    final isGirls = category.toLowerCase() == "girls";
    final badgeColor = isGirls ? const Color(0xFFDB2777) : teal;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => FilterDetailScreen(hostel: hostel),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // ================= IMAGE AREA =================
            Stack(
              children: [
                Container(
                  height: 130,
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(20),
                    ),
                    gradient: LinearGradient(
                      colors: [Color(0xFF0F766E), Color(0xFF14B8A6)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.apartment_rounded,
                      color: Colors.white54,
                      size: 56,
                    ),
                  ),
                ),

                // CATEGORY BADGE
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

            // ================= INFO =================
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  // NAME
                  Text(
                    hostel["name"] ?? "No Name",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF111827),
                    ),
                  ),

                  const SizedBox(height: 8),

                  // WHATSAPP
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
                          (hostel["whatsapp"] ?? "N/A").toString(),
                          style: const TextStyle(
                            color: Colors.black54,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // RENT + ARROW
                  Row(
                    children: [
                      Expanded(
                        child: RichText(
                          text: TextSpan(
                            children: [
                              TextSpan(
                                text: formatRent(hostel["rent"]),
                                style: const TextStyle(
                                  color: amber,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const TextSpan(
                                text: " / month",
                                style: TextStyle(
                                  color: Colors.black45,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: teal.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.arrow_forward_ios,
                          size: 14,
                          color: teal,
                        ),
                      ),
                    ],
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
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgGrey,
      body: SafeArea(
        child: Column(
          children: [

            // ================= HEADER =================
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(8, 8, 16, 12),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.black87),
                    onPressed: () => Navigator.pop(context),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "Filtered Results",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF111827),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isLoading
                              ? "Searching..."
                              : "${hostels.length} hostels found",
                          style: const TextStyle(
                            color: Colors.black54,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // ================= LIST =================
            Expanded(
              child: isLoading
                  ? const Center(
                      child: CircularProgressIndicator(color: teal),
                    )
                  : hostels.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: teal.withOpacity(0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.search_off_rounded,
                                  size: 44,
                                  color: teal,
                                ),
                              ),
                              const SizedBox(height: 16),
                              const Text(
                                "No hostels found",
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF111827),
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                "Try changing your filters",
                                style: TextStyle(color: Colors.black54),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: hostels.length,
                          itemBuilder: (context, index) {
                            return buildCard(hostels[index]);
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}