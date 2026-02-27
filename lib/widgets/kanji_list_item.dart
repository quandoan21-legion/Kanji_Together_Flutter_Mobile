import 'package:flutter/material.dart';
import '../screens/kanji_detail_page.dart';

class KanjiListItem extends StatelessWidget {
  final Map<String, dynamic> kanji;
  final int storyCount;
  final bool showMastery;
  final int? masteryLevel;
  final Future<void> Function()? onOpenDetail;

  const KanjiListItem({
    super.key,
    required this.kanji,
    required this.storyCount,
    required this.showMastery,
    required this.masteryLevel,
    this.onOpenDetail,
  });

  @override
  Widget build(BuildContext context) {
    final kanjiChar = _resolveKanjiChar(kanji);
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
              "$kanjiChar",
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0B1020),
              ),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (showMastery)
                  Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E293B),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      masteryLevel == null
                          ? "Chưa học"
                          : "Trình độ L$masteryLevel",
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 11,
                      ),
                    ),
                  ),
                Text(
                  "Nghĩa: ${kanji["meaning"] ?? kanji["translation"] ?? ""}",
                  style: const TextStyle(color: Color(0xFF334155)),
                ),
                Text(
                  "Âm On: ${kanji["onyomi"] ?? kanji["on_pronunciation"] ?? ""}",
                  style: const TextStyle(color: Color(0xFF334155)),
                ),
                Text(
                  "Âm Kun: ${kanji["kunyomi"] ?? kanji["kun_pronunciation"] ?? ""}",
                  style: const TextStyle(color: Color(0xFF334155)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _resolveKanjiChar(Map<String, dynamic> data) {
    final rawKanji = data["kanji"];
    if (rawKanji != null) {
      final text = rawKanji.toString().trim();
      if (text.isNotEmpty && text.toLowerCase() != "null") {
        return text;
      }
    }
    for (final entry in data.entries) {
      final key = entry.key;
      if (key is String && key.toLowerCase() == "kanji") {
        final text = entry.value?.toString().trim() ?? "";
        if (text.isNotEmpty && text.toLowerCase() != "null") {
          return text;
        }
      }
    }
    for (final key in [
      "kanjiCharacter",
      "kanji_character",
      "kanjiCharacters",
      "kanji_characters",
    ]) {
      final nested = data[key];
      if (nested is Map<String, dynamic>) {
        final text = nested["kanji"]?.toString().trim() ?? "";
        if (text.isNotEmpty && text.toLowerCase() != "null") {
          return text;
        }
      }
      if (nested is List) {
        for (final item in nested) {
          if (item is Map<String, dynamic>) {
            final text = item["kanji"]?.toString().trim() ?? "";
            if (text.isNotEmpty && text.toLowerCase() != "null") {
              return text;
            }
          }
        }
      }
    }
    if (data["kanjiCharacters"] is List) {
      final list = data["kanjiCharacters"] as List;
      if (list.isNotEmpty && list.first is Map<String, dynamic>) {
        final nested = (list.first as Map<String, dynamic>)["kanji"];
        if (nested != null && nested.toString().trim().isNotEmpty) {
          return nested.toString().trim();
        }
      }
    }
    final candidates = [
      data["kanji_character"],
      data["kanjiCharacter"],
      data["character"],
      data["name"],
      data["symbol"],
    ];
    for (final value in candidates) {
      if (value == null) continue;
      if (value is Map<String, dynamic>) {
        final nested = value["kanji"];
        if (nested != null) {
          final text = nested.toString().trim();
          if (text.isNotEmpty) return text;
        }
      }
      final text = value.toString().trim();
      if (text.isNotEmpty) return text;
    }
    final kanjiValue = data["kanji"];
    if (kanjiValue != null) {
      final text = kanjiValue.toString().trim();
      if (text.isNotEmpty && text.toLowerCase() != "null") {
        return text;
      }
    }
    return "-";
  }
}
