import 'package:flutter/material.dart';

import '../screens/student_auth_screen.dart';
import '../services/api_service.dart';

/// Student reviews for one hostel: average rating, list of reviews,
/// and "Write a review" (asks the student to log in first).
class ReviewsSection extends StatefulWidget {
  final String hostelId;

  const ReviewsSection({super.key, required this.hostelId});

  @override
  State<ReviewsSection> createState() => _ReviewsSectionState();
}

class _ReviewsSectionState extends State<ReviewsSection> {
  static const amber = Color(0xFFF59E0B);
  static const cardColor = Color(0xFF111827);

  bool loading = true;
  bool failed = false;
  double ratingAvg = 0;
  int ratingCount = 0;
  List<Map<String, dynamic>> reviews = [];

  Map<String, dynamic>? get myReview {
    for (final r in reviews) {
      if (r["mine"] == true) return r;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    loadReviews();
  }

  Future<void> loadReviews() async {
    setState(() {
      loading = true;
      failed = false;
    });

    final data = await ApiService.getReviews(widget.hostelId);

    if (!mounted) return;

    setState(() {
      loading = false;
      if (data == null) {
        failed = true;
        return;
      }
      ratingAvg = (data["ratingAvg"] as num?)?.toDouble() ?? 0;
      ratingCount = (data["ratingCount"] as num?)?.toInt() ?? 0;
      reviews = (data["reviews"] as List? ?? [])
          .map((r) => Map<String, dynamic>.from(r as Map))
          .toList();
    });
  }

  void showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  // ======================================================
  // WRITE / EDIT REVIEW (student login required)
  // ======================================================

  Future<void> onWriteReview() async {
    var profile = await ApiService.getStudentProfile();

    if (profile == null) {
      if (!mounted) return;
      final loggedIn = await Navigator.push<bool>(
        context,
        MaterialPageRoute(builder: (_) => const StudentAuthScreen()),
      );
      if (loggedIn != true) return;
      profile = await ApiService.getStudentProfile();
      if (profile == null) {
        showMessage("Please log in as a student to write a review");
        return;
      }
      // Reload so "mine" is correct for this student
      await loadReviews();
    }

    if (!mounted) return;

    final existing = myReview;
    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _ReviewForm(
        initialRating: (existing?["rating"] as num?)?.toInt() ?? 0,
        initialComment: existing?["comment"]?.toString() ?? "",
        studentName: profile?["name"]?.toString() ?? "Student",
      ),
    );

    if (result == null) return;

    final response = await ApiService.submitReview(
      widget.hostelId,
      result["rating"] as int,
      result["comment"] as String,
    );

    showMessage(
      response["success"] == true
          ? (existing == null ? "Review added. Thank you!" : "Review updated")
          : (response["message"]?.toString() ?? "Could not save review"),
    );

    if (response["success"] == true) await loadReviews();
  }

  Future<void> onDeleteReview() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text("Delete your review?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text("Delete", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    final response = await ApiService.deleteMyReview(widget.hostelId);
    showMessage(
      response["success"] == true
          ? "Review deleted"
          : (response["message"]?.toString() ?? "Could not delete review"),
    );
    if (response["success"] == true) await loadReviews();
  }

  // ======================================================
  // UI
  // ======================================================

