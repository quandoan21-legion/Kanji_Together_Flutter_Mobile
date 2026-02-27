import 'package:flutter/material.dart';
import '../models/exam.dart';
import '../services/exam_api_service.dart';
import 'questions_page.dart';

class ExamsPage extends StatefulWidget {
  const ExamsPage({super.key});

  @override
  State<ExamsPage> createState() => _ExamsPageState();
}

class _ExamsPageState extends State<ExamsPage> {
  static const Color _primaryColor = Color(0xFF0B1020);
  static const Color _backgroundColor = Color(0xFFF8FAFC);

  final ExamApiService _api = const ExamApiService();
  bool _isLoading = false;
  List<Exam> _exams = [];

  @override
  void initState() {
    super.initState();
    _fetchExams();
  }

  Future<void> _fetchExams() async {
    setState(() {
      _isLoading = true;
      _exams = [];
    });

    try {
      final exams = await _api.fetchExams();
      if (!mounted) return;
      setState(() => _exams = exams);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Không thể tải bài kiểm tra: $e")),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _openExam(Exam exam) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => QuestionsPage(examId: exam.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        title: const Text("Bài kiểm tra"),
        backgroundColor: _primaryColor,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _fetchExams,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (_isLoading)
                const Center(child: CircularProgressIndicator())
              else if (_exams.isEmpty)
                const Center(
                  child: Text(
                    "Không có bài kiểm tra.",
                    style: TextStyle(color: _primaryColor),
                  ),
                )
              else
                ..._exams.map(_buildExamCard),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExamCard(Exam exam) {
    return Card(
      elevation: 2,
      child: ListTile(
        title: Text(exam.name.isEmpty ? "Bài kiểm tra ${exam.id}" : exam.name),
        subtitle: exam.totalQuestion == null
            ? null
            : Text("Số câu hỏi: ${exam.totalQuestion}"),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => _openExam(exam),
      ),
    );
  }
}
