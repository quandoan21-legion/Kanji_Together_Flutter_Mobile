import 'package:flutter/material.dart';
import '../models/lesson.dart';
import '../services/kanji_api_service.dart';
import '../services/lesson_api_service.dart';
import 'questions_page.dart';

class LessonKanjiLearningPage extends StatefulWidget {
  final int lessonId;

  const LessonKanjiLearningPage({super.key, required this.lessonId});

  @override
  State<LessonKanjiLearningPage> createState() =>
      _LessonKanjiLearningPageState();
}

class _LessonKanjiLearningPageState extends State<LessonKanjiLearningPage> {
  static const Color _primaryColor = Color(0xFF0B1020);
  static const Color _backgroundColor = Color(0xFFF8FAFC);

  final LessonApiService _lessonApi = const LessonApiService();
  final KanjiApiService _kanjiApi = const KanjiApiService();

  bool _isLoadingLesson = false;
  LessonDetail? _lessonDetail;
  String? _lessonError;
  int _currentIndex = 0;
  bool _isLoadingKanji = false;
  final Map<int, Map<String, dynamic>> _kanjiDetailCache = {};
  final Map<int, String> _kanjiErrors = {};

  @override
  void initState() {
    super.initState();
    _fetchLessonDetail();
  }

  Future<void> _fetchLessonDetail() async {
    setState(() {
      _isLoadingLesson = true;
      _lessonError = null;
      _lessonDetail = null;
      _currentIndex = 0;
      _kanjiDetailCache.clear();
      _kanjiErrors.clear();
    });

    try {
      final detail =
          await _lessonApi.fetchLessonDetail(lessonId: widget.lessonId);
      if (!mounted) return;
      setState(() => _lessonDetail = detail);
      await _loadCurrentKanji();
    } catch (e) {
      if (!mounted) return;
      setState(() => _lessonError = e.toString());
    } finally {
      if (mounted) {
        setState(() => _isLoadingLesson = false);
      }
    }
  }

  List<int> get _kanjiIds {
    final detail = _lessonDetail;
    if (detail == null) return const [];
    if (detail.kanjiList.isNotEmpty) {
      return detail.kanjiList.map((kanji) => kanji.id).toList();
    }
    return detail.kanjiIds;
  }

  Future<void> _loadCurrentKanji() async {
    final kanjiIds = _kanjiIds;
    if (kanjiIds.isEmpty) return;
    final kanjiId = kanjiIds[_currentIndex];
    if (_kanjiDetailCache.containsKey(kanjiId) ||
        _kanjiErrors.containsKey(kanjiId)) {
      return;
    }
    setState(() => _isLoadingKanji = true);
    try {
      final detail = await _kanjiApi.fetchKanjiDetail(kanjiId: kanjiId);
      if (!mounted) return;
      setState(() => _kanjiDetailCache[kanjiId] = detail);
    } catch (e) {
      if (!mounted) return;
      setState(() => _kanjiErrors[kanjiId] = e.toString());
    } finally {
      if (mounted) {
        setState(() => _isLoadingKanji = false);
      }
    }
  }

  void _goToNext() {
    final kanjiIds = _kanjiIds;
    if (_currentIndex + 1 >= kanjiIds.length) return;
    setState(() => _currentIndex += 1);
    _loadCurrentKanji();
  }

  void _goToPrevious() {
    if (_currentIndex == 0) return;
    setState(() => _currentIndex -= 1);
    _loadCurrentKanji();
  }

  String _valueOrEmpty(Map<String, dynamic> data, String key) {
    return data[key]?.toString() ?? "";
  }

