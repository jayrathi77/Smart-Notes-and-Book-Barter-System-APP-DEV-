class BookRequest {
  final String id;
  final String bookId;
  final String requesterId;
  final String ownerId;
  final String status; // pending, accepted, rejected
  final DateTime createdAt;

  const BookRequest({
    required this.id,
    required this.bookId,
    required this.requesterId,
    required this.ownerId,
    this.status = 'pending',
    required this.createdAt,
  });

  factory BookRequest.fromMap(Map<String, dynamic> map) {
    return BookRequest(
      id: map['id'] as String? ?? '',
      bookId: map['book_id'] as String? ?? '',
      requesterId: map['requester_id'] as String? ?? '',
      ownerId: map['owner_id'] as String? ?? '',
      status: map['status'] as String? ?? 'pending',
      createdAt: _readDate(map['created_at']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'book_id': bookId,
      'requester_id': requesterId,
      'owner_id': ownerId,
      'status': status,
      'created_at': createdAt.toIso8601String(),
    };
  }

  bool get isPending => status == 'pending';
  bool get isAccepted => status == 'accepted';
  bool get isRejected => status == 'rejected';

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
