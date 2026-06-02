import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user.dart';
import '../models/note.dart';
import '../models/book.dart';
import '../models/chat.dart';
import '../models/message.dart';
import '../models/transaction_model.dart';
import '../models/app_notification.dart';
import 'storage_service.dart';

class FirestoreService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // Users
  Future<void> createUser(AppUser user) async {
    await _supabase.from('users').insert(user.toMap());
  }

  Future<AppUser?> getUser(String id) async {
    final response = await _supabase.from('users').select().eq('id', id);
    if (response.isEmpty) return null;
    return AppUser.fromMap(response.first);
  }

  // Notes
  Future<void> addNote(Note note) async {
    await _supabase.from('notes').insert(note.toMap());
  }

  Stream<List<Note>> getNotes() {
    return _supabase
        .from('notes')
        .stream(primaryKey: ['id'])
        .order('createdAt', ascending: false)
        .map((data) => data.map((doc) => Note.fromMap(doc)).toList());
  }

  // Books
  Future<void> addBook(Book book) async {
    await _supabase.from('books').insert(book.toMap());
  }

  Future<void> deleteBook(String bookId, List<String> imageUrls) async {
    // Delete from database (RLS will enforce status='sold' and ownership)
    await _supabase.from('books').delete().eq('id', bookId);

    // Delete images from Supabase Storage
    final storageService = StorageService();
    for (final imageUrl in imageUrls) {
      try {
        await storageService.deleteFile(imageUrl);
      } catch (e) {
        print('Failed to delete image: $e');
      }
    }
  }

  Future<void> updateBook(Book book) async {
    await _supabase.from('books').update(book.toMap()).eq('id', book.id);
  }

  Future<Book> uploadBookData({
    required String title,
    required String author,
    required String subject,
    required String description,
    required double actualPrice,
    required double sellingPrice,
    required String mode,
    required String condition,
    required List<dynamic> imageFiles,
    required String ownerId,
    required String ownerName,
  }) async {
    // Validation: Check required fields
    if (title.trim().isEmpty) {
      throw ArgumentError('Book title cannot be empty');
    }
    if (author.trim().isEmpty) {
      throw ArgumentError('Author name cannot be empty');
    }
    if (description.trim().isEmpty) {
      throw ArgumentError('Description cannot be empty');
    }

    // Validation: Check minimum images
    if (imageFiles.length < 1) {
      throw ArgumentError(
        'Minimum 1 image required (provided: ${imageFiles.length})',
      );
    }

    // Validation: Check prices
    if (actualPrice <= 0) {
      throw ArgumentError('Actual price must be greater than 0');
    }
    if (sellingPrice < 0) {
      throw ArgumentError('Selling price cannot be negative');
    }
    if (sellingPrice > actualPrice) {
      throw ArgumentError(
        'Selling price (Rs $sellingPrice) cannot exceed actual price (Rs $actualPrice)',
      );
    }

    // Validation: Check mode
    const validModes = ['Sell', 'Donate', 'Exchange', 'Borrow'];
    if (!validModes.contains(mode)) {
      throw ArgumentError('Invalid mode. Must be one of: $validModes');
    }

    // Validation: Check condition
    const validConditions = ['New', 'Like New', 'Used'];
    if (!validConditions.contains(condition)) {
      throw ArgumentError('Invalid condition. Must be one of: $validConditions');
    }

    try {
      // Upload images to Supabase Storage
      final storageService = StorageService();
      final imageUrls = await storageService.uploadMultipleImages(
        imageFiles,
        'books',
      );

      if (imageUrls.isEmpty) {
        throw Exception('Failed to upload images');
      }

      // Create Book object
      final book = Book(
        id: DateTime.now().toString(),
        title: title.trim(),
        author: author.trim(),
        subject: subject.trim(),
        description: description.trim(),
        actualPrice: actualPrice,
        sellingPrice: sellingPrice,
        mode: mode,
        condition: condition,
        imageUrls: imageUrls,
        ownerId: ownerId,
        ownerName: ownerName,
        status: 'available',
        createdAt: DateTime.now(),
      );

      // Save to Supabase
      await addBook(book);

      return book;
    } on Exception catch (e) {
      // Re-throw with descriptive message
      throw Exception('Book upload failed: ${e.toString()}');
    }
  }

  Stream<List<Book>> getBooks() {
    return _supabase
        .from('books')
        .stream(primaryKey: ['id'])
        .order('createdAt', ascending: false)
        .map((data) => data.map((doc) => Book.fromMap(doc)).toList());
  }

  // Chats
  Future<String> createOrGetChat({
    required String bookId,
    required String bookTitle,
    required String buyerId,
    required String sellerId,
  }) async {
    // Try with camelCase first, fallback to snake_case
    final response = await _supabase
        .from('chats')
        .select()
        .eq('bookId', bookId)
        .eq('buyerId', buyerId)
        .eq('sellerId', sellerId)
        .limit(1);

    if (response.isNotEmpty) {
      return response.first['chatId'] as String;
    }

    final chatId = DateTime.now().toString();
    final chat = Chat(
      chatId: chatId,
      bookId: bookId,
      bookTitle: bookTitle,
      buyerId: buyerId,
      sellerId: sellerId,
      participants: [buyerId, sellerId],
      lastMessage: '',
      enabled: false,
      timestamp: DateTime.now(),
    );
    await _supabase.from('chats').insert(chat.toMap());
    return chatId;
  }

  Future<TransactionModel?> getRequestForBook({
    required String bookId,
    required String buyerId,
  }) async {
    final response = await _supabase
        .from('transactions')
        .select()
        .eq('bookId', bookId)
        .eq('borrowerId', buyerId)
        .limit(1);

    if (response.isEmpty) return null;
    return TransactionModel.fromMap(response.first);
  }

  Stream<TransactionModel?> streamRequestForBook({
    required String bookId,
    required String buyerId,
  }) {
    return _supabase
        .from('transactions')
        .stream(primaryKey: ['transactionId'])
        .map((data) {
          final match = data.where((doc) => 
            doc['bookId'] == bookId && doc['borrowerId'] == buyerId
          ).firstOrNull;
          return match != null ? TransactionModel.fromMap(match) : null;
        });
  }

  Stream<List<Chat>> getChatsForUser(String userId) {
    return _supabase
        .from('chats')
        .stream(primaryKey: ['chatId'])
        .eq('enabled', true)
        .order('timestamp', ascending: false)
        .map((data) => data.where((doc) => (doc['participants'] as List).contains(userId)).map((doc) => Chat.fromMap(doc)).toList());
  }

  // Messages
  Future<void> sendMessage(String chatId, Message message) async {
    await _supabase.from('messages').insert(message.toMap());
    // Update last message
    await _supabase.from('chats').update({
      'lastMessage': message.text,
      'timestamp': DateTime.now().toIso8601String(),
    }).eq('chatId', chatId);
  }

  Future<void> sendFileMessage(String chatId, Message message, String fileUrl, String fileType) async {
    final fileMessage = Message(
      id: message.id,
      senderId: message.senderId,
      text: message.text,
      fileUrl: fileUrl,
      fileType: fileType,
      timestamp: message.timestamp,
    );
    await sendMessage(chatId, fileMessage);
  }

  Stream<List<Message>> getMessages(String chatId) {
    return _supabase
        .from('messages')
        .stream(primaryKey: ['id'])
        .eq('chatId', chatId)
        .order('timestamp', ascending: true)
        .map((data) => data.map((doc) => Message.fromMap(doc)).toList());
  }

  Future<void> deleteMessage(String messageId) async {
    await _supabase.from('messages').delete().eq('id', messageId);
  }

  Future<void> updateMessage(String messageId, String newText) async {
    await _supabase.from('messages').update({'text': newText}).eq('id', messageId);
  }

  // Transactions
  Future<void> createTransaction(TransactionModel transaction) async {
    await _supabase.from('transactions').insert(transaction.toMap());
  }

  Future<void> createTransactionRequest({
    required String bookId,
    required String bookTitle,
    required String ownerName,
    required String ownerId,
    required String borrowerName,
    required String borrowerId,
    required String bookMode,
  }) async {
    final chatId = await createOrGetChat(
      bookId: bookId,
      bookTitle: bookTitle,
      buyerId: borrowerId,
      sellerId: ownerId,
    );
    final transactionId = DateTime.now().toString();
    
    // Determine timeline and payment status based on mode
    List<Map<String, dynamic>> timeline;
    String paymentStatus;
    DateTime? estimatedDelivery;
    
    if (bookMode == 'Exchange') {
      // Exchange mode: No payment, just exchange
      timeline = [
        TransactionModel.event('Exchange Request Sent', active: true, icon: 'request'),
        TransactionModel.event('Exchange Accepted', icon: 'accept'),
        TransactionModel.event('Meet & Exchange', icon: 'exchange'),
        TransactionModel.event('Exchange Completed', icon: 'completed'),
      ];
      paymentStatus = 'Not Required';
      estimatedDelivery = DateTime.now().add(const Duration(days: 2));
    } else if (bookMode == 'Borrow') {
      // Borrow mode: With payment
      timeline = [
        TransactionModel.event('Request Sent', active: true, icon: 'request'),
        TransactionModel.event('Request Accepted', icon: 'accept'),
        TransactionModel.event('50% Payment Done', icon: 'payment'),
        TransactionModel.event('Book Delivered', icon: 'delivery'),
        TransactionModel.event('Book Returned', icon: 'return'),
        TransactionModel.event('Final Payment Done', icon: 'payment_final'),
      ];
      paymentStatus = 'Pending';
      estimatedDelivery = DateTime.now().add(const Duration(days: 4));
    } else if (bookMode == 'Donate') {
      // Donate mode: No payment
      timeline = [
        TransactionModel.event('Request Sent', active: true, icon: 'request'),
        TransactionModel.event('Request Accepted', icon: 'accept'),
        TransactionModel.event('Book Pickup', icon: 'pickup'),
        TransactionModel.event('Donation Completed', icon: 'completed'),
      ];
      paymentStatus = 'Not Required';
      estimatedDelivery = DateTime.now().add(const Duration(days: 2));
    } else {
      // Sell mode: With payment
      timeline = [
        TransactionModel.event('Request Sent', active: true, icon: 'request'),
        TransactionModel.event('Request Accepted', icon: 'accept'),
        TransactionModel.event('Full Payment Done', icon: 'payment'),
        TransactionModel.event('Book Delivered', icon: 'delivery'),
      ];
      paymentStatus = 'Pending';
      estimatedDelivery = DateTime.now().add(const Duration(days: 4));
    }
    
    final tx = TransactionModel(
      transactionId: transactionId,
      chatId: chatId,
      bookId: bookId,
      bookTitle: bookTitle,
      sellerName: ownerName,
      buyerName: borrowerName,
      ownerId: ownerId,
      borrowerId: borrowerId,
      bookMode: bookMode,
      status: 'Request Sent',
      paymentStatus: paymentStatus,
      initialPaid: false,
      finalPaid: false,
      estimatedDelivery: estimatedDelivery,
      chatEnabled: false,
      participants: [ownerId, borrowerId],
      timeline: timeline,
    );
    
    await createTransaction(tx);
    await _notify(
      userId: ownerId,
      title: 'New Book Request',
      body: '$borrowerName requested "$bookTitle".',
      type: 'request_received',
    );
  }

  Stream<List<TransactionModel>> getTransactionsForUser(String userId) {
    return _supabase
        .from('transactions')
        .stream(primaryKey: ['transactionId'])
        .map((data) => data.where((doc) => (doc['participants'] as List).contains(userId)).map((doc) => TransactionModel.fromMap(doc)).toList());
  }

  Future<void> updateTransactionStatus(String id, String status, {bool initialPaid = false, bool finalPaid = false}) async {
    final response = await _supabase.from('transactions').select().eq('transactionId', id).single();
    final data = response;
    
    List<Map<String, dynamic>> timeline = List<Map<String, dynamic>>.from(data['timeline'] ?? []);
    
    for (int i = 0; i < timeline.length; i++) {
      if (timeline[i]['label'] == status) {
        timeline[i]['active'] = true;
        timeline[i]['timestamp'] = DateTime.now().toIso8601String();
        break;
      }
    }

    await _supabase.from('transactions').update({
      'status': status,
      'chatEnabled': status == 'Request Accepted' ? true : (data['chatEnabled'] ?? false),
      if (status == 'Full Payment Done' || status == 'Final Payment Done') 'paymentStatus': 'Completed',
      if (initialPaid) 'initialPaid': true,
      if (finalPaid) 'finalPaid': true,
      'timeline': timeline,
    }).eq('transactionId', id);

    if (status == 'Request Accepted') {
      final chatId = data['chatId'] as String? ?? '';
      if (chatId.isNotEmpty) {
        await _supabase.from('chats').update({'enabled': true}).eq('chatId', chatId);
      }
    }
    final ownerId = data['ownerId'] as String? ?? '';
    final borrowerId = data['borrowerId'] as String? ?? '';
    final bookTitle = data['bookTitle'] as String? ?? 'book';
    if (ownerId.isNotEmpty && borrowerId.isNotEmpty) {
      await _notify(
        userId: ownerId,
        title: 'Order Update',
        body: '"$bookTitle" moved to "$status".',
        type: 'order_update',
      );
      await _notify(
        userId: borrowerId,
        title: 'Order Update',
        body: '"$bookTitle" moved to "$status".',
        type: 'order_update',
      );
    }
  }

  Future<void> setRequestDecision({
    required String transactionId,
    required bool accept,
  }) async {
    final status = accept ? 'Request Accepted' : 'Rejected';
    await updateTransactionStatus(transactionId, status);
  }

  Stream<List<TransactionModel>> getRequestsForSeller(String sellerId) {
    return _supabase
        .from('transactions')
        .stream(primaryKey: ['transactionId'])
        .eq('ownerId', sellerId)
        .order('status')
        .map((data) => data.map((doc) => TransactionModel.fromMap(doc)).toList());
  }

  Stream<List<AppNotification>> getNotificationsForUser(String userId) {
    return _supabase
        .from('notifications')
        .stream(primaryKey: ['id'])
        .eq('userId', userId)
        .order('createdAt', ascending: false)
        .map((data) => data.map((doc) => AppNotification.fromMap(doc)).toList());
  }

  Future<void> _notify({
    required String userId,
    required String title,
    required String body,
    required String type,
  }) async {
    final id = DateTime.now().toString();
    final item = AppNotification(
      id: id,
      userId: userId,
      title: title,
      body: body,
      type: type,
      isRead: false,
      createdAt: DateTime.now(),
    );
    await _supabase.from('notifications').insert(item.toMap());
  }
}