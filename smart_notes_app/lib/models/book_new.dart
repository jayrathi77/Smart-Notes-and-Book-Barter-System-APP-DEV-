class Book {
  final String id;
  final String title;
  final String author;
  final String userId;
  final bool available;
  final DateTime createdAt;

  const Book({
    required this.id,
    required this.title,
    required this.author,
    required this.userId,
    this.available = true,
    required this.createdAt,
  });

  factory Book.fromMap(Map<String, dynamic> map) {
    return Book(
      id: map['id'] as String? ?? '',
      title: map['title'] as String? ?? '',
      author: map['author'] as String? ?? '',
      userId: map['user_id'] as String? ?? '',
      available: map['available'] as bool? ?? true,
      createdAt: _readDate(map['created_at']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'author': author,
      'user_id': userId,
      'available': available,
      'created_at': createdAt.toIso8601String(),
    };
  }

  static DateTime _readDate(dynamic value) {
    if (value is String) {
      return DateTime.parse(value);
    }
    if (value is DateTime) {
      return value;
    }
    return DateTime.now();
  }
}
