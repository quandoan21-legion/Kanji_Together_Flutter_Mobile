import 'package:flutter/material.dart';

class KanjiStoryActions extends StatelessWidget {
  static const Color _primaryColor = Color(0xFF0B1020);

  final bool isGeneratingStory;
  final VoidCallback onGenerateStory;
  final VoidCallback onSubmit;

  const KanjiStoryActions({
    super.key,
    required this.isGeneratingStory,
    required this.onGenerateStory,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        ElevatedButton(
          onPressed: isGeneratingStory ? null : onGenerateStory,
          style: ElevatedButton.styleFrom(
            backgroundColor: _primaryColor,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
          ),
          child: Text(
            isGeneratingStory ? "ĐANG TẠO..." : "TẠO TRUYỆN AI",
          ),
        ),
        ElevatedButton(
          onPressed: onSubmit,
          style: ElevatedButton.styleFrom(
            backgroundColor: _primaryColor,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
          ),
          child: const Text("GỬI TRUYỆN"),
        ),
      ],
    );
  }
}