  Widget stars(double value, {double size = 16}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        final icon = value >= i + 1
            ? Icons.star_rounded
            : (value >= i + 0.5 ? Icons.star_half_rounded : Icons.star_outline_rounded);
        return Icon(icon, color: amber, size: size);
      }),
    );
  }

  String formatDate(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? "");
    if (date == null) return "";
    const months = [
      "Jan", "Feb", "Mar", "Apr", "May", "Jun",
      "Jul", "Aug", "Sep", "Oct", "Nov", "Dec",
    ];
    final d = date.toLocal();
    return "${d.day} ${months[d.month - 1]} ${d.year}";
  }

  Widget reviewTile(Map<String, dynamic> r) {
    final mine = r["mine"] == true;
    final comment = r["comment"]?.toString() ?? "";

    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF1F2937),
        borderRadius: BorderRadius.circular(12),
        border: mine ? Border.all(color: amber.withOpacity(0.6)) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 14,
                backgroundColor: const Color(0xFF0F766E),
                child: Text(
                  (r["studentName"]?.toString() ?? "S").trim().isEmpty
                      ? "S"
                      : r["studentName"].toString().trim()[0].toUpperCase(),
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  mine ? "${r["studentName"] ?? "Student"} (you)" : (r["studentName"]?.toString() ?? "Student"),
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                formatDate(r["createdAt"]),
                style: const TextStyle(color: Colors.white38, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 6),
          stars(((r["rating"] as num?) ?? 0).toDouble(), size: 15),
          if (comment.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(comment, style: const TextStyle(color: Colors.white70, height: 1.35)),
          ],
          if (mine)
            Align(
              alignment: Alignment.centerRight,
              child: Wrap(
                children: [
                  TextButton(onPressed: onWriteReview, child: const Text("Edit")),
                  TextButton(
                    onPressed: onDeleteReview,
                    child: const Text("Delete", style: TextStyle(color: Colors.redAccent)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  "Student Reviews",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (!loading && !failed)
                TextButton.icon(
                  onPressed: onWriteReview,
                  icon: Icon(myReview == null ? Icons.rate_review_outlined : Icons.edit, size: 18),
                  label: Text(myReview == null ? "Write a review" : "Edit review"),
                  style: TextButton.styleFrom(foregroundColor: amber),
                ),
            ],
          ),
          const SizedBox(height: 6),
          if (loading)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator(color: amber)),
            )
          else if (failed)
            Row(
              children: [
                const Expanded(
                  child: Text("Could not load reviews", style: TextStyle(color: Colors.white54)),
                ),
                TextButton(onPressed: loadReviews, child: const Text("Retry")),
              ],
            )
          else ...[
            Row(
              children: [
                Text(
                  ratingCount == 0 ? "–" : ratingAvg.toStringAsFixed(1),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    stars(ratingAvg),
                    const SizedBox(height: 2),
                    Text(
                      ratingCount == 0
                          ? "No reviews yet. Be the first!"
                          : "$ratingCount review${ratingCount == 1 ? "" : "s"}",
                      style: const TextStyle(color: Colors.white54, fontSize: 12),
                    ),
                  ],
                ),
              ],
            ),
            ...reviews.map(reviewTile),
          ],
        ],
      ),
    );
  }
}

// ======================================================
// REVIEW FORM (bottom sheet)
// Pops with {"rating": int, "comment": String}
// ======================================================

class _ReviewForm extends StatefulWidget {
  final int initialRating;
  final String initialComment;
  final String studentName;

  const _ReviewForm({
    required this.initialRating,
    required this.initialComment,
    required this.studentName,
  });

  @override
  State<_ReviewForm> createState() => _ReviewFormState();
}

class _ReviewFormState extends State<_ReviewForm> {
  late int rating = widget.initialRating;
  late final commentController = TextEditingController(text: widget.initialComment);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.initialRating == 0 ? "Write a review" : "Edit your review",
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          Text(
            "Posting as ${widget.studentName}",
            style: const TextStyle(color: Colors.black54, fontSize: 13),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (i) {
              return IconButton(
                iconSize: 38,
                onPressed: () => setState(() => rating = i + 1),
                icon: Icon(
                  i < rating ? Icons.star_rounded : Icons.star_outline_rounded,
                  color: const Color(0xFFF59E0B),
                ),
              );
            }),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: commentController,
            maxLines: 4,
            maxLength: 500,
            decoration: InputDecoration(
              hintText: "Share your experience (rooms, food, safety, owner…)",
              filled: true,
              fillColor: const Color(0xFFF1F5F9),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 48,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F766E),
                foregroundColor: Colors.white,
              ),
              onPressed: rating == 0
                  ? null
                  : () => Navigator.pop(context, {
                        "rating": rating,
                        "comment": commentController.text.trim(),
                      }),
              child: Text(rating == 0 ? "Tap a star to rate" : "Submit"),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    commentController.dispose();
    super.dispose();
  }
}
