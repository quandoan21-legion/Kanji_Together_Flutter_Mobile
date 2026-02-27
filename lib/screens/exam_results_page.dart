import 'package:flutter/material.dart';
import '../models/question.dart';
import 'questions_page.dart';

class ExamResultItem {
  final Question question;
  final int selectedAnswerId;
  final bool isCorrect;
  final bool isUnanswered;

  const ExamResultItem({
    required this.question,
    required this.selectedAnswerId,
    required this.isCorrect,
    this.isUnanswered = false,
  });
}

class ExamResultsPage extends StatelessWidget {
  static const Color _primaryColor = Color(0xFF0B1020);
  static const Color _backgroundColor = Color(0xFFF8FAFC);

  final List<ExamResultItem> results;
  final int examId;
  final String? questionType;

  const ExamResultsPage({
    super.key,
    required this.results,
    required this.examId,
    this.questionType,
  });

  @override
  Widget build(BuildContext context) {
    final correctCount = results.where((item) => item.isCorrect).length;
    final total = results.length;

    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        title: const Text("Kết quả bài kiểm tra"),
        backgroundColor: _primaryColor,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              "Điểm: $correctCount / $total",
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: _primaryColor,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute(
                          builder: (_) => QuestionsPage(
                            examId: examId,
                            questionType: questionType,
                          ),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _primaryColor,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text("Làm lại bài kiểm tra"),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _primaryColor,
                      side: const BorderSide(color: _primaryColor),
                    ),
                    child: const Text("Quay lại danh sách bài kiểm tra"),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            for (final item in results) _buildResultCard(item),
          ],
        ),
      ),
    );
  }

  Widget _buildResultCard(ExamResultItem item) {
    final question = item.question;
    final selectedAnswer = item.isUnanswered
        ? "Chưa trả lời"
        : _answerTextFor(question, item.selectedAnswerId);
    final isCorrect = item.isCorrect;

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              question.questionText,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: _primaryColor,
              ),
            ),
            const SizedBox(height: 8),
            Text("Câu trả lời của bạn: $selectedAnswer"),
            Text("Đáp án đúng: ${question.correctAnswer}"),
            const SizedBox(height: 8),
            Text(
              item.isUnanswered
                  ? "Chưa trả lời"
                  : (isCorrect ? "Đúng" : "Sai"),
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: item.isUnanswered
                    ? Colors.orange
                    : (isCorrect ? Colors.green : Colors.red),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _answerTextFor(Question question, int selectedAnswerId) {
    switch (selectedAnswerId) {
      case 1:
        return question.correctAnswer;
      case 2:
        return question.wrongAnswer1;
      case 3:
        return question.wrongAnswer2;
      case 4:
        return question.wrongAnswer3;
      default:
        return "";
    }
  }
}
