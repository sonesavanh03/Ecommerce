import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../models/product.dart';
import '../cart/cart_scope.dart';
import 'customer_product_detail_page.dart';

class CatalogPage extends StatelessWidget {
  const CatalogPage({super.key});

  @override
  Widget build(BuildContext context) {
    final productsRef = FirebaseFirestore.instance.collection('products');

    final stream = productsRef
        .where('isActive', isEqualTo: true)
        .orderBy('createdAt', descending: true)
        .snapshots();

    final cart = CartScope.of(context);
    debugPrint('CART INSTANCE = ${identityHashCode(cart)}');

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: stream,
      builder: (context, snap) {
        if (snap.hasError) return Center(child: Text('Error: ${snap.error}'));
        if (!snap.hasData)
          return const Center(child: CircularProgressIndicator());

        final docs = snap.data!.docs;
        if (docs.isEmpty)
          return const Center(child: Text('No active products.'));

        final products = docs.map((d) => Product.fromDoc(d)).toList();

        return ListView.separated(
          itemCount: products.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (context, i) {
            final p = products[i];

            return ListTile(
              leading: (p.imageUrl.trim().isEmpty)
                  ? const CircleAvatar(child: Icon(Icons.image_not_supported))
                  : CircleAvatar(backgroundImage: NetworkImage(p.imageUrl)),
              title: Text(p.safeName),
              subtitle: Text('Price: ${p.price}  •  Stock: ${p.stock}'),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CustomerProductDetailPage(productId: p.id),
                  ),
                );
              },
              trailing: FilledButton(
                onPressed: p.stock <= 0
                    ? null
                    : () {
                        cart.addProduct(p, qty: 1);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Added: ${p.safeName}')),
                        );
                      },
                child: const Text('Add'),
              ),
            );
          },
        );
      },
    );
  }
}
