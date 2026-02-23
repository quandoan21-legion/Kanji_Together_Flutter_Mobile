import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/kanji_mastery.dart';
import '../models/question.dart';
import '../providers/auth_provider.dart';
import '../services/kanji_api_service.dart';
import '../services/question_api_service.dart';
import '../widgets/flash_card_dialog.dart';
import 'question_answer_page.dart';

class KanjiDetailPage extends StatefulWidget {
  final Map<String, dynamic> kanji;

  const KanjiDetailPage({super.key, required this.kanji});

  @override
  State<KanjiDetailPage> createState() => _KanjiDetailPageState();
}

class _KanjiDetailPageState extends State<KanjiDetailPage> {
  static const Color _primaryColor = Color(0xFF0B1020);
  static const Color _backgroundColor = Color(0xFFF8FAFC);

  final KanjiApiService _api = const KanjiApiService();
  final QuestionApiService _questionApi = const QuestionApiService();
  Map<String, dynamic> _detail = {};
  bool isLoadingDetail = true;
  bool isLoadingStories = true;
  bool isLoadingQuestions = true;
  bool isLoadingMastery = true;
  bool _didLoadMastery = false;
  KanjiMastery? mastery;
  List<Map<String, dynamic>> stories = [];
  List<Question> questions = [];

