class Course {
  final int id;
  final String name;
  final String description;
  final String category;
  final String thumbnailUrl;
  final String coverImageUrl;
  final String timeToFinish;
  final List<int> lessonIds;

  const Course({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.thumbnailUrl,
    required this.coverImageUrl,
    required this.timeToFinish,
    required this.lessonIds,
  });

  factory Course.fromJson(Map<String, dynamic> json) {
    return Course(
      id: _parseInt(json["id"]) ?? 0,
      name: (json["name"] ?? "").toString(),
      description: (json["description"] ?? "").toString(),
      category: (json["category"] ?? "").toString(),
      thumbnailUrl:
          (json["thumbnail_url"] ?? json["thumbnailUrl"] ?? "").toString(),
      coverImageUrl:
          (json["cover_image_url"] ?? json["coverImageUrl"] ?? "").toString(),
      timeToFinish:
          (json["time_to_finish"] ?? json["timeToFinish"] ?? "").toString(),
      lessonIds: _parseIntList(json["lesson_ids"] ?? json["lessonIds"]),
    );
  }

  static int? _parseInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? "");
  }

  static List<int> _parseIntList(dynamic value) {
    if (value is List) {
      return value
          .map((item) => _parseInt(item))
          .whereType<int>()
          .toList();
    }
    return const [];
  }
}