  @override
  Widget build(BuildContext context) {
    final kanjiIds = _kanjiIds;
    final currentId = kanjiIds.isEmpty ? null : kanjiIds[_currentIndex];
    final kanjiDetail =
        currentId == null ? null : _kanjiDetailCache[currentId];
    final kanjiError =
        currentId == null ? null : _kanjiErrors[currentId];
    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        title: const Text("Bài học"),
        backgroundColor: _primaryColor,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: _isLoadingLesson
            ? const Center(child: CircularProgressIndicator())
            : _lessonError != null
                ? _buildErrorState()
                : _lessonDetail == null
                    ? _buildEmptyState()
                    : _buildLessonContent(
                        kanjiIds,
                        currentId,
                        kanjiDetail,
                        kanjiError,
                      ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              "Không thể tải bài học.",
              style: TextStyle(
                color: _primaryColor,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _lessonError ?? "Lỗi không xác định.",
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _fetchLessonDetail,
              child: const Text("Thử lại"),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return const Center(
      child: Text(
        "Không tìm thấy bài học.",
        style: TextStyle(color: _primaryColor),
      ),
    );
  }

  Widget _buildLessonContent(
    List<int> kanjiIds,
    int? currentId,
    Map<String, dynamic>? kanjiDetail,
    String? kanjiError,
  ) {
    if (kanjiIds.isEmpty) {
      return const Center(
        child: Text(
          "Không có kanji cho bài học này.",
          style: TextStyle(color: _primaryColor),
        ),
      );
    }

    final detail = kanjiDetail ?? {};
    final kanjiChar = _valueOrEmpty(detail, "kanji");
    final meaning =
        _valueOrEmpty(detail, "translation").isNotEmpty
            ? _valueOrEmpty(detail, "translation")
            : _valueOrEmpty(detail, "meaning");
    final onyomi = _valueOrEmpty(detail, "on_pronunciation");
    final kunyomi = _valueOrEmpty(detail, "kun_pronunciation");
    final vocab = _valueOrEmpty(detail, "vocabulary");
    final examples = _valueOrEmpty(detail, "examples");

    final lesson = _lessonDetail;
    final examIds = lesson?.examIds ?? const <int>[];
    final isLastKanji = _currentIndex + 1 >= kanjiIds.length;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          "Kanji ${_currentIndex + 1} trên ${kanjiIds.length}",
          style: const TextStyle(
            color: Color(0xFF475569),
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        if (_isLoadingKanji) const LinearProgressIndicator(),
        if (kanjiError != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              "Không thể tải chi tiết kanji: $kanjiError",
              style: const TextStyle(color: Colors.redAccent),
            ),
          ),
        const SizedBox(height: 12),
        Center(
          child: Text(
            kanjiChar.isEmpty ? "-" : kanjiChar,
            style: const TextStyle(
              fontSize: 64,
              fontWeight: FontWeight.bold,
              color: _primaryColor,
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (meaning.isNotEmpty) _buildMetaRow("Nghĩa", meaning),
        if (onyomi.isNotEmpty) _buildMetaRow("Âm On", onyomi),
        if (kunyomi.isNotEmpty) _buildMetaRow("Âm Kun", kunyomi),
        if (vocab.isNotEmpty) ...[
          const SizedBox(height: 12),
          _buildMetaRow("Từ vựng", vocab),
        ],
        if (examples.isNotEmpty) ...[
          const SizedBox(height: 12),
          _buildMetaRow("Ví dụ", examples),
        ],
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _currentIndex == 0 ? null : _goToPrevious,
                child: const Text("Trước"),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: _currentIndex + 1 >= kanjiIds.length
                    ? null
                    : _goToNext,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _primaryColor,
                  foregroundColor: Colors.white,
                ),
                child: const Text("Sau"),
              ),
            ),
          ],
        ),
        if (currentId != null) ...[
          const SizedBox(height: 12),
          Text(
            "ID Kanji: $currentId",
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFF94A3B8)),
          ),
        ],
        if (isLastKanji) ...[
          const SizedBox(height: 24),
          Text(
            "Bài kiểm tra của bài học",
            style: TextStyle(
              color: _primaryColor,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          if (examIds.isEmpty)
            const Text("Không có bài kiểm tra liên kết với bài học này.")
          else
            ...examIds.map(_buildExamCard),
        ],
      ],
    );
  }

  Widget _buildMetaRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "$label: ",
          style: const TextStyle(
            color: _primaryColor,
            fontWeight: FontWeight.w600,
          ),
        ),
        Expanded(child: Text(value)),
      ],
    );
  }

  Widget _buildExamCard(int examId) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        title: Text("Bài kiểm tra $examId"),
        subtitle: const Text("Nhấn để bắt đầu"),
        trailing: const Icon(Icons.chevron_right),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => QuestionsPage(examId: examId),
            ),
          );
        },
      ),
    );
  }
}
