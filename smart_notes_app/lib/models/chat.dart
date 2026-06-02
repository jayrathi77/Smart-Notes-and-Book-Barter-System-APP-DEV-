class Chat {
  final String chatId;
  final String bookId;
  final String bookTitle;
  final String buyerId;
  final String sellerId;
  final List<String> participants;
  final String lastMessage;
  final bool enabled;
  final DateTime timestamp;

  const Chat({
    required this.chatId,
    required this.bookId,
    required this.bookTitle,
    required this.buyerId,
    required this.sellerId,
    required this.participants,
    required this.lastMessage,
    required this.enabled,
    required this.timestamp,
  });

  factory Chat.fromMap(Map<String, dynamic> map) {
    return Chat(
      chatId: map['chatId'] as String? ?? '',
      bookId: map['bookId'] as String? ?? '',
      bookTitle: map['bookTitle'] as String? ?? 'Book',
      buyerId: map['buyerId'] as String? ?? '',
      sellerId: map['sellerId'] as String? ?? '',
      participants: List<String>.from(map['participants'] ?? <String>[]),
      lastMessage: map['lastMessage'] as String? ?? '',
      enabled: map['enabled'] as bool? ?? false,
      timestamp: _readDate(map['timestamp']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'chatId': chatId,
      'bookId': bookId,
      'bookTitle': bookTitle,
      'buyerId': buyerId,
      'sellerId': sellerId,
      'participants': participants,
      'lastMessage': lastMessage,
      'enabled': enabled,
      'timestamp': timestamp.toIso8601String(),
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