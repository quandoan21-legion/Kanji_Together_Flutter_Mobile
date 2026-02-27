import 'package:flutter/material.dart';
import '../models/lesson.dart';
import '../services/lesson_api_service.dart';
import 'questions_page.dart';

class LessonDetailPage extends StatefulWidget {
  final int lessonId;

  const LessonDetailPage({super.key, required this.lessonId});

  @override
  State<LessonDetailPage> createState() => _LessonDetailPageState();
}

class _LessonDetailPageState extends State<LessonDetailPage> {
  static const Color _primaryColor = Color(0xFF0B1020);
  static const Color _backgroundColor = Color(0xFFF8FAFC);

  final LessonApiService _api = const LessonApiService();
  bool _isLoading = false;
  LessonDetail? _detail;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchLessonDetail();
  }

  Future<void> _fetchLessonDetail() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _detail = null;
    });

    try {
      final detail = await _api.fetchLessonDetail(lessonId: widget.lessonId);
      if (!mounted) return;
      setState(() => _detail = detail);
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.toString());
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        title: const Text("Chi tiết bài học"),
        backgroundColor: _primaryColor,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _errorMessage != null
                ? _buildErrorState()
                : _detail == null
                    ? _buildEmptyState()
                    : _buildDetail(_detail!),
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
            Text(
              "Không thể tải bài học.",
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
              onPressed: _fetchLessonDetail,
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
        "Không tìm thấy bài học.",
        style: TextStyle(color: _primaryColor),
      ),
    );
  }

  Widget _buildDetail(LessonDetail detail) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          detail.description.isEmpty
              ? "Bài học ${detail.id}"
              : detail.description,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        _buildMetaRow("JLPT", "N${detail.jlpt}"),
        if (detail.status.isNotEmpty)
          _buildMetaRow("Trạng thái", detail.status),
        if (detail.kanji.isNotEmpty) _buildMetaRow("Kanji", detail.kanji),
        const SizedBox(height: 16),
        Text(
          "Kanji trong bài học này",
          style: TextStyle(
            color: _primaryColor,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        if (detail.kanjiList.isEmpty)
          const Text("Không có kanji được liệt kê.")
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: detail.kanjiList
                .map((kanji) => Chip(
                          label: Text(
                        kanji.kanji.isEmpty
                            ? "ID ${kanji.id}"
                            : kanji.kanji,
                      ),
                    ))
                .toList(),
          ),
        if (detail.kanjiIds.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            "ID Kanji",
            style: TextStyle(
              color: _primaryColor,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(detail.kanjiIds.join(", ")),
        ],
        if (detail.examIds.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            "Bài kiểm tra",
            style: TextStyle(
              color: _primaryColor,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          ...detail.examIds.map(_buildExamCard),
        ],
      ],
    );
  }

  Widget _buildExamCard(int examId) {
    return Card(
      elevation: 2,
      child: ListTile(
        title: Text("Bài kiểm tra $examId"),
        subtitle: const Text("Nhấn để bắt đầu"),
        trailing: const Icon(Icons.chevron_right),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => QuestionsPage(examId: examId),
            ),
          );
        },
      ),
    );
  }

  Widget _buildMetaRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Text(
            "$label: ",
            style: TextStyle(
              color: _primaryColor,
              fontWeight: FontWeight.w600,
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
