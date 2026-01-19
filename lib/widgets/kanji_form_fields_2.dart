import 'package:flutter/material.dart';
import 'custom_text_field.dart';

class KanjiFormFields extends StatelessWidget {
  final TextEditingController kanjiController;
  final TextEditingController meaningController;
  final TextEditingController onyomiController;
  final TextEditingController kunyomiController;
  final TextEditingController levelController;

  const KanjiFormFields({
    super.key,
    required this.kanjiController,
    required this.meaningController,
    required this.onyomiController,
    required this.kunyomiController,
    required this.levelController,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          "Create Kanji",
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        CustomTextField(
          title: "Câu ví dụ(*)",
          titleFontSize: 20,
          placeholder:
              "VD:私たちは教師です Chúng tôi là giáo viên これはペンです Đây là cái bút",
          backgroundColor: const Color(0xffffffff),
          controller: levelController,
          borderRadius: 12,
          type: TextInputType.number,
        ),
        CustomTextField(
          title: "Từ vựng(*)",
          titleFontSize: 20,
          placeholder: "VD:経て- Đi qua 走り- Chạy",
          backgroundColor: const Color(0xffffffff),
          controller: onyomiController,
          borderRadius: 12,
          type: TextInputType.text,
        ),
        CustomTextField(
          title: "Câu chuyện ghi nhớ(*)",
          titleFontSize: 20,
          placeholder: "",
          backgroundColor: const Color(0xffffffff),
          controller: onyomiController,
          borderRadius: 12,
          type: TextInputType.text,
        ),
        CustomTextField(
          title: "Bộ thành phần(Components-Tùy chọn)",
          titleFontSize: 20,
          placeholder: "VD:やる Làm",
          backgroundColor: const Color(0xffffffff),
          controller: kunyomiController,
          borderRadius: 12,
          type: TextInputType.text,
        ),
        CustomTextField(
          title: "Bộ thủ(Radical*)",
          titleFontSize: 20,
          placeholder: "VD:喜",
          backgroundColor: const Color(0xffffffff),
          controller: onyomiController,
          borderRadius: 12,
          type: TextInputType.text,
        ),
        CustomTextField(
          title: "URL ảnh cách viết(GIF/SVG*)",
          titleFontSize: 20,
          placeholder: "",
          backgroundColor: const Color(0xffffffff),
          controller: kunyomiController,
          borderRadius: 12,
          type: TextInputType.text,
        ),
        CustomTextField(
          title: "Số nét(*)",
          titleFontSize: 20,
          placeholder: "",
          backgroundColor: const Color(0xffffffff),
          controller: onyomiController,
          borderRadius: 12,
          type: TextInputType.text,
        ),
        CustomTextField(
          title: "Kunyomi(Âm Kun-mỗi cách đọc 1 dòng*)",
          titleFontSize: 20,
          placeholder: "VD:あ.う    あ.わせる    あつ.まる",
          backgroundColor: const Color(0xffffffff),
          controller: kunyomiController,
          borderRadius: 12,
          type: TextInputType.text,
        ),
        CustomTextField(
          title: "Onyomi(Âm On-mỗi cách đọc 1 dòng *)",
          titleFontSize: 20,
          placeholder: "VD:カイ    エ",
          backgroundColor: const Color(0xffffffff),
          controller: onyomiController,
          borderRadius: 12,
          type: TextInputType.text,
        ),
        CustomTextField(
          title: "Nghĩa Tiếng Việt(*)",
          titleFontSize: 20,
          placeholder: "",
          backgroundColor: const Color(0xffffffff),
          controller: meaningController,
          borderRadius: 12,
          type: TextInputType.text,
        ),
        CustomTextField(
          title: "Cấp đọ JPT(*)",
          titleFontSize: 20,
          placeholder: "1-5",
          backgroundColor: const Color(0xffffffff),
          controller: kanjiController,
          borderRadius: 12,
          type: TextInputType.text,
        ),
        CustomTextField(
          title: "Hán Việt(*)",
          titleFontSize: 20,
          placeholder: "VD:退職 Hưu",
          backgroundColor: const Color(0xffffffff),
          controller: kanjiController,
          borderRadius: 12,
          type: TextInputType.text,
        ),
        CustomTextField(
          title: "Chữ Kanji(*)",
          titleFontSize: 20,
          placeholder: "VD:会",
          backgroundColor: const Color(0xffffffff),
          controller: kanjiController,
          borderRadius: 12,
          type: TextInputType.text,
        ),
      ],
    );
  }
}
