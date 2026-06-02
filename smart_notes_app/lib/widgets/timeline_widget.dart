import 'package:flutter/material.dart';

class TimelineWidget extends StatelessWidget {
  final List<Map<String, dynamic>> timeline;

  const TimelineWidget({super.key, required this.timeline});

  IconData _getIconForLabel(String? iconName) {
    switch (iconName) {
      case 'request': return Icons.send_rounded;
      case 'accept': return Icons.handshake_rounded;
      case 'payment': return Icons.payment_rounded;
      case 'payment_final': return Icons.account_balance_wallet_rounded;
      case 'delivery': return Icons.local_shipping_rounded;
      case 'return': return Icons.keyboard_return_rounded;
      default: return Icons.check_circle_outline_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (timeline.isEmpty) {
      return const Center(child: Text('No timeline available'));
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: timeline.length,
      itemBuilder: (context, index) {
        final event = timeline[index];
        final isActive = event['active'] == true;
        final ts = event['timestamp'];
        final date = ts is String ? DateTime.tryParse(ts) : null;
        
        final iconData = _getIconForLabel(event['icon'] as String?);
        final color = isActive ? Theme.of(context).colorScheme.primary : Colors.grey.shade400;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Timeline line and icon
            SizedBox(
              width: 40,
              child: Column(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isActive ? color.withValues(alpha: 0.15) : Colors.transparent,
                      border: Border.all(color: color, width: 2),
                    ),
                    child: Icon(iconData, size: 16, color: color),
                  ),
                  if (index != timeline.length - 1)
                    Container(
                      width: 2,
                      height: 50,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: isActive ? color.withValues(alpha: 0.5) : Colors.grey.shade300,
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            // Event Details
            Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isActive ? Colors.white : Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: isActive 
                    ? [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 4))]
                    : [],
                  border: Border.all(color: isActive ? color.withValues(alpha: 0.2) : Colors.grey.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      event['label']?.toString() ?? '',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: isActive ? Colors.black87 : Colors.grey.shade600,
                      ),
                    ),
                    if (date != null) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(Icons.access_time_rounded, size: 14, color: Colors.grey.shade500),
                          const SizedBox(width: 4),
                          Text(
                            '${date.day}/${date.month}/${date.year} at ${date.hour}:${date.minute.toString().padLeft(2, '0')}',
                            style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}