import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../models/book.dart';
import '../models/note.dart';
import '../models/transaction_model.dart';
import '../models/app_notification.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context);
    final firestore = Provider.of<FirestoreService>(context);
    final user = auth.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(onPressed: () => auth.signOut(), icon: const Icon(Icons.logout)),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: const LinearGradient(
                  colors: [Color(0xFF625AF7), Color(0xFF8D83FF)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: Colors.white.withValues(alpha: 0.95),
                    child: Text((user?.email ?? 'U')[0].toUpperCase()),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user?.email?.split('@').first ?? 'Student',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 17,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        user?.email ?? '',
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: ListView(
                children: [
                  _SectionCard(
                    title: 'My Book Uploads',
                    child: StreamBuilder<List<Book>>(
                      stream: firestore.getBooks(),
                      builder: (context, snapshot) {
                        if (!snapshot.hasData) return const CircularProgressIndicator();
                        final myBooks = snapshot.data!.where((b) => b.ownerId == user?.id).toList();
                        if (myBooks.isEmpty) {
                          return const Text('No books uploaded');
                        }
                        return Column(
                          children: myBooks.map((b) => ListTile(title: Text(b.title), subtitle: Text('Rs ${b.sellingPrice.toStringAsFixed(0)}'))).toList(),
                        );
                      },
                    ),
                  ),
                  _SectionCard(
                    title: 'My Notes/PYQs',
                    child: StreamBuilder<List<Note>>(
                      stream: firestore.getNotes(),
                      builder: (context, snapshot) {
                        if (!snapshot.hasData) return const CircularProgressIndicator();
                        final myNotes = snapshot.data!.where((n) => n.ownerId == user?.id).toList();
                        if (myNotes.isEmpty) {
                          return const Text('No notes uploaded');
                        }
                        return Column(
                          children: myNotes.map((n) => ListTile(title: Text(n.title), subtitle: Text(n.type))).toList(),
                        );
                      },
                    ),
                  ),
                  _SectionCard(
                    title: 'My Transactions',
                    child: StreamBuilder<List<TransactionModel>>(
                      stream: firestore.getTransactionsForUser(user?.id ?? ''),
                      builder: (context, snapshot) {
                        if (!snapshot.hasData) return const CircularProgressIndicator();
                        final txs = snapshot.data!;
                        if (txs.isEmpty) {
                          return const Text('No transactions yet');
                        }
                        return Column(
                          children: txs.map((t) => ListTile(title: Text(t.bookTitle), subtitle: Text(t.status))).toList(),
                        );
                      },
                    ),
                  ),
                  _SectionCard(
                    title: 'Notifications',
                    child: StreamBuilder<List<AppNotification>>(
                      stream: firestore.getNotificationsForUser(user?.id ?? ''),
                      builder: (context, snapshot) {
                        if (!snapshot.hasData) return const CircularProgressIndicator();
                        final list = snapshot.data!;
                        if (list.isEmpty) {
                          return const Text('No notifications yet');
                        }
                        return Column(
                          children: list
                              .take(6)
                              .map((n) => ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    title: Text(n.title),
                                    subtitle: Text(n.body),
                                  ))
                              .toList(),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;

  const _SectionCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            child,
          ],
        ),
      ),
    );
  }
}