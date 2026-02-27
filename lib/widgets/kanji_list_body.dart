import 'package:flutter/material.dart';
import 'kanji_list_item.dart';

class KanjiListBody extends StatelessWidget {
  final bool isLoading;
  final List<dynamic> kanjiList;
  final Map<int, int> storyCountByKanjiId;
  final Map<int, int?> masteryLevelByKanjiId;
  final Future<void> Function(Map<String, dynamic> kanji)? onOpenDetail;
  final ScrollController? scrollController;
  final VoidCallback? onLoadMore;

  const KanjiListBody({
    super.key,
    required this.isLoading,
    required this.kanjiList,
    required this.storyCountByKanjiId,
    required this.masteryLevelByKanjiId,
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
          "Không tìm thấy kanji.",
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
        final showMastery =
            kanjiId != null && masteryLevelByKanjiId.containsKey(kanjiId);
        final masteryLevel =
            kanjiId == null ? null : masteryLevelByKanjiId[kanjiId];
        return KanjiListItem(
          kanji: kanji,
          storyCount: storyCount,
          showMastery: showMastery,
          masteryLevel: masteryLevel,
          onOpenDetail:
              onOpenDetail == null ? null : () => onOpenDetail!(kanji),
        );
      },
    );
  }
}
