class Note {
  final String id;
  String title;
  String content;
  DateTime updatedAt;

  // TÍNH NĂNG MỚI: Lưu trữ đường dẫn Media
  List<String> imagePaths;
  List<String> videoPaths;
  String? drawingPath;

  Note({
    required this.id,
    required this.title,
    required this.content,
    required this.updatedAt,
    this.imagePaths = const [],
    this.videoPaths = const [],
    this.drawingPath,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'content': content,
    'updatedAt': updatedAt.toIso8601String(),
    'imagePaths': imagePaths,
    'videoPaths': videoPaths,
    'drawingPath': drawingPath,
  };

  factory Note.fromJson(Map<String, dynamic> json) => Note(
    id: json['id'],
    title: json['title'],
    content: json['content'],
    updatedAt: DateTime.parse(json['updatedAt']),
    // Đọc danh sách an toàn
    imagePaths: List<String>.from(json['imagePaths'] ?? []),
    videoPaths: List<String>.from(json['videoPaths'] ?? []),
    drawingPath: json['drawingPath'],
  );
}