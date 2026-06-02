import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/chat.dart';
import '../models/transaction_model.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import 'chat_detail_screen.dart';

class ChatListScreen extends StatelessWidget {
  const ChatListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.read<AuthService>().currentUser;
    if (user == null) {
      return const Scaffold(body: Center(child: Text('Sign in to view chats')));
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Chats & Requests')),
      body: Column(
        children: [
          // Pending Requests Section
          Expanded(
            flex: 1,
            child: _buildPendingRequests(context, user.id),
          ),
          const Divider(height: 1),
          // Active Chats Section
          Expanded(
            flex: 2,
            child: _buildActiveChats(context, user.id),
          ),
        ],
      ),
    );
  }

  Widget _buildPendingRequests(BuildContext context, String userId) {
    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.all(12),
          child: Text(
            'Pending Requests',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ),
        Expanded(
          child: StreamBuilder<List<TransactionModel>>(
            stream: context.read<FirestoreService>().getRequestsForSeller(userId),
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final requests = snapshot.data ?? <TransactionModel>[];
              if (requests.isEmpty) {
                return const Center(child: Text('No pending requests'));
              }
              return ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: requests.length,
                itemBuilder: (context, index) {
                  final request = requests[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: CircleAvatar(
                        child: Icon(_getModeIcon(request.bookMode)),
                        backgroundColor: _getModeColor(request.bookMode),
                      ),
                      title: Text('${request.buyerName} wants to ${_getModeAction(request.bookMode)} "${request.bookTitle}"'),
                      subtitle: Text('Mode: ${request.bookMode} • Status: ${request.status}'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.close, color: Colors.red),
                            onPressed: () => _handleRequest(context, request, false),
                          ),
                          IconButton(
                            icon: const Icon(Icons.check, color: Colors.green),
                            onPressed: () => _handleRequest(context, request, true),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildActiveChats(BuildContext context, String userId) {
    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.all(12),
          child: Text(
            'Active Chats',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ),
        Expanded(
          child: StreamBuilder<List<Chat>>(
            stream: context.read<FirestoreService>().getChatsForUser(userId),
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final chats = snapshot.data ?? <Chat>[];
              if (chats.isEmpty) {
                return const Center(child: Text('No active chats'));
              }
              return ListView.separated(
                itemCount: chats.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                padding: const EdgeInsets.all(12),
                itemBuilder: (context, index) {
                  final chat = chats[index];
                  return Card(
                    child: ListTile(
                      leading: const CircleAvatar(child: Icon(Icons.chat_bubble_outline_rounded)),
                      title: Text(chat.bookTitle),
                      subtitle: Text(chat.lastMessage, maxLines: 1, overflow: TextOverflow.ellipsis),
                      onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ChatDetailScreen(chatId: chat.chatId, title: chat.bookTitle),
                      ),
                    );
                  },
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _handleRequest(BuildContext context, TransactionModel request, bool accept) async {
    try {
      await context.read<FirestoreService>().setRequestDecision(
            transactionId: request.transactionId,
            accept: accept,
          );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(accept ? 'Request approved' : 'Request denied')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  IconData _getModeIcon(String mode) {
    switch (mode) {
      case 'Exchange':
        return Icons.swap_horiz;
      case 'Borrow':
        return Icons.access_time;
      case 'Donate':
        return Icons.card_giftcard;
      default:
        return Icons.shopping_cart;
    }
  }

  Color _getModeColor(String mode) {
    switch (mode) {
      case 'Exchange':
        return Colors.orange;
      case 'Borrow':
        return Colors.blue;
      case 'Donate':
        return Colors.green;
      default:
        return Colors.purple;
    }
  }

  String _getModeAction(String mode) {
    switch (mode) {
      case 'Exchange':
        return 'exchange';
      case 'Borrow':
        return 'borrow';
      case 'Donate':
        return 'get';
      default:
        return 'buy';
    }
  }
}
