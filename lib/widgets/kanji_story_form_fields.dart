import 'package:flutter/material.dart';
import 'custom_text_field.dart';

class KanjiStoryFormFields extends StatelessWidget {
  static const Color _primaryColor = Color(0xFF0B1020);
  static const Color _borderColor = Color(0xFF334155);
  static const Color _textColor = Color(0xFF0B1020);

  final TextEditingController kanjiController;
  final TextEditingController storyController;
  final bool isLoadingKanji;
  final List<Map<String, dynamic>> kanjiOptions;
  final ValueChanged<Map<String, dynamic>> onKanjiSelected;

  const KanjiStoryFormFields({
    super.key,
    required this.kanjiController,
    required this.storyController,
    required this.isLoadingKanji,
    required this.kanjiOptions,
    required this.onKanjiSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          "Tạo truyện Kanji",
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: _textColor,
          ),
        ),
        Container(
          margin: const EdgeInsets.all(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Kanji",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: _textColor,
                ),
              ),
              const SizedBox(height: 6),
              isLoadingKanji
                  ? const LinearProgressIndicator()
                  : Autocomplete<Map<String, dynamic>>(
                      displayStringForOption: (option) {
                        final kanji = option["kanji"] ?? "";
                        final meaning = option["translation"] ??
                            option["kanji_description"] ??
                            "";
                        return "$kanji - $meaning";
                      },
                      optionsBuilder: (TextEditingValue value) {
                        final query = value.text.trim().toLowerCase();
                        if (query.isEmpty) {
                          return kanjiOptions;
                        }
                        return kanjiOptions.where((option) {
                          final kanji = (option["kanji"] ?? "").toString().toLowerCase();
                          final meaning = (option["translation"] ??
                                  option["kanji_description"] ??
                                  "")
                              .toString()
                              .toLowerCase();
                          return kanji.contains(query) || meaning.contains(query);
                        });
                      },
                      onSelected: onKanjiSelected,
                      fieldViewBuilder: (context, textController, focusNode, _) {
                        textController.value = kanjiController.value;
                        return TextField(
                          controller: textController,
                          focusNode: focusNode,
                          decoration: InputDecoration(
                            hintText: "Tìm kanji",
                            hintStyle: const TextStyle(color: Color(0xFF64748B)),
                            filled: true,
                            fillColor: const Color(0xffffffff),
                            contentPadding: const EdgeInsets.all(12),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(color: _borderColor),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(color: _borderColor),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                color: _primaryColor,
                                width: 2,
                              ),
                            ),
                          ),
                          onChanged: (value) {
                            kanjiController.text = value;
                          },
                        );
                      },
                    ),
            ],
          ),
        ),
        CustomTextField(
          title: "Câu chuyện",
          titleFontSize: 20,
          placeholder: "Một câu chuyện về mặt trời mọc buổi sáng...",
          backgroundColor: const Color(0xffffffff),
          controller: storyController,
          borderRadius: 12,
          type: TextInputType.multiline,
          maxLines: 4,
        ),
      ],
    );
  }
}
