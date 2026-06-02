class Book {
  final String id;
  final String title;
  final String author;
  final String subject;
  final String description;
  final double actualPrice;
  final double sellingPrice;
  final String mode;
  final String condition;
  final List<String> imageUrls;
  final String ownerId;
  final String ownerName;
  final String status;
  final DateTime createdAt;

  const Book({
    required this.id,
    required this.title,
    required this.author,
    required this.subject,
    required this.description,
    required this.actualPrice,
    required this.sellingPrice,
    required this.mode,
    required this.condition,
    required this.imageUrls,
    required this.ownerId,
    required this.ownerName,
    this.status = 'available',
    required this.createdAt,
  });

  factory Book.fromMap(Map<String, dynamic> map) {
    return Book(
      id: map['id'] as String? ?? '',
      title: map['title'] as String? ?? '',
      author: map['author'] as String? ?? '',
      subject: map['subject'] as String? ?? '',
      description: map['description'] as String? ?? '',
      actualPrice: (map['actualPrice'] as num?)?.toDouble() ?? 0,
      sellingPrice: (map['sellingPrice'] as num?)?.toDouble() ?? 0,
      mode: map['mode'] as String? ?? 'Sell',
      condition: map['condition'] as String? ?? 'Good',
      imageUrls: List<String>.from(map['imageUrls'] ?? <String>[]),
      ownerId: map['ownerId'] as String? ?? '',
      ownerName: map['ownerName'] as String? ?? 'Student',
      status: map['status'] as String? ?? 'available',
      createdAt: _readDate(map['createdAt']),
    );
  }


  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'author': author,
      'subject': subject,
      'description': description,
      'actualPrice': actualPrice,
      'sellingPrice': sellingPrice,
      'mode': mode,
      'condition': condition,
      'imageUrls': imageUrls,
      'ownerId': ownerId,
      'status': status,
      'ownerName': ownerName,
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

  bool get isAvailable => status == 'available';
  bool get isSold => status == 'sold';
  bool get canDelete => isSold;
}