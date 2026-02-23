import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/question.dart';
import '../providers/auth_provider.dart';
import '../services/question_api_service.dart';

class QuestionAnswerPage extends StatefulWidget {
  final Question question;
  final int kanjiId;

  const QuestionAnswerPage({
    super.key,
    required this.question,
    required this.kanjiId,
  });

  @override
  State<QuestionAnswerPage> createState() => _QuestionAnswerPageState();
}

class _QuestionAnswerPageState extends State<QuestionAnswerPage> {
  static const Color _primaryColor = Color(0xFF0B1020);
  static const Color _backgroundColor = Color(0xFFF8FAFC);

  final QuestionApiService _api = const QuestionApiService();
  final DateTime _startTime = DateTime.now();

  Question? _question;
  List<_AnswerChoice> _choices = [];
  String? _selectedLetter;
  bool _isSubmitting = false;
  bool? _isCorrect;
  bool _isSubmitted = false;
  bool _isLoadingQuestion = false;

  @override
  void initState() {
    super.initState();
    _question = widget.question;
    _choices = _choicesFor(widget.question);
    _loadQuestionDetail();
  }

  List<_AnswerChoice> _choicesFor(Question question) {
    final texts = [
      question.correctAnswer,
      question.wrongAnswer1,
      question.wrongAnswer2,
      question.wrongAnswer3,
    ].where((t) => t.trim().isNotEmpty).toList();

    texts.shuffle();

    final choices = <_AnswerChoice>[];
    for (int i = 0; i < texts.length; i++) {
      choices.add(_AnswerChoice(
        letter: String.fromCharCode('A'.codeUnitAt(0) + i),
        text: texts[i],
      ));
    }

    return choices;
  }

  Future<void> _loadQuestionDetail() async {
    setState(() => _isLoadingQuestion = true);
    try {
      debugPrint("Loading question detail id=${widget.question.id}");
      final detail = await _api.fetchQuestionById(id: widget.question.id);
      if (!mounted) return;
      setState(() {
        _question = detail;
        _choices = _choicesFor(detail);
        _selectedLetter = null;
        _isSubmitted = false;
        _isCorrect = null;
        _isLoadingQuestion = false;
      });
      debugPrint(
        "Question detail loaded: correct=${detail.correctAnswer}, wrong1=${detail.wrongAnswer1}, wrong2=${detail.wrongAnswer2}, wrong3=${detail.wrongAnswer3}",
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoadingQuestion = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to load question detail: $e")),
      );
      debugPrint("Question detail load failed: $e");
    }
  }

  Future<void> _submitAnswer() async {
    if (_isSubmitting) return;
    if (_selectedLetter == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select an answer.")),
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

    final question = _question ?? widget.question;
    final selected = _choices.firstWhere(
      (choice) => choice.letter == _selectedLetter,
      orElse: () => const _AnswerChoice(letter: "", text: ""),
    );
    final isCorrect = selected.text.trim() == question.correctAnswer.trim();
    final now = DateTime.now();
    final timeSpentMs = now.difference(_startTime).inMilliseconds;

    setState(() => _isSubmitting = true);
    try {
      await _api.submitQuestionAttempt(
        userId: userId,
        questionId: widget.question.id,
        correct: isCorrect,
        selectedAnswer: _selectedLetter ?? "",
        timeSpentMs: timeSpentMs,
        answeredAt: now,
      );
      if (!mounted) return;
      setState(() {
        _isCorrect = isCorrect;
        _isSubmitted = true;
      });
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final question = _question ?? widget.question;
    debugPrint(
      "Question answers: correct=${question.correctAnswer}, wrong1=${question.wrongAnswer1}, wrong2=${question.wrongAnswer2}, wrong3=${question.wrongAnswer3}, choices=${_choices.length}",
    );

    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        title: const Text("Question"),
        backgroundColor: _primaryColor,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              question.questionText,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: _primaryColor,
              ),
            ),
            const SizedBox(height: 16),
            if (_isLoadingQuestion) ...[
              const LinearProgressIndicator(),
              const SizedBox(height: 12),
            ],
            Column(
              children: _choices
                  .map(
                    (choice) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: (!_isSubmitting && !_isSubmitted)
                              ? () {
                                  setState(
                                    () => _selectedLetter = choice.letter,
                                  );
                                }
                              : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _selectedLetter == choice.letter
                                ? _primaryColor
                                : Colors.white,
                            foregroundColor: _selectedLetter == choice.letter
                                ? Colors.white
                                : _primaryColor,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(
                              vertical: 14,
                              horizontal: 16,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: const BorderSide(color: Color(0xFFE2E8F0)),
                            ),
                          ),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              "${choice.letter}. ${choice.displayText}",
                              style: const TextStyle(fontSize: 16),
                            ),
                          ),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
            if (_isCorrect != null) ...[
              const SizedBox(height: 8),
              Text(
                _isCorrect! ? "Correct answer." : "Incorrect answer.",
                style: TextStyle(
                  color: _isCorrect! ? Colors.green : Colors.red,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (!_isCorrect!)
                Text(
                  "Correct: ${question.correctAnswer}",
                  style: const TextStyle(color: Color(0xFF334155)),
                ),
            ],
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isSubmitting
                    ? null
                    : (_isSubmitted
                        ? () => Navigator.of(context).pop(true)
                        : _submitAnswer),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: Text(
                  _isSubmitting
                      ? "Submitting..."
                      : (_isSubmitted ? "Back to Kanji" : "Submit Answer"),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnswerChoice {
  final String letter;
  final String text;
  final bool isEnabled;
  final String displayText;

  const _AnswerChoice({
    required this.letter,
    required this.text,
    this.isEnabled = true,
    String? displayText,
  }) : displayText = displayText ?? text;

  _AnswerChoice copyWith({
    bool? isEnabled,
    String? displayText,
  }) {
    return _AnswerChoice(
      letter: letter,
      text: text,
      isEnabled: isEnabled ?? this.isEnabled,
      displayText: displayText ?? this.displayText,
    );
  }
}
