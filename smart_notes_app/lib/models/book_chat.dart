class BookChat {
  final String id;
  final String bookId;
  final String requestId;
  final String user1Id;
  final String user2Id;
  final DateTime createdAt;

  const BookChat({
    required this.id,
    required this.bookId,
    required this.requestId,
    required this.user1Id,
    required this.user2Id,
    required this.createdAt,
  });

  factory BookChat.fromMap(Map<String, dynamic> map) {
    return BookChat(
      id: map['id'] as String? ?? '',
      bookId: map['book_id'] as String? ?? '',
      requestId: map['request_id'] as String? ?? '',
      user1Id: map['user1_id'] as String? ?? '',
      user2Id: map['user2_id'] as String? ?? '',
      createdAt: _readDate(map['created_at']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'book_id': bookId,
      'request_id': requestId,
      'user1_id': user1Id,
      'user2_id': user2Id,
      'created_at': createdAt.toIso8601String(),
    };
  }

  bool isParticipant(String userId) {
    return user1Id == userId || user2Id == userId;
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
