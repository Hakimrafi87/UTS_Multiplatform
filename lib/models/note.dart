class Note {
  final String id;
  final String title;
  final String content;
  final DateTime createdAt;
  DateTime lastModified;
  int imageCount;

  Note({
    required this.id,
    required this.title,
    required this.content,
    required this.createdAt,
    required this.lastModified,
    this.imageCount = 0,
  });

  // Convert Note to JSON for storage
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'content': content,
      'createdAt': createdAt.toIso8601String(),
      'lastModified': lastModified.toIso8601String(),
      'imageCount': imageCount,
    };
  }

  // Create Note from JSON
  factory Note.fromJson(Map<String, dynamic> json) {
    return Note(
      id: json['id'] as String,
      title: json['title'] as String,
      content: json['content'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      lastModified: DateTime.parse(json['lastModified'] as String),
      imageCount: json['imageCount'] as int? ?? 0,
    );
  }

  // Create a copy with modifications
  Note copyWith({
    String? id,
    String? title,
    String? content,
    DateTime? createdAt,
    DateTime? lastModified,
    int? imageCount,
  }) {
    return Note(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      createdAt: createdAt ?? this.createdAt,
      lastModified: lastModified ?? this.lastModified,
      imageCount: imageCount ?? this.imageCount,
    );
  }

  @override
  String toString() => 'Note(id: $id, title: $title, imageCount: $imageCount)';
}
