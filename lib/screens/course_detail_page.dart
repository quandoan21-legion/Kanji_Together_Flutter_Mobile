import 'package:flutter/material.dart';
import '../models/course.dart';
import '../models/lesson.dart';
import '../services/course_api_service.dart';
import '../services/lesson_api_service.dart';
import 'lesson_kanji_learning_page.dart';

class CourseDetailPage extends StatefulWidget {
  final int courseId;

  const CourseDetailPage({super.key, required this.courseId});

  @override
  State<CourseDetailPage> createState() => _CourseDetailPageState();
}

class _CourseDetailPageState extends State<CourseDetailPage> {
  static const Color _primaryColor = Color(0xFF0B1020);
  static const Color _backgroundColor = Color(0xFFF8FAFC);

  final CourseApiService _api = const CourseApiService();
  final LessonApiService _lessonApi = const LessonApiService();

  bool _isLoading = false;
  Course? _course;
  String? _errorMessage;
  bool _isLoadingLessons = false;
  final Map<int, LessonDetail> _lessonDetails = {};
  final Map<int, String> _lessonErrors = {};

  @override
  void initState() {
    super.initState();
    _fetchCourseDetail();
  }

  Future<void> _fetchCourseDetail() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _course = null;
      _lessonDetails.clear();
      _lessonErrors.clear();
    });

    try {
      final course = await _api.fetchCourseDetail(id: widget.courseId);
      if (!mounted) return;
      setState(() => _course = course);
      if (course.lessonIds.isNotEmpty) {
        _fetchLessons(course.lessonIds);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.toString());
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _fetchLessons(List<int> lessonIds) async {
    setState(() => _isLoadingLessons = true);
    try {
      for (final id in lessonIds) {
        try {
          final detail = await _lessonApi.fetchLessonDetail(lessonId: id);
          if (!mounted) return;
          setState(() => _lessonDetails[id] = detail);
        } catch (e) {
          if (!mounted) return;
          setState(() => _lessonErrors[id] = e.toString());
        }
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        for (final id in lessonIds) {
          _lessonErrors[id] = e.toString();
        }
      });
    } finally {
      if (mounted) {
        setState(() => _isLoadingLessons = false);
      }
    }
  }

  void _openLesson(int lessonId) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LessonKanjiLearningPage(lessonId: lessonId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        title: const Text("Chi tiết khóa học"),
        backgroundColor: _primaryColor,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _errorMessage != null
                ? _buildErrorState()
                : _course == null
                    ? _buildEmptyState()
                    : _buildDetail(_course!),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              "Không thể tải khóa học.",
              style: TextStyle(
                color: _primaryColor,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _errorMessage ?? "Lỗi không xác định.",
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _fetchCourseDetail,
              child: const Text("Thử lại"),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return const Center(
      child: Text(
        "Không tìm thấy khóa học.",
        style: TextStyle(color: _primaryColor),
      ),
    );
  }

  Widget _buildDetail(Course course) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (course.coverImageUrl.isNotEmpty)
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: Image.network(
                course.coverImageUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _buildCoverFallback(),
              ),
            ),
          )
        else
          _buildCoverFallback(),
        const SizedBox(height: 16),
        Text(
          course.name.isEmpty ? "Khóa học ${course.id}" : course.name,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
        ),
        if (course.category.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            course.category,
            style: const TextStyle(color: Color(0xFF475569)),
          ),
        ],
        if (course.timeToFinish.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            "Thời gian hoàn thành: ${course.timeToFinish}",
            style: const TextStyle(color: Color(0xFF64748B)),
          ),
        ],
        if (course.description.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(course.description),
        ],
        const SizedBox(height: 20),
        Text(
          "Bài học",
          style: TextStyle(
            color: _primaryColor,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        if (course.lessonIds.isEmpty)
          const Text("Không có bài học trong khóa học này.")
        else if (_isLoadingLessons && _lessonDetails.isEmpty)
          const LinearProgressIndicator()
        else
          ...course.lessonIds.map(_buildLessonTile),
      ],
    );
  }

  Widget _buildLessonTile(int lessonId) {
    final detail = _lessonDetails[lessonId];
    final error = _lessonErrors[lessonId];
    final title = detail?.description.isNotEmpty == true
        ? detail!.description
        : "Bài học $lessonId";
    final subtitle = detail != null ? "JLPT N${detail.jlpt}" : null;
    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        title: Text(title),
        subtitle: subtitle != null ? Text(subtitle) : null,
        trailing: error != null
            ? const Icon(Icons.warning_amber_rounded, color: Colors.orange)
            : const Icon(Icons.chevron_right),
        onTap: () => _openLesson(lessonId),
      ),
    );
  }

  Widget _buildCoverFallback() {
    return Container(
      height: 180,
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFFE2E8F0),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Icon(Icons.school, size: 56, color: Color(0xFF94A3B8)),
    );
  }
}
