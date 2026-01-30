import 'package:flutter/material.dart';
import 'kanji_list_item.dart';
import '../models/kanji_attempt_summary.dart';
import '../models/kanji_mastery.dart';

class KanjiListBody extends StatelessWidget {
  final bool isLoading;
  final List<dynamic> kanjiList;
  final Map<int, int> storyCountByKanjiId;
  final Future<KanjiAttemptSummary> Function(int kanjiId)
      attemptSummaryFetcher;
  final Future<KanjiMastery?> Function(int kanjiId)? masteryFetcher;
  final Future<void> Function(Map<String, dynamic> kanji)? onOpenDetail;
  final ScrollController? scrollController;
  final VoidCallback? onLoadMore;

  const KanjiListBody({
    super.key,
    required this.isLoading,
    required this.kanjiList,
    required this.storyCountByKanjiId,
    required this.attemptSummaryFetcher,
    this.masteryFetcher,
    this.onOpenDetail,
    this.scrollController,
    this.onLoadMore,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (kanjiList.isEmpty) {
      return const Center(
        child: Text(
          "No kanji found.",
          style: TextStyle(color: Color(0xFF0B1020)),
        ),
      );
    }

    return ListView.builder(
      controller: scrollController,
      itemCount: kanjiList.length,
      itemBuilder: (context, index) {
        if (onLoadMore != null && index >= kanjiList.length - 5) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            onLoadMore!();
          });
        }
        final kanji = kanjiList[index] as Map<String, dynamic>;
        final id = kanji["id"];
        final kanjiId = id is int ? id : int.tryParse(id?.toString() ?? "");
        final storyCount =
            kanjiId == null ? 0 : (storyCountByKanjiId[kanjiId] ?? 0);
        return KanjiListItem(
          kanji: kanji,
          storyCount: storyCount,
          attemptSummaryFuture:
              kanjiId == null ? null : attemptSummaryFetcher(kanjiId),
          masteryFuture: kanjiId == null || masteryFetcher == null
              ? null
              : masteryFetcher!(kanjiId),
          onOpenDetail:
              onOpenDetail == null ? null : () => onOpenDetail!(kanji),
        );
      },
    );
  }
}
