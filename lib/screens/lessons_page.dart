import 'package:flutter/material.dart';
import '../models/lesson.dart';
import '../services/lesson_api_service.dart';
import 'lesson_detail_page.dart';

class LessonsPage extends StatefulWidget {
  const LessonsPage({super.key});

  @override
  State<LessonsPage> createState() => _LessonsPageState();
}

class _LessonsPageState extends State<LessonsPage> {
  static const Color _primaryColor = Color(0xFF0B1020);
  static const Color _backgroundColor = Color(0xFFF8FAFC);

  final LessonApiService _api = const LessonApiService();
  bool _isLoading = false;
  List<LessonSummary> _lessons = [];

  @override
  void initState() {
    super.initState();
    _fetchLessons();
  }

  Future<void> _fetchLessons() async {
    setState(() {
      _isLoading = true;
      _lessons = [];
    });

    try {
      final lessons = await _api.fetchLessons();
      if (!mounted) return;
      setState(() => _lessons = lessons);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to load lessons: $e")),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _openLesson(LessonSummary lesson) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LessonDetailPage(lessonId: lesson.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final showLoading = _isLoading && _lessons.isEmpty;
    final showEmpty = !_isLoading && _lessons.isEmpty;
    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        title: const Text("Lessons"),
        backgroundColor: _primaryColor,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _fetchLessons,
          child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            itemCount: showLoading || showEmpty ? 1 : _lessons.length,
            itemBuilder: (context, index) {
              if (showLoading) {
                return const Padding(
                  padding: EdgeInsets.only(top: 120),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (showEmpty) {
                return const Padding(
                  padding: EdgeInsets.only(top: 120),
                  child: Center(
                    child: Text(
                      "No lessons available.",
                      style: TextStyle(color: _primaryColor),
                    ),
                  ),
                );
              }
              final lesson = _lessons[index];
              return Card(
                elevation: 2,
                child: ListTile(
                  title: Text(
                    lesson.description.isEmpty
                        ? "Lesson ${lesson.id}"
                        : lesson.description,
                  ),
                  subtitle: Text("JLPT N${lesson.jlpt}"),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _openLesson(lesson),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
