import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/book_request.dart';
import '../models/book_chat.dart';
import '../models/book_message.dart';

class BookRequestService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // ============================================
  // REQUEST BOOK
  // ============================================
  Future<BookRequest> requestBook({
    required String bookId,
    required String ownerId,
  }) async {
    final user = _supabase.auth.currentUser;
    if (user == null) {
      throw Exception('User not authenticated');
    }

    final response = await _supabase
        .from('requests')
        .insert({
          'book_id': bookId,
          'requester_id': user.id,
          'owner_id': ownerId,
          'status': 'pending',
        })
        .select()
        .single();

    return BookRequest.fromMap(response);
  }

  // ============================================
  // FETCH REQUESTS
  // ============================================
  Stream<List<BookRequest>> fetchIncomingRequests(String userId) {
    return _supabase
        .from('requests')
        .stream(primaryKey: ['id'])
        .eq('owner_id', userId)
        .order('created_at', ascending: false)
        .map((data) => data.map((doc) => BookRequest.fromMap(doc)).toList());
  }

  Stream<List<BookRequest>> fetchMyRequests(String userId) {
    return _supabase
        .from('requests')
        .stream(primaryKey: ['id'])
        .eq('requester_id', userId)
        .order('created_at', ascending: false)
        .map((data) => data.map((doc) => BookRequest.fromMap(doc)).toList());
  }

  // ============================================
  // ACCEPT REQUEST
  // ============================================
  Future<void> acceptRequest(String requestId, String bookId) async {
    // Update request status to accepted
    await _supabase
        .from('requests')
        .update({'status': 'accepted'})
        .eq('id', requestId);

    // Get request details
    final request = await _supabase
        .from('requests')
        .select()
        .eq('id', requestId)
        .single();

    // Create chat for this request
    await _supabase.from('chats').insert({
      'book_id': bookId,
      'request_id': requestId,
      'user1_id': request['owner_id'],
      'user2_id': request['requester_id'],
    });
  }

  // ============================================
  // REJECT REQUEST
  // ============================================
  Future<void> rejectRequest(String requestId) async {
    await _supabase
        .from('requests')
        .update({'status': 'rejected'})
        .eq('id', requestId);
  }

  // ============================================
  // GET CHAT FOR REQUEST
  // ============================================
  Future<BookChat?> getChatForRequest(String requestId) async {
    final response = await _supabase
        .from('chats')
        .select()
        .eq('request_id', requestId)
        .maybeSingle();

    if (response == null) return null;
    return BookChat.fromMap(response);
  }

  // ============================================
  // GET USER CHATS
  // ============================================
  Stream<List<BookChat>> getUserChats(String userId) {
    return _supabase
        .from('chats')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false)
        .map((data) => data
            .where((doc) => doc['user1_id'] == userId || doc['user2_id'] == userId)
            .map((doc) => BookChat.fromMap(doc))
            .toList());
  }

  // ============================================
  // SEND MESSAGE
  // ============================================
  Future<void> sendMessage({
    required String chatId,
    required String message,
  }) async {
    final user = _supabase.auth.currentUser;
    if (user == null) {
      throw Exception('User not authenticated');
    }

    await _supabase.from('messages').insert({
      'chat_id': chatId,
      'sender_id': user.id,
      'message': message,
    });
  }

  // ============================================
  // GET MESSAGES FOR CHAT
  // ============================================
  Stream<List<BookMessage>> getMessages(String chatId) {
    return _supabase
        .from('messages')
        .stream(primaryKey: ['id'])
        .eq('chat_id', chatId)
        .order('created_at', ascending: true)
        .map((data) => data.map((doc) => BookMessage.fromMap(doc)).toList());
  }

  // ============================================
  // CHECK IF USER HAS REQUESTED BOOK
  // ============================================
  Future<BookRequest?> getUserRequestForBook(String bookId) async {
    final user = _supabase.auth.currentUser;
    if (user == null) return null;

    final response = await _supabase
        .from('requests')
        .select()
        .eq('book_id', bookId)
        .eq('requester_id', user.id)
        .maybeSingle();

    if (response == null) return null;
    return BookRequest.fromMap(response);
  }
}
