import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class CustomerOrdersPage extends StatelessWidget {
  const CustomerOrdersPage({super.key});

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
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Center(child: Text('Please sign in to view your orders.'));
    }

    final ordersRef = FirebaseFirestore.instance.collection('orders');
    final stream = ordersRef
        .where('customerUid', isEqualTo: user.uid)
        .orderBy('createdAt', descending: true)
        .snapshots();

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: stream,
      builder: (context, snap) {
        if (snap.hasError) {
          return Center(child: Text('Error: ${snap.error}'));
        }
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snap.data!.docs;
        if (docs.isEmpty) {
          return const Center(child: Text('No orders yet.'));
        }

        return ListView.separated(
          itemCount: docs.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (context, i) {
            final doc = docs[i];
            final d = doc.data();

            final status = (d['status'] ?? 'Pending').toString();
            final total = _toNum(d['total']);
            final createdAt = d['createdAt'] is Timestamp ? d['createdAt'] as Timestamp : null;
            final items = (d['items'] is List) ? (d['items'] as List) : const [];
            final address = (d['address'] ?? '').toString().trim();

            final shortId = doc.id.length >= 8 ? doc.id.substring(0, 8) : doc.id;

            return ExpansionTile(
              title: Text('#$shortId ? $status'),
              subtitle: Text(
                'Items: ${items.length} ? Total: $total'
                '${createdAt == null ? '' : ' ? ${_fmtDate(createdAt)}'}',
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
                            child: Text('$q x $n (price: $p)'),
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
    );
  }
}
