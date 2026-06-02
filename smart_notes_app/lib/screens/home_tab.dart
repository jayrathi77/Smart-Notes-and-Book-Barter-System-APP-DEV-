import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/firestore_service.dart';
import '../services/auth_service.dart';
import '../widgets/item_card.dart';
import '../models/note.dart';
import '../models/book.dart';
import 'book_detail_screen.dart';
import 'pyq_detail_screen.dart';
import 'edit_book_screen.dart';

enum HomeFilter { all, notes, pyqs, books }

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  HomeFilter _filter = HomeFilter.all;
  final _searchController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Discover')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: const LinearGradient(
                  colors: [Color(0xFF635BFF), Color(0xFF7D74FF), Color(0xFF9B8BFF)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: const [
                  BoxShadow(
                    blurRadius: 20,
                    offset: Offset(0, 8),
                    color: Color(0x2A635BFF),
                  ),
                ],
              ),
              child: const Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Smart Notes & Book Barter',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Find PYQs, notes, and affordable books in one place.',
                          style: TextStyle(color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.local_library_rounded, color: Colors.white, size: 32),
                ],
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                hintText: 'Search notes, PYQs, or books',
                prefixIcon: Icon(Icons.search_rounded),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                _chip('All', HomeFilter.all),
                _chip('Notes', HomeFilter.notes),
                _chip('PYQs', HomeFilter.pyqs),
                _chip('Books', HomeFilter.books),
              ],
            ),
            const SizedBox(height: 12),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Trending Resources',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _Feed(
                filter: _filter,
                query: _searchController.text.trim().toLowerCase(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(String label, HomeFilter value) {
    return FilterChip(
      selected: _filter == value,
      label: Text(label),
      onSelected: (_) => setState(() => _filter = value),
    );
  }
}

class _Feed extends StatelessWidget {
  final HomeFilter filter;
  final String query;

  const _Feed({required this.filter, required this.query});

