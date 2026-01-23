import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/question.dart';
import '../providers/auth_provider.dart';
import 'exam_results_page.dart';
import '../services/question_api_service.dart';

class QuestionsPage extends StatefulWidget {
  final int? examId;
  final String? questionType;
  final bool autoLoad;

  const QuestionsPage({
    super.key,
    this.examId,
    this.questionType,
    this.autoLoad = true,
  });

  @override
  State<QuestionsPage> createState() => _QuestionsPageState();
}

class _QuestionsPageState extends State<QuestionsPage> {
  static const Color _primaryColor = Color(0xFF0B1020);
  static const Color _backgroundColor = Color(0xFFF8FAFC);

  final QuestionApiService _api = const QuestionApiService();

  final Map<int, List<String>> _choicesByQuestionId = {};
  List<Question> _questions = [];
  int _currentIndex = 0;
  bool _isLoading = false;
  bool _isStartingExam = false;
  bool _isSubmitting = false;
  DateTime? _questionStartTime;
  int? _examResultId;
  int? _activeExamId;
  final List<ExamResultItem> _results = [];

  @override
  void initState() {
    super.initState();
    if (widget.autoLoad) {
      _fetchQuestions();
    }
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _fetchQuestions() async {
    final examId = _resolveExamId();
    if (examId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Missing exam id.")),
      );
      return;
    }

    setState(() {
      _isLoading = true;
      _questions = [];
      _currentIndex = 0;
      _choicesByQuestionId.clear();
      _examResultId = null;
      _activeExamId = examId;
      _results.clear();
    });

    try {
      final questions = await _api.fetchQuestions(
        examId: examId,
        type: widget.questionType,
      );
      setState(() {
        _questions = questions;
        _questionStartTime = questions.isEmpty ? null : DateTime.now();
      });
      if (questions.isNotEmpty && _activeExamId != null) {
        await _startExam(_activeExamId!, questions.length);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to load questions: $e")),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _startExam(int examId, int totalQuestion) async {
    if (_isStartingExam) return;

    final userId = context.read<AuthProvider>().user?.id;
    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Missing user id.")),
      );
      return;
    }

    setState(() => _isStartingExam = true);
    try {
      final id = await _api.startExam(
        userId: userId,
        examId: examId,
        totalQuestion: totalQuestion,
      );
      if (!mounted) return;
      setState(() => _examResultId = id);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to start exam: $e")),
      );
    } finally {
      if (mounted) {
        setState(() => _isStartingExam = false);
      }
    }
  }

  Future<void> _submitAnswer(String selectedAnswer) async {
    if (_isSubmitting || _questions.isEmpty) return;

    final examResultId = _examResultId;
    if (examResultId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Exam has not started yet.")),
      );
      return;
    }

    final userId = context.read<AuthProvider>().user?.id;
    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Missing user id.")),
      );
      return;
    }

    final question = _questions[_currentIndex];
    final selectedAnswerId = _selectedAnswerIdFor(question, selectedAnswer);
    if (selectedAnswerId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Invalid answer selection.")),
      );
      return;
    }
    final now = DateTime.now();
    final startTime = _questionStartTime ?? now;
    final timeTakenMs = now.difference(startTime).inMilliseconds;

    setState(() => _isSubmitting = true);
    try {
      final result = await _api.submitAnswer(
        examResultId: examResultId,
        userId: userId,
        questionId: question.id,
        selectedAnswerId: selectedAnswerId,
        timeTakenMs: timeTakenMs,
        answeredAt: now,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "Answer saved.",
          ),
        ),
      );
      _results.add(
        ExamResultItem(
          question: question,
          selectedAnswerId: selectedAnswerId,
          isCorrect: result.isCorrect,
        ),
      );
      _goToNextQuestion();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to submit answer: $e")),
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  void _goToNextQuestion() {
    if (_currentIndex + 1 >= _questions.length) {
      final examId = _activeExamId ?? _resolveExamId();
      if (examId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Missing exam id.")),
        );
        return;
      }
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => ExamResultsPage(
            results: List.of(_results),
            examId: examId,
            questionType: widget.questionType,
          ),
        ),
      );
      return;
    }
    setState(() {
      _currentIndex += 1;
      _questionStartTime = DateTime.now();
    });
  }

  int? _selectedAnswerIdFor(Question question, String selectedAnswer) {
    if (selectedAnswer == question.correctAnswer) return 1;
    if (selectedAnswer == question.wrongAnswer1) return 2;
    if (selectedAnswer == question.wrongAnswer2) return 3;
    if (selectedAnswer == question.wrongAnswer3) return 4;
    return null;
  }

  List<String> _choicesForQuestion(Question question) {
    final cached = _choicesByQuestionId[question.id];
    if (cached != null) return cached;
    final choices = List<String>.from(question.allAnswers);
    choices.shuffle();
    _choicesByQuestionId[question.id] = choices;
    return choices;
  }

  @override
  Widget build(BuildContext context) {
    final Question? currentQuestion =
        _questions.isEmpty ? null : _questions[_currentIndex];

    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        title: const Text("Questions"),
        backgroundColor: _primaryColor,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _fetchQuestions,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (_isLoading)
                const Center(child: CircularProgressIndicator())
              else if (currentQuestion == null)
                const Center(
                  child: Text(
                    "No questions available.",
                    style: TextStyle(color: _primaryColor),
                  ),
                )
              else
                _buildQuestionCard(currentQuestion),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuestionCard(Question question) {
    final choices = _choicesForQuestion(question);
    final total = _questions.length;
    final index = _currentIndex + 1;
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              "Question $index of $total",
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: _primaryColor,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              question.questionText,
              style: const TextStyle(fontSize: 18),
            ),
            const SizedBox(height: 16),
            for (final choice in choices)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: ElevatedButton(
                  onPressed:
                      _isSubmitting || _isStartingExam || _examResultId == null
                          ? null
                          : () => _submitAnswer(choice),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: _primaryColor,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    side: const BorderSide(color: _primaryColor),
                  ),
                  child: Text(choice),
                ),
              ),
            if (_isSubmitting) ...[
              const SizedBox(height: 8),
              const LinearProgressIndicator(),
            ],
          ],
        ),
      ),
    );
  }

  int? _resolveExamId() {
    if (widget.examId != null) return widget.examId;
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is int) return args;
    if (args is String) return int.tryParse(args);
    if (args is Map) {
      final value = args["examId"] ?? args["exam_id"];
      if (value is int) return value;
      return int.tryParse(value?.toString() ?? "");
    }
    return null;
  }
}
