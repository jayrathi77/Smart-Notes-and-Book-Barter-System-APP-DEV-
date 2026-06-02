class Message {
  final String id;
  final String senderId;
  final String text;
  final String? fileUrl;
  final String? fileType;
  final DateTime timestamp;

  const Message({
    required this.id,
    required this.senderId,
    required this.text,
    this.fileUrl,
    this.fileType,
    required this.timestamp,
  });

  factory Message.fromMap(Map<String, dynamic> map) {
    return Message(
      id: map['id'] as String? ?? '',
      senderId: map['senderId'] as String? ?? '',
      text: map['text'] as String? ?? '',
      fileUrl: map['fileUrl'] as String?,
      fileType: map['fileType'] as String?,
      timestamp: _readDate(map['timestamp']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'senderId': senderId,
      'text': text,
      'fileUrl': fileUrl,
      'fileType': fileType,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  bool get isText => fileUrl == null;
  bool get isFile => fileUrl != null;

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