  @override
  Widget build(BuildContext context) {
    final firestore = Provider.of<FirestoreService>(context);
    return StreamBuilder<List<Book>>(
      stream: firestore.getBooks(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final books = snapshot.data ?? <Book>[];
        return StreamBuilder<List<Note>>(
          stream: firestore.getNotes(),
          builder: (context, noteSnapshot) {
            if (!noteSnapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final notes = noteSnapshot.data ?? <Note>[];
            final noteCards = notes.where((n) {
              if (filter == HomeFilter.books) {
                return false;
              }
              if (filter == HomeFilter.notes && n.type != 'Note') {
                return false;
              }
              if (filter == HomeFilter.pyqs && n.type != 'PYQ') {
                return false;
              }
              return n.title.toLowerCase().contains(query) || n.subject.toLowerCase().contains(query);
            }).map((n) {
              return ItemCard(
                title: '${n.type}: ${n.title}',
                subtitle: n.subject,
                typeLabel: n.type,
                owner: n.ownerName,
                price: n.priceLabel,
                imageUrl: '',
                onTap: () => _navigateToDetail(context, n),
              );
            }).toList();
            final demoNoteCards = _demoPyqs.where((n) {
              if (filter == HomeFilter.books) {
                return false;
              }
              if (filter == HomeFilter.notes && n.type != 'Note') {
                return false;
              }
              if (filter == HomeFilter.pyqs && n.type != 'PYQ') {
                return false;
              }
              return n.title.toLowerCase().contains(query) || n.subject.toLowerCase().contains(query);
            }).map((n) {
              return ItemCard(
                title: '${n.type}: ${n.title}',
                subtitle: n.subject,
                typeLabel: n.type,
                owner: n.ownerName,
                price: n.priceLabel,
                imageUrl: '',
                onTap: () => _navigateToDetail(context, n),
              );
            }).toList();
            final bookCards = books.where((b) {
              if (filter == HomeFilter.notes || filter == HomeFilter.pyqs) {
                return false;
              }
              return b.title.toLowerCase().contains(query) ||
                  b.author.toLowerCase().contains(query) ||
                  b.subject.toLowerCase().contains(query);
            }).map((b) {
              final user = context.read<AuthService>().currentUser;
              final isOwner = user?.id == b.ownerId;
              
              return ItemCard(
                title: b.title,
                subtitle: b.author,
                typeLabel: b.mode,
                owner: b.ownerName,
                price: 'Rs ${b.sellingPrice.toStringAsFixed(0)}',
                imageUrl: b.imageUrls.isNotEmpty ? b.imageUrls.first : '',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => BookDetailScreen(book: b)),
                  );
                },
                menuItems: isOwner ? [
                  const PopupMenuItem(value: 'edit', child: Text('Edit')),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text(
                      'Delete',
                      style: TextStyle(
                        color: b.canDelete ? Colors.red : Colors.grey,
                      ),
                    ),
                    enabled: b.canDelete,
                  ),
                ] : null,
                onMenuSelected: (value) => _handleBookMenu(context, value, b),
              );
            }).toList();
            final demoBookCards = _demoBooks.where((b) {
              if (filter == HomeFilter.notes || filter == HomeFilter.pyqs) {
                return false;
              }
              return b.title.toLowerCase().contains(query) ||
                  b.author.toLowerCase().contains(query) ||
                  b.subject.toLowerCase().contains(query);
            }).map((b) {
              return ItemCard(
                title: b.title,
                subtitle: b.author,
                typeLabel: b.mode,
                owner: b.ownerName,
                price: 'Rs ${b.sellingPrice.toStringAsFixed(0)}',
                imageUrl: b.imageUrls.isNotEmpty ? b.imageUrls.first : '',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => BookDetailScreen(book: b)),
                  );
                },
              );
            }).toList();
            final widgets = [...noteCards, ...demoNoteCards, ...bookCards, ...demoBookCards];
            if (widgets.isEmpty) {
              return const Center(child: Text('No books available'));
            }
            return ListView(
              physics: const BouncingScrollPhysics(),
              children: widgets,
            );
          },
        );
      },
    );
  }

  void _navigateToDetail(BuildContext context, Note note) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PyqDetailScreen(note: note),
      ),
    );
  }

  void _handleBookMenu(BuildContext context, String value, Book book) {
    switch (value) {
      case 'edit':
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => EditBookScreen(book: book),
          ),
        );
        break;
      case 'delete':
        if (!book.canDelete) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('You can only delete a book after it is sold.'),
              backgroundColor: Colors.orange,
            ),
          );
          return;
        }
        _showDeleteDialog(context, book);
        break;
    }
  }

  void _showDeleteDialog(BuildContext context, Book book) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Book'),
        content: const Text('Are you sure you want to delete this book?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              _deleteBook(context, book);
            },
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteBook(BuildContext context, Book book) async {
    try {
      await context.read<FirestoreService>().deleteBook(book.id, book.imageUrls);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Book deleted successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error deleting book: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}

final List<Note> _demoPyqs = [
  Note(
    id: 'demo-note-1',
    title: 'DSA Mid Sem PYQ Set',
    subject: 'Data Structures',
    description: 'Last 5 years solved PYQs for DSA.',
    fileUrl: '',
    priceLabel: 'Rs 39',
    ownerId: 'demo',
    ownerName: 'Campus Topper',
    type: 'PYQ',
    createdAt: DateTime.now(),
  ),
  Note(
    id: 'demo-note-2',
    title: 'DBMS End Sem PYQs',
    subject: 'DBMS',
    description: 'Important repeated DBMS university questions.',
    fileUrl: '',
    priceLabel: 'Rs 49',
    ownerId: 'demo',
    ownerName: 'ECE Senior',
    type: 'PYQ',
    createdAt: DateTime.now(),
  ),
  Note(
    id: 'demo-note-3',
    title: 'Operating Systems Notes',
    subject: 'OS',
    description: 'Concise OS revision notes + expected questions.',
    fileUrl: '',
    priceLabel: 'Free',
    ownerId: 'demo',
    ownerName: 'CSE Club',
    type: 'Note',
    createdAt: DateTime.now(),
  ),
];

final List<Book> _demoBooks = [
  Book(
    id: 'demo-book-1',
    title: 'Engineering Mathematics I',
    author: 'B.S. Grewal',
    subject: 'Mathematics',
    description: 'Clean copy with highlighted formulas.',
    actualPrice: 650,
    sellingPrice: 380,
    mode: 'Sell',
    condition: 'Good',
    imageUrls: ['https://images.unsplash.com/photo-1512820790803-83ca734da794?w=1200'],
    ownerId: 'demo',
    ownerName: 'Rahul S.',
    createdAt: DateTime.now(),
  ),
  Book(
    id: 'demo-book-2',
    title: 'Computer Networks',
    author: 'Kurose & Ross',
    subject: 'Computer Networks',
    description: 'Almost new, used for one semester only.',
    actualPrice: 920,
    sellingPrice: 540,
    mode: 'Sell',
    condition: 'Like New',
    imageUrls: ['https://images.unsplash.com/photo-1481627834876-b7833e8f5570?w=1200'],
    ownerId: 'demo',
    ownerName: 'Ananya P.',
    createdAt: DateTime.now(),
  ),
  Book(
    id: 'demo-book-3',
    title: 'Digital Logic Design',
    author: 'Morris Mano',
    subject: 'Digital Electronics',
    description: 'Available for borrow for 20 days.',
    actualPrice: 700,
    sellingPrice: 220,
    mode: 'Borrow',
    condition: 'Good',
    imageUrls: ['https://images.unsplash.com/photo-1524995997946-a1c2e315a42f?w=1200'],
    ownerId: 'demo',
    ownerName: 'Megha K.',
    createdAt: DateTime.now(),
  ),
];