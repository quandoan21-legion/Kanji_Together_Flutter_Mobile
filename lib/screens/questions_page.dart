import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/question.dart';
import '../providers/auth_provider.dart';
import 'exam_results_page.dart';
import '../services/exam_api_service.dart';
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
  final ExamApiService _examApi = const ExamApiService();

  final Map<int, List<String>> _choicesByQuestionId = {};
  final Map<int, String> _selectedAnswerByQuestionId = {};
  final Set<int> _submittedQuestionIds = {};
  final List<_ExamAttempt> _attempts = [];
  List<Question> _questions = [];
  int _currentIndex = 0;
  bool _isLoading = false;
  bool _isSubmitting = false;
  bool _isSubmittingBatch = false;
  Timer? _examTimer;
  DateTime? _questionStartTime;
  int _totalRemainingSeconds = 0;
  final List<ExamResultItem> _results = [];
  static const int _secondsPerQuestion = 120;

  @override
  void initState() {
    super.initState();
    if (widget.autoLoad) {
      _fetchQuestions();
    }
  }

  @override
  void dispose() {
    _examTimer?.cancel();
    super.dispose();
  }

  Future<void> _fetchQuestions() async {
    final examId = _resolveExamId();
    if (examId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Thiếu ID bài kiểm tra.")),
      );
      return;
    }

    setState(() {
      _isLoading = true;
      _questions = [];
      _currentIndex = 0;
      _choicesByQuestionId.clear();
      _examTimer?.cancel();
      _selectedAnswerByQuestionId.clear();
      _submittedQuestionIds.clear();
      _totalRemainingSeconds = 0;
      _results.clear();
      _attempts.clear();
    });

    try {
      final questions = await _loadQuestionsForExam(examId);
      setState(() {
        _questions = questions;
        _questionStartTime = questions.isEmpty ? null : DateTime.now();
        _totalRemainingSeconds = questions.length * _secondsPerQuestion;
      });
      if (questions.isNotEmpty) {
        _startExamTimer();
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Không thể tải câu hỏi: $e")),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<List<Question>> _loadQuestionsForExam(int examId) async {
    if (widget.questionType != null && widget.questionType!.isNotEmpty) {
      return _api.fetchQuestions(
        examId: examId,
        type: widget.questionType,
      );
    }
    final apiQuestions = await _api.fetchQuestions(examId: examId);
    if (apiQuestions.isNotEmpty) {
      debugPrint("Loaded ${apiQuestions.length} questions from API: ${apiQuestions.map((q) => q.id).toList()}");
      return apiQuestions;
    }
    final detail = await _examApi.fetchExamDetail(examId: examId);
    final fullQuestions = detail["fullQuestions"] ?? detail["full_questions"];
    if (fullQuestions is List) {
      final questions = fullQuestions
          .whereType<Map<String, dynamic>>()
          .map(Question.fromJson)
          .toList();
      debugPrint("Loaded ${questions.length} questions from exam detail: ${questions.map((q) => q.id).toList()}");
      return questions;
    }
    return apiQuestions;
  }

  Future<bool> _submitAnswer(
    Question question,
    String selectedAnswer, {
    bool isUnanswered = false,
  }) async {
    if (_isSubmitting || _questions.isEmpty) return false;

    final userId = context.read<AuthProvider>().user?.id;
    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Thiếu ID người dùng.")),
      );
      return false;
    }

    final selectedAnswerId = _selectedAnswerIdFor(question, selectedAnswer);
    if (selectedAnswerId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Lựa chọn đáp án không hợp lệ.")),
      );
      return false;
    }
    final now = DateTime.now();
    final startTime = _questionStartTime ?? now;
    final timeTakenMs = now.difference(startTime).inMilliseconds;
    final isCorrect = selectedAnswerId == 1;

    setState(() => _isSubmitting = true);
    try {
      if (!mounted) return false;
      _attempts.add(
        _ExamAttempt(
          userId: userId,
          questionId: question.id,
          correct: isCorrect,
          selectedAnswer: _selectedLetterFor(selectedAnswerId),
          timeSpentMs: timeTakenMs,
          answeredAt: now,
        ),
      );
      _submittedQuestionIds.add(question.id);
      _results.add(
        ExamResultItem(
          question: question,
          selectedAnswerId: selectedAnswerId,
          isCorrect: isCorrect,
          isUnanswered: isUnanswered,
        ),
      );
      return true;
    } catch (e) {
      if (!mounted) return false;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Không thể gửi đáp án: $e")),
      );
      return false;
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _finishExam() async {
    final examId = _resolveExamId();
    if (examId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Thiếu ID bài kiểm tra.")),
      );
      return;
    }
    _examTimer?.cancel();
    final submitted = await _submitBatchAttempts();
    if (!submitted && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Không thể gửi bài làm.")),
      );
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
  }

  Future<void> _showConfirmDialog({
    required String title,
    required String message,
    required String confirmLabel,
    required VoidCallback onConfirm,
  }) async {
    if (!mounted) return;
    final shouldConfirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text("Hủy"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    if (shouldConfirm == true && mounted) {
      onConfirm();
    }
  }

  Future<bool> _confirmExitAndSubmit() async {
    await _showConfirmDialog(
      title: "Nộp bài?",
      message:
          "Nếu bạn quay lại bây giờ, bài làm hiện tại sẽ được nộp. Tiếp tục?",
      confirmLabel: "Nộp",
      onConfirm: _submitCurrentAndFinish,
    );
    return false;
  }

  Future<void> _confirmSubmitExam() async {
    await _showConfirmDialog(
      title: "Nộp bài?",
      message: "Bạn có chắc muốn nộp bài?",
      confirmLabel: "Nộp",
      onConfirm: _submitCurrentAndFinish,
    );
  }

  void _setCurrentIndex(int index) {
    setState(() {
      _currentIndex = index;
      _questionStartTime = DateTime.now();
    });
  }

  Future<void> _goToNextQuestion() async {
    if (_currentIndex + 1 >= _questions.length) {
      await _finishExam();
      return;
    }
    _setCurrentIndex(_currentIndex + 1);
  }

  Future<void> _goToPreviousQuestion() async {
    if (_currentIndex == 0) return;
    _setCurrentIndex(_currentIndex - 1);
  }

  Future<void> _submitCurrentAndMoveNext() async {
    final question = _questions[_currentIndex];
    if (_submittedQuestionIds.contains(question.id)) {
      await _goToNextQuestion();
      return;
    }
    final selected = _selectedAnswerByQuestionId[question.id];
    if (selected == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Vui lòng chọn đáp án.")),
      );
      return;
    }
    final isUnanswered = _selectedAnswerByQuestionId[question.id] == null;
    final success = await _submitAnswer(
      question,
      selected,
      isUnanswered: isUnanswered,
    );
    if (mounted && success) {
      await _goToNextQuestion();
    }
  }

  Future<void> _submitCurrentAndFinish() async {
    final question = _questions[_currentIndex];
    if (_submittedQuestionIds.contains(question.id)) {
      await _finishExam();
      return;
    }
    final selected = _selectedAnswerByQuestionId[question.id] ??
        _autoWrongAnswerFor(question);
    final success = await _submitAnswer(question, selected);
    if (mounted && success) {
      await _finishExam();
    }
  }

  int? _selectedAnswerIdFor(Question question, String selectedAnswer) {
    if (selectedAnswer == question.correctAnswer) return 1;
    if (selectedAnswer == question.wrongAnswer1) return 2;
    if (selectedAnswer == question.wrongAnswer2) return 3;
    if (selectedAnswer == question.wrongAnswer3) return 4;
    return null;
  }

  String _selectedLetterFor(int selectedAnswerId) {
    switch (selectedAnswerId) {
      case 1:
        return "A";
      case 2:
        return "B";
      case 3:
        return "C";
      case 4:
        return "D";
      default:
        return "";
    }
  }

  Future<bool> _submitBatchAttempts() async {
    if (_attempts.isEmpty || _isSubmittingBatch) return true;
    setState(() => _isSubmittingBatch = true);
    try {
      final payload = _attempts.map((attempt) => attempt.toJson()).toList();
      final jsonPayload = {
        "attempts": payload,
      };
      debugPrint(
        "Submitting exam attempts batch: ${payload.length} attempts.",
      );
      debugPrint("Payload: ${jsonEncode(jsonPayload)}");
      await _api.submitAttemptsBatch(
        attempts: payload,
      );
      return true;
    } catch (_) {
      return false;
    } finally {
      if (mounted) {
        setState(() => _isSubmittingBatch = false);
      }
    }
  }

  List<String> _choicesForQuestion(Question question) {
    final cached = _choicesByQuestionId[question.id];
    if (cached != null) return cached;
    final choices = question.allAnswers
        .map((choice) => choice.trim())
        .where((choice) => choice.isNotEmpty)
        .toList();
    choices.shuffle();
    _choicesByQuestionId[question.id] = choices;
    return choices;
  }

  void _startExamTimer() {
    _examTimer?.cancel();
    if (_totalRemainingSeconds <= 0) return;
    _examTimer = Timer.periodic(
      const Duration(seconds: 1),
      (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }
        if (_totalRemainingSeconds <= 0) {
          setState(() => _totalRemainingSeconds = 0);
          timer.cancel();
          _handleExamTimeExpired();
          return;
        }
        setState(() => _totalRemainingSeconds -= 1);
      },
    );
  }

  Future<void> _handleExamTimeExpired() async {
    if (_questions.isEmpty) return;
    final question = _questions[_currentIndex];
    if (!_submittedQuestionIds.contains(question.id)) {
      final selected = _selectedAnswerByQuestionId[question.id] ??
          _autoWrongAnswerFor(question);
      final isUnanswered = _selectedAnswerByQuestionId[question.id] == null;
      await _submitAnswer(
        question,
        selected,
        isUnanswered: isUnanswered,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Hết giờ. Đã nộp bài.")),
        );
      }
    }
    if (mounted) {
      await _finishExam();
    }
  }

  String _autoWrongAnswerFor(Question question) {
    if (question.wrongAnswer1.isNotEmpty) return question.wrongAnswer1;
    if (question.wrongAnswer2.isNotEmpty) return question.wrongAnswer2;
    if (question.wrongAnswer3.isNotEmpty) return question.wrongAnswer3;
    return question.correctAnswer;
  }

  String _formatRemaining(int totalSeconds) {
    final clamped = totalSeconds < 0 ? 0 : totalSeconds;
    final minutes = clamped ~/ 60;
    final seconds = clamped % 60;
    final paddedSeconds = seconds.toString().padLeft(2, "0");
    return "$minutes:$paddedSeconds";
  }

  @override
  Widget build(BuildContext context) {
    final Question? currentQuestion =
        _questions.isEmpty ? null : _questions[_currentIndex];

    return WillPopScope(
      onWillPop: _confirmExitAndSubmit,
      child: Scaffold(
        backgroundColor: _backgroundColor,
        appBar: AppBar(
          title: const Text("Câu hỏi"),
          backgroundColor: _primaryColor,
          foregroundColor: Colors.white,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: _confirmExitAndSubmit,
          ),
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
                      "Không có câu hỏi.",
                      style: TextStyle(color: _primaryColor),
                    ),
                  )
                else
                  _buildQuestionCard(currentQuestion),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuestionCard(Question question) {
    final choices = _choicesForQuestion(question);
    final total = _questions.length;
    final index = _currentIndex + 1;
    final selected = _selectedAnswerByQuestionId[question.id];
    final isSubmitted = _submittedQuestionIds.contains(question.id);
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              "Câu $index trên $total",
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: _primaryColor,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              "Thời gian còn lại: ${_formatRemaining(_totalRemainingSeconds)}",
              style: const TextStyle(color: Color(0xFF334155)),
            ),
            const SizedBox(height: 8),
            Text(
              question.questionText,
              style: const TextStyle(fontSize: 18),
            ),
            const SizedBox(height: 16),
            for (int i = 0; i < choices.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: ElevatedButton(
                  onPressed:
                      _isSubmitting || _isSubmittingBatch || isSubmitted
                          ? null
                          : () {
                              setState(() {
                                _selectedAnswerByQuestionId[question.id] =
                                    choices[i];
                              });
                            },
                  style: ButtonStyle(
                    backgroundColor: MaterialStateProperty.resolveWith(
                      (states) =>
                          selected == choices[i] ? Colors.black : Colors.white,
                    ),
                    foregroundColor: MaterialStateProperty.resolveWith(
                      (states) => selected == choices[i]
                          ? Colors.white
                          : _primaryColor,
                    ),
                    padding: MaterialStateProperty.all(
                      const EdgeInsets.symmetric(vertical: 14),
                    ),
                    side: MaterialStateProperty.all(
                      const BorderSide(color: _primaryColor),
                    ),
                  ),
                  child: Text("${String.fromCharCode('A'.codeUnitAt(0) + i)}. ${choices[i]}"),
                ),
              ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed:
                        _currentIndex == 0 ? null : _goToPreviousQuestion,
                    child: const Text("Quay lại"),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isSubmitting || _isSubmittingBatch
                        ? null
                        : _submitCurrentAndMoveNext,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _primaryColor,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text("Tiếp"),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _isSubmitting || _isSubmittingBatch
                  ? null
                  : _confirmSubmitExam,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: const Text("Nộp bài"),
            ),
            if (_isSubmitting) ...[
              const SizedBox(height: 8),
              const LinearProgressIndicator(),
            ],
            if (_isSubmittingBatch) ...[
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

class _ExamAttempt {
  final int userId;
  final int questionId;
  final bool correct;
  final String selectedAnswer;
  final int timeSpentMs;
  final DateTime answeredAt;

  const _ExamAttempt({
    required this.userId,
    required this.questionId,
    required this.correct,
    required this.selectedAnswer,
    required this.timeSpentMs,
    required this.answeredAt,
  });

  Map<String, dynamic> toJson() => {
        "userId": userId,
        "questionId": questionId,
        "correct": correct,
        "selectedAnswer": selectedAnswer,
        "timeSpentMs": timeSpentMs,
        "answeredAt": answeredAt.toUtc().toIso8601String(),
      };
}
