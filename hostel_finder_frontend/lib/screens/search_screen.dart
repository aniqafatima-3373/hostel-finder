import 'package:flutter/material.dart';
import 'filter_hostel_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController nameController = TextEditingController();

  String selectedCategory = "All";
  String selectedPrice = "All";
  bool isSearching = false;

  final List<String> categories = ["All", "boys", "girls"];

  final List<String> priceRanges = [
    "All",
    "0-5000",
    "5000-10000",
    "10000-15000",
    "15000+",
  ];

  final List<String> facilityOptions = [
    "WiFi",
    "Mess",
    "Generator",
    "Freezer",
    "Parking",
    "AC",
    "Laundry",
  ];

  final Set<String> selectedFacilities = {};

  static const teal = Color(0xFF0F766E);
  static const bgGrey = Color(0xFFF1F5F9);

  void searchNow() async {
    setState(() => isSearching = true);

    await Future.delayed(const Duration(milliseconds: 500));

    setState(() => isSearching = false);

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FilterHostelScreen(
          hostelName: nameController.text.trim(),
          category: selectedCategory,
          priceRange: selectedPrice,
          facilities: selectedFacilities.toList(),
        ),
      ),
    );
  }

  bool get canSearch =>
      nameController.text.isNotEmpty ||
          selectedCategory != "All" ||
          selectedPrice != "All" ||
          selectedFacilities.isNotEmpty;

  @override
  void dispose() {
    nameController.dispose();
    super.dispose();
  }

  // ---------- UI HELPERS ----------

  String capitalize(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  IconData facilityIcon(String name) {
    switch (name) {
      case "WiFi":
        return Icons.wifi;
      case "Mess":
        return Icons.restaurant;
      case "Generator":
        return Icons.bolt;
      case "Freezer":
        return Icons.kitchen;
      case "Parking":
        return Icons.local_parking;
      case "AC":
        return Icons.ac_unit;
      case "Laundry":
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
          color: Color(0xFF111827),
        ),
      ),
    );
  }

  // Category: segmented control look
  Widget categorySelector() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: bgGrey,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: categories.map((cat) {
          final selected = selectedCategory == cat;

          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() => selectedCategory = cat),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 11),
                decoration: BoxDecoration(
                  color: selected ? teal : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: Text(
                    capitalize(cat),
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
        }).toList(),
      ),
    );
  }

  // Price: teal chips
  Widget priceSelector() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: priceRanges.map((price) {
        final selected = selectedPrice == price;

        return GestureDetector(
          onTap: () => setState(() => selectedPrice = price),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: BoxDecoration(
              color: selected ? teal.withOpacity(0.1) : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: selected ? teal : Colors.grey.shade300,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Text(
              price == "All" ? "All" : "Rs $price",
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: selected ? teal : Colors.black87,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  // Facilities: icon chips (multi select)
  Widget facilitySelector() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: facilityOptions.map((name) {
        final selected = selectedFacilities.contains(name);

        return GestureDetector(
          onTap: () {
            setState(() {
              if (selected) {
                selectedFacilities.remove(name);
              } else {
                selectedFacilities.add(name);
              }
            });
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: selected ? teal : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: selected ? teal : Colors.grey.shade300,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  facilityIcon(name),
                  size: 16,
                  color: selected ? Colors.white : Colors.black54,
                ),
                const SizedBox(width: 6),
                Text(
                  name,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: selected ? Colors.white : Colors.black87,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(
        children: [

          // ================= TAP OUTSIDE TO CLOSE =================
          // (peeche user screen / map thora sa nazar aata hai)
          Expanded(
            flex: 1,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => Navigator.pop(context),
              child: const SizedBox.expand(),
            ),
          ),

          // ================= BOTTOM SHEET =================
          Expanded(
            flex: 5,
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: SafeArea(
                top: false,
                child: Column(
                  children: [

                    // HANDLE
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),

                    // ================= HEADER =================
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 4, 16, 4),
                      child: Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.close,
                                color: Colors.black87),
                            onPressed: () => Navigator.pop(context),
                          ),
                          const Expanded(
                            child: Text(
                              "Search & Filters",
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF111827),
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: () {
                              setState(() {
                                nameController.clear();
                                selectedCategory = "All";
                                selectedPrice = "All";
                                selectedFacilities.clear();
                              });
                            },
                            child: const Text(
                              "Reset",
                              style: TextStyle(
                                color: teal,
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const Divider(height: 1),

                    // ================= BODY =================
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [

                            // 🔍 SEARCH FIELD
                            sectionLabel("Hostel name"),

                            TextField(
                              controller: nameController,
                              onChanged: (_) => setState(() {}),
                              decoration: InputDecoration(
                                hintText: "Search hostel name...",
                                hintStyle: const TextStyle(
                                  color: Colors.black38,
                                  fontSize: 14,
                                ),
                                prefixIcon: const Icon(
                                  Icons.search,
                                  color: Colors.black45,
                                ),
                                filled: true,
                                fillColor: bgGrey,
                                contentPadding:
                                    const EdgeInsets.symmetric(vertical: 14),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: BorderSide.none,
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: const BorderSide(
                                    color: teal,
                                    width: 1.5,
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(height: 24),

                            // CATEGORY
                            sectionLabel("Hostel category"),
                            categorySelector(),

                            const SizedBox(height: 24),

                            // PRICE RANGE
                            sectionLabel("Monthly rent range"),
                            priceSelector(),

                            const SizedBox(height: 24),

                            // FACILITIES
                            sectionLabel("Facilities"),
                            facilitySelector(),
                          ],
                        ),
                      ),
                    ),

                    // ================= SEARCH BUTTON =================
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
                          onPressed:
                              canSearch && !isSearching ? searchNow : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: teal,
                            disabledBackgroundColor: teal.withOpacity(0.35),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: isSearching
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text(
                                  "Search",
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
            ),
          ),
        ],
      ),
    );
  }
}