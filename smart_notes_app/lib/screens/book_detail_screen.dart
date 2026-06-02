import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/book.dart';
import '../models/transaction_model.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import 'chat_detail_screen.dart';

class BookDetailScreen extends StatefulWidget {
  final Book book;

  const BookDetailScreen({super.key, required this.book});

  @override
  State<BookDetailScreen> createState() => _BookDetailScreenState();
}

class _BookDetailScreenState extends State<BookDetailScreen> {
  int _page = 0;
  bool _loading = false;

  @override
  Widget build(BuildContext context) {
    final book = widget.book;
    final me = context.read<AuthService>().currentUser;
    return Scaffold(
      appBar: AppBar(title: Text(book.title)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 240,
              child: PageView.builder(
                itemCount: book.imageUrls.length,
                onPageChanged: (value) => setState(() => _page = value),
                itemBuilder: (_, index) {
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.network(book.imageUrls[index], fit: BoxFit.cover),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(book.imageUrls.length, (index) {
                return Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _page == index ? Theme.of(context).colorScheme.primary : Colors.grey.shade300,
                  ),
                );
              }),
            ),
            const SizedBox(height: 16),
            Text(book.title, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text('By ${book.author}'),
            const SizedBox(height: 6),
            Text('Subject: ${book.subject}'),
            const SizedBox(height: 8),
            Text(
              'Rs ${book.sellingPrice.toStringAsFixed(0)}',
              style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w700, fontSize: 20),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Chip(
                  avatar: const Icon(Icons.sell_outlined, size: 16),
                  label: Text(book.mode),
                ),
                Chip(
                  avatar: const Icon(Icons.verified_outlined, size: 16),
                  label: Text(book.condition),
                ),
                Chip(
                  avatar: const Icon(Icons.person_outline_rounded, size: 16),
                  label: Text(book.ownerName),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(book.description),
            const SizedBox(height: 20),
            if (me == null || me.id == book.ownerId)
              const Text('Log in as buyer to place request.')
            else
              StreamBuilder<TransactionModel?>(
                stream: context.read<FirestoreService>().streamRequestForBook(
                      bookId: book.id,
                      buyerId: me.id,
                    ),
                builder: (context, snapshot) {
                  final request = snapshot.data;
                  final canChat = request != null && request.chatEnabled && request.status != 'Rejected';
                  final alreadyRequested = request != null;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (request != null)
                        Container(
                          padding: const EdgeInsets.all(12),
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'Request Status: ${request.status}\nPayment: ${request.paymentStatus}',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: (_loading || !canChat) ? null : () => _openChat(context, request),
                              icon: const Icon(Icons.chat_bubble_outline_rounded),
                              label: const Text('Chat'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: (_loading || alreadyRequested) ? null : () => _requestBook(context),
                              icon: const Icon(Icons.handshake_outlined),
                              label: _loading
                                  ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                                  : Text(alreadyRequested ? 'Requested' : _getRequestButtonText(book.mode)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            const SizedBox(height: 8),
            Text(
              _getFlowText(book.mode),
              style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 12),
            const Text(
              'Chat is enabled only after seller accepts your request.',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openChat(BuildContext context, TransactionModel request) async {
    final me = context.read<AuthService>().currentUser;
    if (me == null || !request.chatEnabled) {
      return;
    }
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatDetailScreen(chatId: request.chatId, title: widget.book.title),
      ),
    );
  }

  String _getRequestButtonText(String mode) {
    switch (mode) {
      case 'Exchange':
        return 'Request Exchange';
      case 'Borrow':
        return 'Request to Borrow';
      case 'Donate':
        return 'Request Book';
      default:
        return 'Request to Buy';
    }
  }

  String _getFlowText(String mode) {
    switch (mode) {
      case 'Exchange':
        return 'Flow: Request Exchange -> Accept -> Meet & Exchange -> Completed';
      case 'Borrow':
        return 'Flow: Request -> Accept -> Borrow Period -> Return -> Completed';
      case 'Donate':
        return 'Flow: Request -> Accept -> Pickup -> Completed';
      default:
        return 'Flow: Request -> Accept -> Payment -> Shipped -> Delivered';
    }
  }

  Future<void> _requestBook(BuildContext context) async {
    final auth = Provider.of<AuthService>(context, listen: false);
    final firestore = Provider.of<FirestoreService>(context, listen: false);
    final me = auth.currentUser;
    if (me == null || me.id == widget.book.ownerId) {
      return;
    }
    setState(() => _loading = true);
    try {
      final buyer = await firestore.getUser(me.id);
      await firestore.createTransactionRequest(
        bookId: widget.book.id,
        bookTitle: widget.book.title,
        ownerName: widget.book.ownerName,
        ownerId: widget.book.ownerId,
        borrowerName: buyer?.name ?? (me.email?.split('@').first ?? 'Buyer'),
        borrowerId: me.id,
        bookMode: widget.book.mode,
      );
      if (!mounted) {
        return;
      }
      setState(() => _loading = false);
      // ignore: use_build_context_synchronously
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Request sent successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) {
        return;
      }
      setState(() => _loading = false);
      // ignore: use_build_context_synchronously
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error sending request: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}
