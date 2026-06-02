import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/transaction_model.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../widgets/timeline_widget.dart';

class TransactionScreen extends StatelessWidget {
  const TransactionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final me = context.read<AuthService>().currentUser;
    if (me == null) {
      return const Scaffold(body: Center(child: Text('Sign in to view transactions')));
    }
    
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: const Text('Transactions', style: TextStyle(fontWeight: FontWeight.w700)),
        elevation: 0,
        backgroundColor: Theme.of(context).colorScheme.surface,
      ),
      body: StreamBuilder<List<TransactionModel>>(
        stream: context.read<FirestoreService>().getTransactionsForUser(me.id),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final txs = snapshot.data ?? <TransactionModel>[];
          if (txs.isEmpty) {
            return _buildEmptyState(context);
          }
          
          return ListView.separated(
            itemCount: txs.length,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            separatorBuilder: (_, _) => const SizedBox(height: 16),
            itemBuilder: (context, index) {
              return _TransactionCard(tx: txs[index], currentUserId: me.id);
            },
          );
        },
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.receipt_long_rounded, size: 80, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text(
            'No transactions yet',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 8),
          Text(
            'Your buying, selling, and borrowing\nactivities will appear here.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey.shade500),
          ),
        ],
      ),
    );
  }
}

class _TransactionCard extends StatelessWidget {
  final TransactionModel tx;
  final String currentUserId;

  const _TransactionCard({required this.tx, required this.currentUserId});

  bool get isOwner => tx.ownerId == currentUserId;
  bool get isBorrow => tx.bookMode == 'Borrow';

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          title: Text(
            tx.bookTitle,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                _Badge(text: tx.bookMode, color: colorScheme.secondary),
                _Badge(text: tx.status, color: colorScheme.primary),
                if (tx.paymentStatus == 'Completed')
                  _Badge(text: 'Paid', color: Colors.green)
              ],
            ),
          ),
          childrenPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          children: [
            const Divider(height: 30),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  isOwner ? 'Buyer: ${tx.buyerName}' : 'Seller: ${tx.sellerName}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(
                  'ETA: ${tx.estimatedDelivery == null ? 'TBD' : _fmt(tx.estimatedDelivery!)}',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                ),
              ],
            ),
            const SizedBox(height: 24),
            
            // Timeline
            TimelineWidget(timeline: tx.timeline),
            
            const SizedBox(height: 24),
            
            // Actions
            SizedBox(
              width: double.infinity,
              child: _buildActions(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActions(BuildContext context) {
    final firestore = context.read<FirestoreService>();
    
    if (isOwner) {
      // ----------------- OWNER ACTIONS -----------------
      if (tx.status == 'Request Sent') {
        return Row(
          children: [
            Expanded(
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
                onPressed: () => firestore.setRequestDecision(transactionId: tx.transactionId, accept: false),
                child: const Text('Reject', style: TextStyle(color: Colors.red)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
                onPressed: () => firestore.setRequestDecision(transactionId: tx.transactionId, accept: true),
                child: const Text('Accept Request'),
              ),
            ),
          ],
        );
      } else if (tx.status == '50% Payment Done' || tx.status == 'Full Payment Done') {
        return FilledButton.icon(
          style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
          onPressed: () => firestore.updateTransactionStatus(tx.transactionId, 'Book Delivered'),
          icon: const Icon(Icons.local_shipping),
          label: const Text('Mark as Delivered'),
        );
      }
    } else {
      // ----------------- BUYER/BORROWER ACTIONS -----------------
      if (tx.status == 'Request Accepted') {
        if (isBorrow) {
          return FilledButton.icon(
            style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
            onPressed: () => firestore.updateTransactionStatus(
              tx.transactionId, 
              '50% Payment Done',
              initialPaid: true,
            ),
            icon: const Icon(Icons.payment),
            label: const Text('Pay 50% Initial Amount'),
          );
        } else {
          return FilledButton.icon(
            style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
            onPressed: () => firestore.updateTransactionStatus(
              tx.transactionId, 
              'Full Payment Done',
              initialPaid: true,
              finalPaid: true,
            ),
            icon: const Icon(Icons.payment),
            label: const Text('Make Full Payment'),
          );
        }
      } else if (isBorrow && tx.status == 'Book Delivered') {
        return FilledButton.icon(
          style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
          onPressed: () => firestore.updateTransactionStatus(tx.transactionId, 'Book Returned'),
          icon: const Icon(Icons.keyboard_return),
          label: const Text('Return Book'),
        );
      } else if (isBorrow && tx.status == 'Book Returned') {
        return FilledButton.icon(
          style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
          onPressed: () => firestore.updateTransactionStatus(
            tx.transactionId, 
            'Final Payment Done',
            finalPaid: true,
          ),
          icon: const Icon(Icons.account_balance_wallet),
          label: const Text('Pay Final 50% Amount'),
        );
      }
    }
    
    // No actions required
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        'Waiting for other party / Completed',
        style: TextStyle(color: Colors.grey.shade600, fontWeight: FontWeight.w500),
      ),
    );
  }

  String _fmt(DateTime d) => '${d.day}/${d.month}/${d.year}';
}

class _Badge extends StatelessWidget {
  final String text;
  final Color color;

  const _Badge({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
