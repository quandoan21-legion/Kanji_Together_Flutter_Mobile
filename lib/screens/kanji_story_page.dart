import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/kanji_api_service.dart';
import '../widgets/kanji_story_actions.dart';
import '../widgets/kanji_story_form_fields.dart';
import '../providers/auth_provider.dart';

class KanjiStoryPage extends StatefulWidget {
  const KanjiStoryPage({super.key});

  @override
  State<KanjiStoryPage> createState() => _KanjiStoryPageState();
}

class _KanjiStoryPageState extends State<KanjiStoryPage> {
  static const Color _primaryColor = Color(0xFF0B1020);
  static const Color _backgroundColor = Color(0xFFF8FAFC);

  final _formKey = GlobalKey<FormState>();

  final kanjiController = TextEditingController();
  final storyController = TextEditingController();

  bool isGeneratingStory = false;
  bool isLoadingKanji = true;

  List<Map<String, dynamic>> kanjiOptions = [];
  int? selectedKanjiId;

  final KanjiApiService _api = const KanjiApiService();

  @override
  void initState() {
    super.initState();
    _loadKanjiOptions();
  }

  Future<void> _loadKanjiOptions() async {
    setState(() => isLoadingKanji = true);
    try {
      final userId = context.read<AuthProvider>().user?.id;
      final list = await _api.fetchKanjiList(createdBy: userId);
      setState(() {
        kanjiOptions = list
            .whereType<Map<String, dynamic>>()
            .toList();
        isLoadingKanji = false;
      });
    } catch (e) {
      setState(() => isLoadingKanji = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Không thể tải danh sách kanji: $e")),
      );
    }
  }

  void _handleKanjiSelected(Map<String, dynamic> option) {
    setState(() {
      selectedKanjiId = option["id"] is int
          ? option["id"] as int
          : int.tryParse(option["id"]?.toString() ?? "");
      kanjiController.text = option["kanji"]?.toString() ?? kanjiController.text;
    });
  }

  Future<void> generateAiStory() async {
    if (kanjiController.text.trim().isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Vui lòng nhập Kanji để tạo truyện.")),
      );
      return;
    }

    setState(() => isGeneratingStory = true);

    final data = {
      "kanji": kanjiController.text.trim(),
    };

    try {
      final story = await _api.generateAiStory(data);
      setState(() {
        storyController.text = story;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Không thể tạo truyện: $e")),
      );
    } finally {
      if (mounted) {
        setState(() => isGeneratingStory = false);
      }
    }
  }

  Future<void> submitStory() async {
    FocusScope.of(context).unfocus();
    if (selectedKanjiId == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Vui lòng chọn Kanji.")),
      );
      return;
    }
    if (storyController.text.trim().isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Vui lòng nhập câu chuyện.")),
      );
      return;
    }

    final user = context.read<AuthProvider>().user;
    debugPrint("Selected kanji ID: $selectedKanjiId");
    
    final data = {
      "kanji_text": kanjiController.text.trim(),
      "kanji_story": storyController.text.trim(),
      "kanji_id": selectedKanjiId,
      "status": "PENDING",
      "user_email": user?.email ?? "qdon21@gmail.com",
    };

    try {
      await _api.createKanjiStory(data);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Tạo truyện thành công.")),
      );
      kanjiController.clear();
      storyController.clear();
      setState(() {
        selectedKanjiId = null;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Không thể gửi truyện: $e")),
      );
    }
  }

  @override
  void dispose() {
    kanjiController.dispose();
    storyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        title: const Text('Tạo truyện Kanji'),
        backgroundColor: _primaryColor,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Center(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                KanjiStoryFormFields(
                  kanjiController: kanjiController,
                  storyController: storyController,
                  isLoadingKanji: isLoadingKanji,
                  kanjiOptions: kanjiOptions,
                  onKanjiSelected: _handleKanjiSelected,
                ),
                KanjiStoryActions(
                  isGeneratingStory: isGeneratingStory,
                  onGenerateStory: generateAiStory,
                  onSubmit: submitStory,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
