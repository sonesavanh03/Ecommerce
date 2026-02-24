import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../cart/cart_scope.dart';
import 'order_success_page.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CheckoutPage extends StatefulWidget {
  const CheckoutPage({super.key});

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  final _formKey = GlobalKey<FormState>();

  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();

  bool _saving = false;

  int _toInt(dynamic v) {
    if (v == null) return 0;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString()) ?? 0;
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _placeOrder() async {
    final cart = CartScope.of(context);
    if (cart.isEmpty) return;

    setState(() => _saving = true);

    try {
      final db = FirebaseFirestore.instance;
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) {
        throw Exception('You must be signed in to place an order.');
      }

      final orderRef = db.collection('orders').doc(); // auto id

      final items = cart.items.toList();
      final itemsData = items
          .map((it) => {
                'productId': it.productId,
                'name': it.name,
                'qty': it.qty,
                'price': it.price,
                'imageUrl': it.imageUrl,
                'lineTotal': it.lineTotal,
              })
          .toList();

      await db.runTransaction((txn) async {
        // Re-check stock at checkout time and decrement atomically.
        for (final it in items) {
          final productRef = db.collection('products').doc(it.productId);
          final snap = await txn.get(productRef);
          if (!snap.exists) {
            throw Exception('Product not found: ${it.name}');
          }

          final data = snap.data() as Map<String, dynamic>? ?? {};
          final isActive =
              data['isActive'] is bool ? data['isActive'] as bool : true;
          final stock = _toInt(data['stock']);

          if (!isActive) {
            throw Exception('Product inactive: ${it.name}');
          }
          if (stock < it.qty) {
            throw Exception(
                'Not enough stock for ${it.name}. Available: $stock');
          }

          final newStock = stock - it.qty;
          final updates = <String, dynamic>{
            'stock': newStock,
          };
          if (newStock <= 0) {
            updates['isActive'] = false; // hide from customer catalog
          }
          txn.update(productRef, updates);
        }

        txn.set(orderRef, {
          'customerName': _name.text.trim(),
          'phone': _phone.text.trim(),
          'address': _address.text.trim(),
          'customerUid': uid,
          'status': 'Pending',
          'items': itemsData,
          'total': cart.subtotal,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });

      cart.clear();

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
            builder: (_) => OrderSuccessPage(orderId: orderRef.id)),
      );
    } catch (e, st) {
      debugPrint('CHECKOUT ERROR: $e');
      debugPrint('$st');

      // Show a clearer error on web
      final msg = e.toString();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Checkout failed: $msg')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = CartScope.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              Text('Items: ${cart.totalQty()}  •  Subtotal: ${cart.subtotal}'),
              const SizedBox(height: 16),
              TextFormField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Customer name'),
                validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _phone,
                decoration: const InputDecoration(labelText: 'Phone'),
                validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _address,
                decoration:
                    const InputDecoration(labelText: 'Address (optional)'),
                maxLines: 2,
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: _saving
                    ? null
                    : () {
                        if (_formKey.currentState?.validate() != true) return;
                        _placeOrder();
                      },
                child: Text(_saving ? 'Placing order...' : 'Place Order'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
