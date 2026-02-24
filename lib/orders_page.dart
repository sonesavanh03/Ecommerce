import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class OrdersPage extends StatelessWidget {
  const OrdersPage({super.key});

  static const statuses = ['Pending', 'Confirmed', 'Delivered', 'Cancelled'];

  num _toNum(dynamic v) {
    if (v == null) return 0;
    if (v is num) return v;
    return num.tryParse(v.toString()) ?? 0;
  }

  String _fmtDate(Timestamp? ts) {
    if (ts == null) return '';
    final d = ts.toDate().toLocal();
    String two(int x) => x.toString().padLeft(2, '0');
    return '${d.year}-${two(d.month)}-${two(d.day)} ${two(d.hour)}:${two(d.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final ordersRef = FirebaseFirestore.instance.collection('orders');

    return Scaffold(
      appBar: AppBar(title: const Text('Orders')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: ordersRef.orderBy('createdAt', descending: true).snapshots(),
        builder: (context, snap) {
          if (snap.hasError) return Center(child: Text('Error: ${snap.error}'));
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());

          final docs = snap.data!.docs;
          if (docs.isEmpty) return const Center(child: Text('No orders yet.'));

          return ListView.separated(
            itemCount: docs.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final doc = docs[i];
              final d = doc.data();

              final name = (d['customerName'] ?? '').toString().trim();
              final phone = (d['phone'] ?? '').toString().trim();
              final address = (d['address'] ?? '').toString().trim();
              final statusRaw = (d['status'] ?? 'Pending').toString();
              final status = statuses.contains(statusRaw) ? statusRaw : 'Pending';

              final items = (d['items'] is List) ? (d['items'] as List) : const [];
              final total = _toNum(d['total']);
              final createdAt = d['createdAt'] is Timestamp ? d['createdAt'] as Timestamp : null;

              final shortId = doc.id.length >= 6 ? doc.id.substring(0, 6) : doc.id;

              return ExpansionTile(
                title: Row(
                  children: [
                    Text('#$shortId'),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(name.isEmpty ? '(No name)' : name),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.blue.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        status,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
                subtitle: Text(
                  '${phone.isEmpty ? '' : phone}  •  ${items.length} item(s)  •  Total: $total'
                  '${createdAt == null ? '' : '  •  ${_fmtDate(createdAt)}'}',
                ),
                trailing: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: status,
                    items: statuses
                        .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                        .toList(),
                    onChanged: (v) async {
                      if (v == null) return;
                      await doc.reference.update({
                        'status': v,
                        'updatedAt': FieldValue.serverTimestamp(),
                      });
                    },
                  ),
                ),
                children: [
                  if (address.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: Text('Address: $address'),
                    ),
                  if (items.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Items:', style: TextStyle(fontWeight: FontWeight.w600)),
                          const SizedBox(height: 8),
                          ...items.map((it) {
                            final m = (it is Map) ? it : {};
                            final n = (m['name'] ?? '').toString();
                            final q = (m['qty'] ?? 1).toString();
                            final p = (m['price'] ?? '').toString();
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Text('• $q × $n  (price: $p)'),
                            );
                          }),
                        ],
                      ),
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
