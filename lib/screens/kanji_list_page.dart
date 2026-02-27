import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/kanji_api_service.dart';
import '../widgets/kanji_list_body.dart';
import 'kanji_detail_page.dart';

class KanjiListPage extends StatefulWidget {
  const KanjiListPage({super.key});

  @override
  State<KanjiListPage> createState() => _KanjiListPageState();
}

class _KanjiListPageState extends State<KanjiListPage> {
  static const Color _primaryColor = Color(0xFF0B1020);
  static const Color _backgroundColor = Color(0xFFF8FAFC);
  static const int _pageSize = 20;

  List<dynamic> kanjiList = [];
  bool isLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  int _currentPage = 0;

  final KanjiApiService _api = const KanjiApiService();
  final Map<int, int> _storyCountByKanjiId = {};
  final Map<int, int?> _masteryLevelByKanjiId = {};
  final Set<int> _masteryLoadingIds = {};
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    fetchKanji();
  }

  Future<void> fetchKanji({String? search, int page = 0}) async {
    final userId = context.read<AuthProvider>().user?.id;
    if (page == 0) {
      setState(() => isLoading = true);
    } else {
      setState(() => _isLoadingMore = true);
    }

    try {
      final results = await Future.wait([
        _api.fetchKanjiList(
          search: search,
          page: page,
          size: _pageSize,
          createdBy: userId,
        ),
        _api.fetchKanjiStories(),
      ]);
      final list = results[0];
      final stories = results[1];
      final Map<int, int> counts = {};
      for (final story in stories.whereType<Map<String, dynamic>>()) {
        final id = story["kanji_id"];
        final kanjiId = id is int ? id : int.tryParse(id?.toString() ?? "");
        if (kanjiId == null) continue;
        counts[kanjiId] = (counts[kanjiId] ?? 0) + 1;
      }
      if (!mounted) return;
      setState(() {
        if (page == 0) {
          kanjiList = List<dynamic>.from(list);
          _currentPage = 0;
          _hasMore = list.length >= _pageSize;
          _masteryLevelByKanjiId.clear();
        } else {
          kanjiList = [
            ...kanjiList,
            ...List<dynamic>.from(list),
          ];
          _currentPage = page;
          _hasMore = list.length >= _pageSize;
        }
        _storyCountByKanjiId
          ..clear()
          ..addAll(counts);
        isLoading = false;
        _isLoadingMore = false;
      });
      await _loadMasteryForKanjis(list);
    } catch (e) {
      if (mounted) {
        setState(() {
          isLoading = false;
          _isLoadingMore = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Không thể tải kanji: $e")),
        );
      }
    }
  }

  void _applySearch(String query) {
    final trimmed = query.trim();
    fetchKanji(search: trimmed.isEmpty ? null : trimmed, page: 0);
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    setState(() {});
    _searchDebounce = Timer(
      const Duration(milliseconds: 300),
      () => _applySearch(value),
    );
  }

  void _onSearchSubmitted(String value) {
    _searchDebounce?.cancel();
    _applySearch(value);
  }

  void _handleLoadMore() {
    if (_isLoadingMore || isLoading || !_hasMore) return;
    fetchKanji(
      search: _searchController.text.trim().isEmpty
          ? null
          : _searchController.text.trim(),
      page: _currentPage + 1,
    );
  }

  Future<void> _loadMasteryForKanjis(List<dynamic> list) async {
    final userId = context.read<AuthProvider>().user?.id;
    if (userId == null) return;
    final ids = <int>[];
    for (final item in list.whereType<Map<String, dynamic>>()) {
      final id = item["id"];
      final kanjiId = id is int ? id : int.tryParse(id?.toString() ?? "");
      if (kanjiId == null) continue;
      if (_masteryLevelByKanjiId.containsKey(kanjiId) ||
          _masteryLoadingIds.contains(kanjiId)) {
        continue;
      }
      ids.add(kanjiId);
      _masteryLoadingIds.add(kanjiId);
    }
    if (ids.isEmpty) return;

    final updates = <int, int?>{};
    await Future.wait(
      ids.map((kanjiId) async {
        try {
          final mastery = await _api.fetchKanjiMastery(
            userId: userId,
            kanjiId: kanjiId,
          );
          updates[kanjiId] = mastery?.masteryLevel;
        } catch (e) {
          if (e.toString().contains("HTTP 404")) {
            updates[kanjiId] = null;
          }
        } finally {
          _masteryLoadingIds.remove(kanjiId);
        }
      }),
    );

    if (!mounted || updates.isEmpty) return;
    setState(() {
      _masteryLevelByKanjiId.addAll(updates);
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Widget _buildSearchField() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: TextField(
        controller: _searchController,
        textInputAction: TextInputAction.search,
        onChanged: _onSearchChanged,
        onSubmitted: _onSearchSubmitted,
        decoration: InputDecoration(
          hintText: "Tìm kanji, nghĩa, bản dịch...",
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _searchController.text.isEmpty
              ? null
              : IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchController.clear();
                    _onSearchSubmitted("");
                    setState(() {});
                  },
                ),
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 12,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFF94A3B8)),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        title: const Text("Danh sách Kanji"),
        backgroundColor: _primaryColor,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          _buildSearchField(),
          Expanded(
            child: KanjiListBody(
              isLoading: isLoading,
              kanjiList: kanjiList,
              storyCountByKanjiId: _storyCountByKanjiId,
              masteryLevelByKanjiId: _masteryLevelByKanjiId,
              scrollController: _scrollController,
              onLoadMore: _handleLoadMore,
              onOpenDetail: (kanji) async {
                await Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => KanjiDetailPage(kanji: kanji),
                  ),
                );
                if (mounted) setState(() {});
              },
            ),
          ),
        ],
      ),
    );
  }
}
