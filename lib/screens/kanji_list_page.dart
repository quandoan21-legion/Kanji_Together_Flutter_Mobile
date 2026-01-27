import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/kanji_attempt_summary.dart';
import '../models/kanji_mastery.dart';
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
  final Map<int, KanjiAttemptSummary> _attemptSummaryByKanjiId = {};
  final Map<int, Future<KanjiAttemptSummary>> _attemptSummaryFutures = {};
  final Map<int, KanjiMastery?> _masteryByKanjiId = {};
  final Map<int, Future<KanjiMastery?>> _masteryFutures = {};
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    fetchKanji();
    _scrollController.addListener(_onScroll);
  }

  Future<void> fetchKanji({String? search, int page = 0}) async {
    if (page == 0) {
      setState(() => isLoading = true);
    } else {
      setState(() => _isLoadingMore = true);
    }

    try {
      final results = await Future.wait([
        _api.fetchKanjiList(search: search, page: page),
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
          _attemptSummaryByKanjiId.clear();
          _attemptSummaryFutures.clear();
          _masteryByKanjiId.clear();
          _masteryFutures.clear();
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
    } catch (e) {
      if (mounted) {
        setState(() {
          isLoading = false;
          _isLoadingMore = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Failed to load kanji: $e")),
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

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    if (_isLoadingMore || isLoading || !_hasMore) return;
    final threshold = 200.0;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - threshold) {
      fetchKanji(
        search: _searchController.text.trim().isEmpty
            ? null
            : _searchController.text.trim(),
        page: _currentPage + 1,
      );
    }
  }

  Future<KanjiAttemptSummary> _loadAttemptSummary(
    int kanjiId,
    int? userId,
  ) {
    final cached = _attemptSummaryByKanjiId[kanjiId];
    if (cached != null) {
      return Future.value(cached);
    }
    final inflight = _attemptSummaryFutures[kanjiId];
    if (inflight != null) {
      return inflight;
    }
    if (userId == null) {
      return Future.value(const KanjiAttemptSummary(total: 0, correct: 0, wrong: 0));
    }
    final future = _api
        .fetchKanjiAttemptSummary(kanjiId: kanjiId, userId: userId)
        .then((summary) {
      _attemptSummaryByKanjiId[kanjiId] = summary;
      return summary;
    }).catchError((error) {
      _attemptSummaryFutures.remove(kanjiId);
      throw error;
    });
    _attemptSummaryFutures[kanjiId] = future;
    return future;
  }

  Future<KanjiMastery?> _loadMastery(
    int kanjiId,
    int? userId,
  ) {
    final cached = _masteryByKanjiId[kanjiId];
    if (cached != null) {
      return Future.value(cached);
    }
    final inflight = _masteryFutures[kanjiId];
    if (inflight != null) {
      return inflight;
    }
    if (userId == null) {
      return Future.value(null);
    }
    final future = _api
        .fetchKanjiMastery(userId: userId, kanjiId: kanjiId)
        .then((mastery) {
      _masteryByKanjiId[kanjiId] = mastery;
      return mastery;
    }).catchError((error) {
      _masteryFutures.remove(kanjiId);
      throw error;
    });
    _masteryFutures[kanjiId] = future;
    return future;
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
          hintText: "Search kanji, meaning, translation...",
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
    final userId = context.watch<AuthProvider>().user?.id;
    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        title: const Text("Kanji List"),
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
              scrollController: _scrollController,
              attemptSummaryFetcher: (kanjiId) =>
                  _loadAttemptSummary(kanjiId, userId),
              masteryFetcher: (kanjiId) => _loadMastery(kanjiId, userId),
              onOpenDetail: (kanji) async {
                final id = kanji["id"];
                final kanjiId =
                    id is int ? id : int.tryParse(id?.toString() ?? "");
                await Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => KanjiDetailPage(kanji: kanji),
                  ),
                );
                if (mounted) {
                  if (kanjiId != null) {
                    _masteryByKanjiId.remove(kanjiId);
                    _masteryFutures.remove(kanjiId);
                  }
                  setState(() {});
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}
