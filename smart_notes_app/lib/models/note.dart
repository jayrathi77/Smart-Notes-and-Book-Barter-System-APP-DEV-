class Note {
  final String id;
  final String title;
  final String subject;
  final String description;
  final String fileUrl;
  final String priceLabel;
  final String ownerId;
  final String ownerName;
  final String type;
  final DateTime createdAt;

  const Note({
    required this.id,
    required this.title,
    required this.subject,
    required this.description,
    required this.fileUrl,
    required this.priceLabel,
    required this.ownerId,
    required this.ownerName,
    required this.type,
    required this.createdAt,
  });

  factory Note.fromMap(Map<String, dynamic> map) {
    return Note(
      id: map['id'] as String? ?? '',
      title: map['title'] as String? ?? '',
      subject: map['subject'] as String? ?? '',
      description: map['description'] as String? ?? '',
      fileUrl: map['fileUrl'] as String? ?? '',
      priceLabel: map['priceLabel'] as String? ?? 'Free',
      ownerId: map['ownerId'] as String? ?? '',
      ownerName: map['ownerName'] as String? ?? 'Student',
      type: map['type'] as String? ?? 'Note',
      createdAt: _readDate(map['createdAt']),
    );
  }


  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'subject': subject,
      'description': description,
      'fileUrl': fileUrl,
      'priceLabel': priceLabel,
      'ownerId': ownerId,
      'ownerName': ownerName,
      'type': type,
      'createdAt': createdAt.toIso8601String(),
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