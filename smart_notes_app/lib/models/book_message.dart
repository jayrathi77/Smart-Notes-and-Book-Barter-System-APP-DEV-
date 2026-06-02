class BookMessage {
  final String id;
  final String chatId;
  final String senderId;
  final String message;
  final DateTime createdAt;

  const BookMessage({
    required this.id,
    required this.chatId,
    required this.senderId,
    required this.message,
    required this.createdAt,
  });

  factory BookMessage.fromMap(Map<String, dynamic> map) {
    return BookMessage(
      id: map['id'] as String? ?? '',
      chatId: map['chat_id'] as String? ?? '',
      senderId: map['sender_id'] as String? ?? '',
      message: map['message'] as String? ?? '',
      createdAt: _readDate(map['created_at']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'chat_id': chatId,
      'sender_id': senderId,
      'message': message,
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
