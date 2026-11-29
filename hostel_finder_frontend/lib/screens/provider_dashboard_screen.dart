import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'provider_screen.dart';
import '../services/api_service.dart';
import 'hostel_detail_screen.dart';

class ProviderDashboardScreen extends StatefulWidget {
  const ProviderDashboardScreen({super.key});

  @override
  State<ProviderDashboardScreen> createState() =>
      _ProviderDashboardScreenState();
}

class _ProviderDashboardScreenState
    extends State<ProviderDashboardScreen> {
  // ======================================================
  // HOSTEL LISTS
  // ======================================================

  List<Map<String, dynamic>> myHostels = [];
  List<Map<String, dynamic>> approved = [];
  List<Map<String, dynamic>> pending = [];
  List<Map<String, dynamic>> updatePending = [];

  bool isLoading = true;
  String? errorMessage;

  // ======================================================
  // CURRENT USER
  // ======================================================

  User? get currentUser => FirebaseAuth.instance.currentUser;

  // ======================================================
  // COUNTS
  // ======================================================

  int get approvedCount => approved.length;
  int get pendingCount => pending.length;
  int get updatePendingCount => updatePending.length;

  // ======================================================
  // COLORS
  // ======================================================

  static const dark1 = Color(0xFF111827);
  static const teal = Color(0xFF0F766E);
  static const tealDark = Color(0xFF115E59);
  static const bgGrey = Color(0xFFF1F5F9);

  // ======================================================
  // INIT
  // ======================================================

  @override
  void initState() {
    super.initState();
    fetchMyHostels();
  }

  // ======================================================
  // FETCH PROVIDER HOSTELS
  // ======================================================

  Future<void> fetchMyHostels() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final email = currentUser?.email ?? "";

      print("====================================");
      print("PROVIDER DASHBOARD");
      print("Provider email: $email");
      print("Fetching provider hostels...");
      print("====================================");

      // --------------------------------------------------
      // CHECK LOGIN
      // --------------------------------------------------

      if (email.isEmpty) {
        throw Exception("No provider email found.");
      }

      // --------------------------------------------------
      // GET HOSTELS FROM BACKEND
      // --------------------------------------------------

      final data = await ApiService.getMyHostels(email);

      print("====================================");
      print("MY HOSTELS RESPONSE:");
      print(data);
      print("====================================");

      // --------------------------------------------------
      // CONVERT DATA
      // --------------------------------------------------

      final List<Map<String, dynamic>> hostels =
          data.map<Map<String, dynamic>>((hostel) {
        return Map<String, dynamic>.from(hostel);
      }).toList();

      // --------------------------------------------------
      // SEPARATE BY STATUS
      // --------------------------------------------------

      final List<Map<String, dynamic>> approvedList =
          hostels.where((hostel) {
        final status =
            hostel["status"]?.toString().toLowerCase().trim();

        print(
          "Hostel: ${hostel["name"]} | Status: $status",
        );

        return status == "approved";
      }).toList();

      final List<Map<String, dynamic>> pendingList =
          hostels.where((hostel) {
        final status =
            hostel["status"]?.toString().toLowerCase().trim();

        return status == "pending";
      }).toList();

      final List<Map<String, dynamic>> updatePendingList =
          hostels.where((hostel) {
        final status =
            hostel["status"]?.toString().toLowerCase().trim();

        return status == "update_pending" ||
            status == "pending_update";
      }).toList();

      print("====================================");
      print("Approved: ${approvedList.length}");
      print("Pending: ${pendingList.length}");
      print("Update Pending: ${updatePendingList.length}");
      print("====================================");

      if (!mounted) return;

      setState(() {
        myHostels = hostels;
        approved = approvedList;
        pending = pendingList;
        updatePending = updatePendingList;
        isLoading = false;
      });
    } catch (e) {
      print("====================================");
      print("ERROR FETCHING HOSTELS");
      print(e);
      print("====================================");

      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = e.toString();
      });
    }
  }

  // ======================================================
  // DELETE HOSTEL
  // ======================================================

  Future<void> deleteHostel(String id) async {
    try {
      await ApiService.deleteHostel(id);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Hostel deleted successfully"),
        ),
      );

      await fetchMyHostels();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Delete failed: $e"),
        ),
      );
    }
  }

  // ======================================================
  // LOGOUT
  // ======================================================

  Future<void> logout() async {
    await FirebaseAuth.instance.signOut();

    if (!mounted) return;

    Navigator.pop(context);
  }

  // ======================================================
  // OPEN ADD HOSTEL
  // ======================================================

  Future<void> openAddHostelScreen() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const ProviderScreen(),
      ),
    );

    // Refresh dashboard after adding hostel
    await fetchMyHostels();
  }

  // ======================================================
  // BUILD
  // ======================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgGrey,
      body: Column(
        children: [

          // ==================================================
          // TEAL HEADER + STAT CARDS
          // ==================================================

          Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [teal, tealDark],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.vertical(
                bottom: Radius.circular(28),
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 12, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                    // TITLE ROW
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                "Hostel Owner Portal",
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                "Welcome back",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                currentUser?.email ?? "Provider",
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: logout,
                          icon: const Icon(
                            Icons.logout,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 18),

                    // STAT CARDS
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Row(
                        children: [
                          _statCard(
                            "Approved",
                            approvedCount,
                            Colors.green,
                          ),
                          const SizedBox(width: 10),
                          _statCard(
                            "Pending",
                            pendingCount,
                            Colors.orange,
                          ),
                          const SizedBox(width: 10),
                          _statCard(
                            "Updates",
                            updatePendingCount,
                            Colors.blue,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ==================================================
          // MAIN CONTENT
          // ==================================================

          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: _buildContent(),
            ),
          ),
        ],
      ),

      // ======================================================
      // ADD HOSTEL BUTTON
      // ======================================================

      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: teal,
        elevation: 4,
        onPressed: openAddHostelScreen,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text(
          "Add Hostel",
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  // ======================================================
  // CONTENT
  // ======================================================

  Widget _buildContent() {
    // ------------------------------------------------------
    // LOADING
    // ------------------------------------------------------

    if (isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: teal),
      );
    }

    // ------------------------------------------------------
    // ERROR
    // ------------------------------------------------------

    if (errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.error_outline,
                  size: 40,
                  color: Colors.red,
                ),
              ),

              const SizedBox(height: 15),

              const Text(
                "Unable to load hostels",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: dark1,
                ),
              ),

              const SizedBox(height: 10),

              Text(
                errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.grey,
                ),
              ),

              const SizedBox(height: 20),

              ElevatedButton(
                onPressed: fetchMyHostels,
                style: ElevatedButton.styleFrom(
                  backgroundColor: teal,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text("Retry"),
              ),
            ],
          ),
        ),
      );
    }

    // ------------------------------------------------------
    // NO HOSTELS
    // ------------------------------------------------------

    if (myHostels.isEmpty) {
      return RefreshIndicator(
        color: teal,
        onRefresh: fetchMyHostels,

        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),

          children: [
            const SizedBox(height: 80),

            Center(
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: teal.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.home_work_outlined,
                  size: 54,
                  color: teal,
                ),
              ),
            ),

            const SizedBox(height: 18),

            const Center(
              child: Text(
                "You haven't added any hostels yet.",
                style: TextStyle(
                  color: dark1,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),

            const SizedBox(height: 8),

            const Center(
              child: Text(
                "Tap + to add your first hostel.",
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      );
    }

    // ------------------------------------------------------
    // HOSTEL LIST
    // ------------------------------------------------------

    return RefreshIndicator(
      color: teal,
      onRefresh: fetchMyHostels,

      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 90),

        children: [
          _section(
            "Approved Hostels",
            approved,
            Colors.green,
          ),

          _section(
            "Pending Hostels",
            pending,
            Colors.orange,
          ),

          _section(
            "Update Requests",
            updatePending,
            Colors.blue,
          ),
        ],
      ),
    );
  }

  // ======================================================
  // STAT CARD
  // ======================================================

  Widget _statCard(
    String title,
    int count,
    Color color,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),

        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.15),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),

        child: Column(
          children: [
            Text(
              "$count",
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),

            const SizedBox(height: 2),

            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.circle,
                  color: color,
                  size: 8,
                ),
                const SizedBox(width: 5),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.black54,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ======================================================
  // SECTION
  // ======================================================

  Widget _section(
    String title,
    List<Map<String, dynamic>> list,
    Color color,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        // --------------------------------------------------
        // SECTION TITLE
        // --------------------------------------------------

        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),

          child: Row(
            children: [
              Icon(
                title == "Approved Hostels"
                    ? Icons.check_circle
                    : title == "Pending Hostels"
                        ? Icons.pending
                        : Icons.update,

                color: color,
                size: 20,
              ),

              const SizedBox(width: 8),

              Text(
                title,

                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: dark1,
                ),
              ),

              const SizedBox(width: 8),

              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  "${list.length}",
                  style: TextStyle(
                    color: color,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),

        // --------------------------------------------------
        // EMPTY SECTION
        // --------------------------------------------------

        if (list.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),

            child: Text(
              "No data available",

              style: TextStyle(
                color: Colors.grey.shade500,
                fontSize: 13,
              ),
            ),
          ),

        // --------------------------------------------------
        // HOSTELS
        // --------------------------------------------------

        ...list.map(
          (hostel) {
            final String id = hostel["id"]?.toString() ?? "";

            final String name =
                hostel["name"]?.toString() ?? "No Name";

            final String status =
                hostel["status"]?.toString() ?? "unknown";

            // Get images
            final List images =
                hostel["images"] is List ? hostel["images"] : [];

            return GestureDetector(
              // ------------------------------------------------
              // OPEN DETAIL
              // ------------------------------------------------

              onTap: () {
                Navigator.push(
                  context,

                  MaterialPageRoute(
                    builder: (_) => HostelDetailScreen(
                      hostel: hostel,
                      onRefresh: fetchMyHostels,
                    ),
                  ),
                );
              },

              child: Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(10),

                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.06),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),

                child: Row(
                  children: [

                    // ------------------------------------------------
                    // HOSTEL IMAGE
                    // ------------------------------------------------

                    _hostelImage(images),

                    const SizedBox(width: 12),

                    // ------------------------------------------------
                    // NAME + STATUS
                    // ------------------------------------------------

                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: dark1,
                            ),
                          ),

                          const SizedBox(height: 8),

                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: color.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              "Status: $status",
                              style: TextStyle(
                                color: color,
                                fontWeight: FontWeight.w600,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // ------------------------------------------------
                    // ARROW
                    // ------------------------------------------------

                    const Icon(
                      Icons.arrow_forward_ios,
                      size: 14,
                      color: Colors.black38,
                    ),

                    const SizedBox(width: 4),
                  ],
                ),
              ),
            );
          },
        ).toList(),
      ],
    );
  }

  // ======================================================
  // HOSTEL IMAGE
  // ======================================================

  Widget _hostelImage(List images) {
    if (images.isEmpty) {
      return Container(
        width: 64,
        height: 64,

        decoration: BoxDecoration(
          color: teal.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
        ),

        child: const Icon(
          Icons.home_work,
          color: teal,
        ),
      );
    }

    final String imageUrl = images.first.toString();

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),

      child: Image.network(
        imageUrl,

        width: 64,
        height: 64,

        fit: BoxFit.cover,

        errorBuilder: (context, error, stackTrace) {
          return Container(
            width: 64,
            height: 64,

            color: Colors.grey.shade200,

            child: const Icon(
              Icons.broken_image,
              color: Colors.grey,
            ),
          );
        },

        loadingBuilder: (context, child, progress) {
          if (progress == null) {
            return child;
          }

          return Container(
            width: 64,
            height: 64,

            color: Colors.grey.shade200,

            child: const Center(
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: teal,
              ),
            ),
          );
        },
      ),
    );
  }
}