  @override
  void initState() {
    super.initState();
    _detail = Map<String, dynamic>.from(widget.kanji);
    _loadKanjiDetail();
    _loadQuestions();
    _loadStories();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didLoadMastery) return;
    _didLoadMastery = true;
    _loadMastery();
  }

  String _valueOrEmpty(dynamic value) => value?.toString() ?? "";

  int? _kanjiIdFromMap(Map<String, dynamic> kanji) {
    final id = kanji["id"];
    if (id is int) return id;
    return int.tryParse(id?.toString() ?? "");
  }

  Future<void> _loadStories() async {
    final kanjiId = _kanjiIdFromMap(widget.kanji);
    if (kanjiId == null) {
      setState(() => isLoadingStories = false);
      return;
    }
    try {
      final list = await _api.fetchKanjiStories();
      final filtered = list
          .whereType<Map<String, dynamic>>()
          .where((story) {
            final id = story["kanji_id"];
            final storyKanjiId =
                id is int ? id : int.tryParse(id?.toString() ?? "");
            return storyKanjiId == kanjiId;
          })
          .toList();
      if (!mounted) return;
      setState(() {
        stories = filtered;
        isLoadingStories = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => isLoadingStories = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to load stories: $e")),
      );
    }
  }

  Future<void> _loadKanjiDetail() async {
    final kanjiId = _kanjiIdFromMap(widget.kanji);
    if (kanjiId == null) {
      setState(() => isLoadingDetail = false);
      return;
    }
    try {
      final detail = await _api.fetchKanjiDetail(kanjiId: kanjiId);
      final updatedDetail = detail.isEmpty ? _detail : detail;
      if (!mounted) return;
      setState(() {
        _detail = updatedDetail;
        isLoadingDetail = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => isLoadingDetail = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to load kanji detail: $e")),
      );
    }
  }

  Future<void> _loadQuestions() async {
    final kanjiId = _kanjiIdFromMap(widget.kanji);
    if (kanjiId == null) {
      setState(() => isLoadingQuestions = false);
      return;
    }
    try {
      debugPrint("Loading questions for kanjiId=$kanjiId");
      final list = await _questionApi.fetchQuestionsByKanji(kanjiId: kanjiId);
      debugPrint("Questions loaded for kanjiId=$kanjiId: ${list.length}");
      if (!mounted) return;
      setState(() {
        questions = list;
        isLoadingQuestions = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => isLoadingQuestions = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to load questions: $e")),
      );
    }
  }

  Future<void> _loadMastery() async {
    final kanjiId = _kanjiIdFromMap(widget.kanji);
    final userId = context.read<AuthProvider>().user?.id;
    if (kanjiId == null || userId == null) {
      setState(() => isLoadingMastery = false);
      return;
    }
    try {
      final result =
          await _api.fetchKanjiMastery(userId: userId, kanjiId: kanjiId);
      if (!mounted) return;
      setState(() {
        mastery = result;
        isLoadingMastery = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => isLoadingMastery = false);
      final errorText = e.toString();
      if (errorText.contains("HTTP 404")) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to load mastery: $e")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final kanjiChar = _valueOrEmpty(_detail["kanji"]);
    final meaning =
        _valueOrEmpty(_detail["translation"] ?? _detail["meaning"]);
    final description = _valueOrEmpty(_detail["kanji_description"]);
    final onyomi =
        _valueOrEmpty(_detail["on_pronunciation"] ?? _detail["onyomi"]);
    final kunyomi =
        _valueOrEmpty(_detail["kun_pronunciation"] ?? _detail["kunyomi"]);
    final level = _valueOrEmpty(_detail["jlpt"] ?? _detail["level"]);
    final strokes = _valueOrEmpty(_detail["num_strokes"]);
    final createdAt = _valueOrEmpty(_detail["create_at"]);

    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        title: const Text("Kanji Detail"),
        backgroundColor: _primaryColor,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              kanjiChar,
              style: const TextStyle(
                fontSize: 48,
                fontWeight: FontWeight.bold,
                color: _primaryColor,
              ),
            ),
            const SizedBox(height: 12),
            if (isLoadingMastery)
              const LinearProgressIndicator()
            else if (mastery != null)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E293B),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  "Mastery L${mastery!.masteryLevel}",
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              )
            else
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E293B),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  "Unlearned",
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ),
            const SizedBox(height: 8),
            if (meaning.isNotEmpty)
              Text("Meaning: $meaning",
                  style: const TextStyle(color: Color(0xFF334155))),
            if (description.isNotEmpty)
              Text("Description: $description",
                  style: const TextStyle(color: Color(0xFF334155))),
            if (onyomi.isNotEmpty)
              Text("Onyomi: $onyomi",
                  style: const TextStyle(color: Color(0xFF334155))),
            if (kunyomi.isNotEmpty)
              Text("Kunyomi: $kunyomi",
                  style: const TextStyle(color: Color(0xFF334155))),
            if (level.isNotEmpty)
              Text("JLPT: $level",
                  style: const TextStyle(color: Color(0xFF334155))),
            if (strokes.isNotEmpty)
              Text("Strokes: $strokes",
                  style: const TextStyle(color: Color(0xFF334155))),
            if (createdAt.isNotEmpty)
              Text("Created: $createdAt",
                  style: const TextStyle(color: Color(0xFF334155))),
            const SizedBox(height: 16),
            const Text(
              "Stories",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: _primaryColor,
              ),
            ),
            const SizedBox(height: 8),
            if (isLoadingStories)
              const LinearProgressIndicator()
            else if (stories.isEmpty)
              const Text(
                "No stories yet.",
                style: TextStyle(color: Color(0xFF334155)),
              )
            else
              Column(
                children: stories.map((story) {
                  final storyText = _valueOrEmpty(story["kanji_story"]);
                  final storyCreatedAt = _valueOrEmpty(story["create_at"]);
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                    child: ListTile(
                      onTap: () {
                        showDialog(
                          context: context,
                          builder: (_) => FlashCardDialog(
                            title: "Kanji Story",
                            content: storyText.isEmpty ? "-" : storyText,
                          ),
                        );
                      },
                      title: Text(storyText.isEmpty ? "-" : storyText),
                      subtitle: storyCreatedAt.isEmpty
                          ? null
                          : Text("Created: $storyCreatedAt"),
                    ),
                  );
                }).toList(),
              ),
            const SizedBox(height: 16),
            const Text(
              "Questions",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: _primaryColor,
              ),
            ),
            const SizedBox(height: 8),
            if (isLoadingQuestions)
              const LinearProgressIndicator()
            else if (questions.isEmpty)
              const Text(
                "No questions yet.",
                style: TextStyle(color: Color(0xFF334155)),
              )
            else
              Column(
                children: questions.map((question) {
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                    child: ListTile(
                      onTap: () {
                        Navigator.of(context)
                            .push(
                          MaterialPageRoute(
                            builder: (_) => QuestionAnswerPage(
                              question: question,
                              kanjiId: _kanjiIdFromMap(widget.kanji) ?? 0,
                            ),
                          ),
                        )
                            .then((updated) {
                          if (updated == true) {
                            _loadMastery();
                          }
                        });
                      },
                      title: Text(question.questionText),
                      subtitle: question.questionType.isEmpty
                          ? null
                          : Text("Type: ${question.questionType}"),
                    ),
                  );
                }).toList(),
              ),
          ],
        ),
      ),
    );
  }
}
