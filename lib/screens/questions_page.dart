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
  final Map<int, int> _remainingSecondsByQuestionId = {};
  final Map<int, String> _selectedAnswerByQuestionId = {};
  final Set<int> _submittedQuestionIds = {};
  List<Question> _questions = [];
  int _currentIndex = 0;
  bool _isLoading = false;
  bool _isStartingExam = false;
  bool _isSubmitting = false;
  Timer? _questionTimer;
  int? _examResultId;
  int? _activeExamId;
  final List<ExamResultItem> _results = [];
  static const int _questionDurationSeconds = 120;

  @override
  void initState() {
    super.initState();
    if (widget.autoLoad) {
      _fetchQuestions();
    }
  }

  @override
  void dispose() {
    _questionTimer?.cancel();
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
      _questionTimer?.cancel();
      _remainingSecondsByQuestionId.clear();
      _selectedAnswerByQuestionId.clear();
      _submittedQuestionIds.clear();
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
        if (questions.isNotEmpty) {
          final first = questions.first;
          _remainingSecondsByQuestionId[first.id] = _questionDurationSeconds;
        }
      });
      if (questions.isNotEmpty) {
        _startQuestionTimer(questions.first);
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

  Future<bool> _submitAnswer(Question question, String selectedAnswer) async {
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
    final remaining =
        _remainingSecondsByQuestionId[question.id] ?? _questionDurationSeconds;
    final timeTakenMs =
        (_questionDurationSeconds - remaining) * 1000;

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
    _questionTimer?.cancel();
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

  void _setCurrentIndex(int index) {
    setState(() {
      _currentIndex = index;
    });
    _startQuestionTimer(_questions[index]);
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
    final success = await _submitAnswer(question, selected);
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
    final selected = _selectedAnswerByQuestionId[question.id];
    if (selected == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select an answer.")),
      );
      return;
    }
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

  void _startQuestionTimer(Question question) {
    _questionTimer?.cancel();
    if (_submittedQuestionIds.contains(question.id)) {
      return;
    }
    _remainingSecondsByQuestionId.putIfAbsent(
      question.id,
      () => _questionDurationSeconds,
    );
    _questionTimer = Timer.periodic(
      const Duration(seconds: 1),
      (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }
        if (_submittedQuestionIds.contains(question.id)) {
          timer.cancel();
          return;
        }
        final remaining = _remainingSecondsByQuestionId[question.id] ?? 0;
        if (remaining <= 0) {
          setState(() {
            _remainingSecondsByQuestionId[question.id] = 0;
          });
          timer.cancel();
          _handleTimeExpired(question);
          return;
        }
        setState(() {
          _remainingSecondsByQuestionId[question.id] = remaining - 1;
        });
      },
    );
  }

  Future<void> _handleTimeExpired(Question question) async {
    if (_submittedQuestionIds.contains(question.id)) {
      return;
    }
    final selected = _selectedAnswerByQuestionId[question.id];
    if (selected != null) {
      await _submitAnswer(question, selected);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Time's up. Moving to next question.")),
      );
    }
    if (mounted) {
      await _goToNextQuestion();
    }
  }

  String _formatRemaining(int totalSeconds) {
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    final paddedSeconds = seconds.toString().padLeft(2, "0");
    return "$minutes:$paddedSeconds";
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
    final selected = _selectedAnswerByQuestionId[question.id];
    final isSubmitted = _submittedQuestionIds.contains(question.id);
    final remaining =
        _remainingSecondsByQuestionId[question.id] ?? _questionDurationSeconds;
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
              "Time left: ${_formatRemaining(remaining)}",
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
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        selected == choice ? _primaryColor : Colors.white,
                    foregroundColor: _primaryColor,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    side: const BorderSide(color: _primaryColor),
                  ),
                  child: Text(
                    choice,
                    style: TextStyle(
                      color: selected == choice ? Colors.white : _primaryColor,
                    ),
                  ),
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
              onPressed:
                  _isSubmitting || _isStartingExam ? null : _submitCurrentAndFinish,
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
