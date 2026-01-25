import 'dart:async';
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
  final Map<int, String> _selectedAnswerByQuestionId = {};
  final Set<int> _submittedQuestionIds = {};
  List<Question> _questions = [];
  int _currentIndex = 0;
  bool _isLoading = false;
  bool _isStartingExam = false;
  bool _isSubmitting = false;
  Timer? _examTimer;
  DateTime? _questionStartTime;
  int? _examResultId;
  int? _activeExamId;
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
        const SnackBar(content: Text("Missing exam id.")),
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
      _examResultId = null;
      _activeExamId = examId;
      _totalRemainingSeconds = 0;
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
        _totalRemainingSeconds = questions.length * _secondsPerQuestion;
      });
      if (questions.isNotEmpty) {
        _startExamTimer();
      }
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

  Future<bool> _submitAnswer(
    Question question,
    String selectedAnswer, {
    bool isUnanswered = false,
  }) async {
    if (_isSubmitting || _questions.isEmpty) return false;

    final examResultId = _examResultId;
    if (examResultId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Exam has not started yet.")),
      );
      return false;
    }

    final userId = context.read<AuthProvider>().user?.id;
    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Missing user id.")),
      );
      return false;
    }

    final selectedAnswerId = _selectedAnswerIdFor(question, selectedAnswer);
    if (selectedAnswerId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Invalid answer selection.")),
      );
      return false;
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
      if (!mounted) return false;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "Answer saved.",
          ),
        ),
      );
      _submittedQuestionIds.add(question.id);
      _results.add(
        ExamResultItem(
          question: question,
          selectedAnswerId: selectedAnswerId,
          isCorrect: result.isCorrect,
          isUnanswered: isUnanswered,
        ),
      );
      return true;
    } catch (e) {
      if (!mounted) return false;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to submit answer: $e")),
      );
      return false;
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  void _finishExam() {
    final examId = _activeExamId ?? _resolveExamId();
    if (examId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Missing exam id.")),
      );
      return;
    }
    _examTimer?.cancel();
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
            child: const Text("Cancel"),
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
      title: "Submit Exam?",
      message:
          "If you go back now, your current session will be submitted. Continue?",
      confirmLabel: "Submit",
      onConfirm: _submitCurrentAndFinish,
    );
    return false;
  }

  Future<void> _confirmSubmitExam() async {
    await _showConfirmDialog(
      title: "Submit Exam?",
      message: "Are you sure you want to submit the exam?",
      confirmLabel: "Submit",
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
      _finishExam();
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
        const SnackBar(content: Text("Please select an answer.")),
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
      _finishExam();
      return;
    }
    final selected = _selectedAnswerByQuestionId[question.id] ??
        _autoWrongAnswerFor(question);
    final success = await _submitAnswer(question, selected);
    if (mounted && success) {
      _finishExam();
    }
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
          const SnackBar(content: Text("Time's up. Exam submitted.")),
        );
      }
    }
    if (mounted) {
      _finishExam();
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
          title: const Text("Questions"),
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
              "Question $index of $total",
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: _primaryColor,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              "Time left: ${_formatRemaining(_totalRemainingSeconds)}",
              style: const TextStyle(color: Color(0xFF334155)),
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
                      _isSubmitting ||
                              _isStartingExam ||
                              _examResultId == null ||
                              isSubmitted
                          ? null
                          : () {
                              setState(() {
                                _selectedAnswerByQuestionId[question.id] =
                                    choice;
                              });
                            },
                  style: ButtonStyle(
                    backgroundColor: MaterialStateProperty.resolveWith(
                      (states) =>
                          selected == choice ? Colors.black : Colors.white,
                    ),
                    foregroundColor: MaterialStateProperty.resolveWith(
                      (states) => selected == choice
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
                  child: Text(choice),
                ),
              ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed:
                        _currentIndex == 0 ? null : _goToPreviousQuestion,
                    child: const Text("Back"),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isSubmitting || _isStartingExam
                        ? null
                        : _submitCurrentAndMoveNext,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _primaryColor,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text("Next"),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _isSubmitting || _isStartingExam
                  ? null
                  : _confirmSubmitExam,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: const Text("Submit Exam"),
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
