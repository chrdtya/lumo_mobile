import 'package:flutter/material.dart';
import '../../data/models.dart';
import '../theme.dart';

class TxnTile extends StatelessWidget {
  const TxnTile({super.key, required this.txn, this.hidden = false});
  final Txn txn;
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    final c = txn.category;
    final positive = txn.amount > 0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(color: c.color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(15)),
            child: Icon(c.icon, color: c.color, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(txn.title, style: LumoText.body.copyWith(fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 3),
                Text(txn.subtitle, style: LumoText.label, maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                hidden ? '••••••' : rupiah(txn.amount, sign: true),
                style: LumoText.body.copyWith(fontWeight: FontWeight.w600, color: positive ? LumoColors.lime : LumoColors.ink),
              ),
              const SizedBox(height: 3),
              Text(_time(txn.date), style: LumoText.label),
            ],
          ),
        ],
      ),
    );
  }

  static String _time(DateTime d) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(d.year, d.month, d.day);
    final diff = today.difference(day).inDays;
    final hm = '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    if (diff == 0) return 'Today, $hm';
    if (diff == 1) return 'Yesterday';
    return '$diff days ago';
  }
}
