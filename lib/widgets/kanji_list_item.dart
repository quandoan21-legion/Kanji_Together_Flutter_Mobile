import 'package:flutter/material.dart';
import '../models/kanji_attempt_summary.dart';
import '../models/kanji_mastery.dart';
import '../screens/kanji_detail_page.dart';

class KanjiListItem extends StatelessWidget {
  final Map<String, dynamic> kanji;
  final int storyCount;
  final Future<KanjiAttemptSummary>? attemptSummaryFuture;
  final Future<KanjiMastery?>? masteryFuture;
  final Future<void> Function()? onOpenDetail;

  const KanjiListItem({
    super.key,
    required this.kanji,
    required this.storyCount,
    this.attemptSummaryFuture,
    this.masteryFuture,
    this.onOpenDetail,
  });

  @override
  Widget build(BuildContext context) {
    final jlptLevel = kanji["jlpt"] ?? kanji["level"] ?? "";
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.all(8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      elevation: 2,
      child: Stack(
        children: [
          ListTile(
            onTap: () async {
              if (onOpenDetail != null) {
                await onOpenDetail!();
                return;
              }
              await Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => KanjiDetailPage(kanji: kanji),
                ),
              );
            },
            title: Text(
              "${kanji["kanji"] ?? ""}",
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0B1020),
              ),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Meaning: ${kanji["meaning"] ?? kanji["translation"] ?? ""}",
                  style: const TextStyle(color: Color(0xFF334155)),
                ),
                Text(
                  "Onyomi: ${kanji["onyomi"] ?? kanji["on_pronunciation"] ?? ""}",
                  style: const TextStyle(color: Color(0xFF334155)),
                ),
                Text(
                  "Kunyomi: ${kanji["kunyomi"] ?? kanji["kun_pronunciation"] ?? ""}",
                  style: const TextStyle(color: Color(0xFF334155)),
                ),
                if (attemptSummaryFuture != null) ...[
                  const SizedBox(height: 8),
                  FutureBuilder<KanjiAttemptSummary>(
                    future: attemptSummaryFuture,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState ==
                          ConnectionState.waiting) {
                        return _buildAttemptBadges(
                          const KanjiAttemptSummary(
                            total: 0,
                            correct: 0,
                            wrong: 0,
                          ),
                          isPlaceholder: true,
                        );
                      }
                      if (snapshot.hasError) {
                        return const Text(
                          "Attempts unavailable",
                          style: TextStyle(
                            color: Color(0xFF64748B),
                            fontSize: 12,
                          ),
                        );
                      }
                      final summary = snapshot.data ??
                          const KanjiAttemptSummary(
                            total: 0,
                            correct: 0,
                            wrong: 0,
                          );
                      return _buildAttemptBadges(summary);
                    },
                  ),
                ],
              ],
            ),
          ),
          Positioned(
            top: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: const BoxDecoration(
                color: Colors.redAccent,
                borderRadius: BorderRadius.only(
                  topRight: Radius.circular(12),
                  bottomLeft: Radius.circular(12),
                ),
              ),
              child: Text(
                "JLPT $jlptLevel",
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            child: masteryFuture == null
                ? const SizedBox.shrink()
                : FutureBuilder<KanjiMastery?>(
                    future: masteryFuture,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState ==
                          ConnectionState.waiting) {
                        return _buildMasteryBadge("--");
                      }
                      if (snapshot.hasError || snapshot.data == null) {
                        return _buildMasteryBadge("Unlearned");
                      }
                      return _buildMasteryBadge(
                        "L${snapshot.data!.masteryLevel}",
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildAttemptBadges(
    KanjiAttemptSummary summary, {
    bool isPlaceholder = false,
  }) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        _buildBadge(
          label: "Attempts",
          value: isPlaceholder ? "--" : summary.total.toString(),
          background: const Color(0xFFE2E8F0),
          foreground: const Color(0xFF0F172A),
        ),
        _buildBadge(
          label: "Correct",
          value: isPlaceholder ? "--" : summary.correct.toString(),
          background: const Color(0xFFDCFCE7),
          foreground: const Color(0xFF166534),
        ),
        _buildBadge(
          label: "Fail",
          value: isPlaceholder ? "--" : summary.wrong.toString(),
          background: const Color(0xFFFEE2E2),
          foreground: const Color(0xFF991B1B),
        ),
      ],
    );
  }

  Widget _buildBadge({
    required String label,
    required String value,
    required Color background,
    required Color foreground,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        "$label $value",
        style: TextStyle(
          color: foreground,
          fontWeight: FontWeight.w600,
          fontSize: 11,
        ),
      ),
    );
  }

  Widget _buildMasteryBadge(String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: const BoxDecoration(
        color: Color(0xFF1E293B),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(12),
          bottomRight: Radius.circular(12),
        ),
      ),
      child: Text(
        "M $value",
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }
}
