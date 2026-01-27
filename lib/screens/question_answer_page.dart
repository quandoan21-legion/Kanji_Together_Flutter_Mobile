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

  String? _selectedLetter;
  bool _isSubmitting = false;
  bool? _isCorrect;
  bool _isSubmitted = false;

  List<_AnswerChoice> _choicesFor(Question question) {
    return [
      _AnswerChoice(letter: "A", text: question.correctAnswer),
      _AnswerChoice(letter: "B", text: question.wrongAnswer1),
      _AnswerChoice(letter: "C", text: question.wrongAnswer2),
      _AnswerChoice(letter: "D", text: question.wrongAnswer3),
    ].where((choice) => choice.text.trim().isNotEmpty).toList();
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

    final choices = _choicesFor(widget.question);
    final selected = choices.firstWhere(
      (choice) => choice.letter == _selectedLetter,
      orElse: () => const _AnswerChoice(letter: "", text: ""),
    );
    final isCorrect =
        selected.text.trim() == widget.question.correctAnswer.trim();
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isCorrect ? "Correct!" : "Answer saved."),
        ),
      );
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

  @override
  Widget build(BuildContext context) {
    final question = widget.question;
    final choices = _choicesFor(question);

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
            ...choices.map((choice) {
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                child: RadioListTile<String>(
                  value: choice.letter,
                  groupValue: _selectedLetter,
                  onChanged: _isSubmitting ? null : (value) {
                    setState(() => _selectedLetter = value);
                  },
                  title: Text("${choice.letter}. ${choice.text}"),
                ),
              );
            }),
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

  const _AnswerChoice({required this.letter, required this.text});
}
