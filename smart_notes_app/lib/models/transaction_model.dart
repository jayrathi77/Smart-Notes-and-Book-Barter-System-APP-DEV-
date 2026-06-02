class TransactionModel {
  final String transactionId;
  final String chatId;
  final String bookId;
  final String bookTitle;
  final String sellerName;
  final String buyerName;
  final String ownerId;
  final String borrowerId;
  final String bookMode;
  final String status;
  final String paymentStatus;
  final bool initialPaid;
  final bool finalPaid;
  final DateTime? estimatedDelivery;
  final bool chatEnabled;
  final List<String> participants;
  final List<Map<String, dynamic>> timeline;

  const TransactionModel({
    required this.transactionId,
    required this.chatId,
    required this.bookId,
    required this.bookTitle,
    required this.sellerName,
    required this.buyerName,
    required this.ownerId,
    required this.borrowerId,
    required this.bookMode,
    required this.status,
    required this.paymentStatus,
    required this.initialPaid,
    required this.finalPaid,
    required this.estimatedDelivery,
    required this.chatEnabled,
    required this.participants,
    required this.timeline,
  });

  factory TransactionModel.fromMap(Map<String, dynamic> map) {
    return TransactionModel(
      transactionId: map['transactionId'] as String? ?? '',
      chatId: map['chatId'] as String? ?? '',
      bookId: map['bookId'] as String? ?? '',
      bookTitle: map['bookTitle'] as String? ?? 'Book',
      sellerName: map['sellerName'] as String? ?? 'Seller',
      buyerName: map['buyerName'] as String? ?? 'Buyer',
      ownerId: map['ownerId'] as String? ?? '',
      borrowerId: map['borrowerId'] as String? ?? '',
      bookMode: map['bookMode'] as String? ?? 'Sell',
      status: map['status'] as String? ?? 'Request Sent',
      paymentStatus: map['paymentStatus'] as String? ?? 'Pending',
      initialPaid: map['initialPaid'] as bool? ?? false,
      finalPaid: map['finalPaid'] as bool? ?? false,
      estimatedDelivery: _readDate(map['estimatedDelivery']),
      chatEnabled: map['chatEnabled'] as bool? ?? false,
      participants: List<String>.from(map['participants'] ?? <String>[]),
      timeline: List<Map<String, dynamic>>.from(map['timeline']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'transactionId': transactionId,
      'chatId': chatId,
      'bookId': bookId,
      'bookTitle': bookTitle,
      'sellerName': sellerName,
      'buyerName': buyerName,
      'ownerId': ownerId,
      'borrowerId': borrowerId,
      'bookMode': bookMode,
      'status': status,
      'paymentStatus': paymentStatus,
      'initialPaid': initialPaid,
      'finalPaid': finalPaid,
      'estimatedDelivery': estimatedDelivery?.toIso8601String(),
      'chatEnabled': chatEnabled,
      'participants': participants,
      'timeline': timeline,
    };
  }

  static Map<String, dynamic> event(String label, {bool active = false, String? icon}) {
    return {
      'label': label,
      'active': active,
      'icon': icon,
      'timestamp': active ? DateTime.now().toIso8601String() : null,
    };
  }

  static DateTime? _readDate(dynamic value) {
    if (value == null) return null;
    if (value is String) {
      return DateTime.parse(value);
    }
    if (value is DateTime) {
      return value;
    }
    return DateTime.now();
  }
}