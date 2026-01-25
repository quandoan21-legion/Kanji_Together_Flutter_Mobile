import 'dart:async';
import 'package:flutter/material.dart';
import '../services/kanji_api_service.dart';
import '../widgets/kanji_list_body.dart';

class KanjiListPage extends StatefulWidget {
  const KanjiListPage({super.key});

  @override
  State<KanjiListPage> createState() => _KanjiListPageState();
}

class _KanjiListPageState extends State<KanjiListPage> {
  static const Color _primaryColor = Color(0xFF0B1020);
  static const Color _backgroundColor = Color(0xFFF8FAFC);

  List<dynamic> kanjiList = [];
  bool isLoading = true;

  final KanjiApiService _api = const KanjiApiService();
  final Map<int, int> _storyCountByKanjiId = {};
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    fetchKanji();
  }

  Future<void> fetchKanji({String? search, int page = 0}) async {
    if (page == 0) {
      setState(() => isLoading = true);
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
        } else {
          kanjiList = [
            ...kanjiList,
            ...List<dynamic>.from(list),
          ];
        }
        _storyCountByKanjiId
          ..clear()
          ..addAll(counts);
        isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => isLoading = false);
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

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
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
            ),
          ),
        ],
      ),
    );
  }
}
