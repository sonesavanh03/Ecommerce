import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../models/product.dart';
import '../cart/cart_scope.dart';

class CustomerProductDetailPage extends StatelessWidget {
  final String productId;
  const CustomerProductDetailPage({super.key, required this.productId});

  @override
  Widget build(BuildContext context) {
    final docRef =
        FirebaseFirestore.instance.collection('products').doc(productId);

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: docRef.snapshots(),
      builder: (context, snap) {
        if (snap.hasError)
          return Scaffold(body: Center(child: Text('Error: ${snap.error}')));
        if (!snap.hasData) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }

        final doc = snap.data!;
        if (!doc.exists) {
          return const Scaffold(
              body: Center(child: Text('Product not found.')));
        }

        final p = Product.fromDoc(doc);
        final cart = CartScope.of(context);
        debugPrint('CART INSTANCE = ${identityHashCode(cart)}');

        return Scaffold(
          appBar: AppBar(title: Text(p.safeName)),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (p.imageUrl.trim().isNotEmpty)
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    height: 320, // adjust: 260–360 looks good
                    color: Colors.black12, // clean background
                    padding: const EdgeInsets.all(12),
                    child: Image.network(
                      p.imageUrl,
                      fit: BoxFit.contain, // ✅ no crop
                      alignment: Alignment.center,
                      errorBuilder: (_, __, ___) => const Center(
                        child: Icon(Icons.broken_image, size: 48),
                      ),
                      loadingBuilder: (context, child, progress) {
                        if (progress == null) return child;
                        return const Center(child: CircularProgressIndicator());
                      },
                    ),
                  ),
                )
              else
                Container(
                  height: 180,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    color: Colors.black12,
                  ),
                  child: const Icon(Icons.image, size: 64),
                ),
              const SizedBox(height: 12),
              Text(p.safeName, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 6),
              Text('Price: ${p.price}'),
              Text('Stock: ${p.stock}'),
              const SizedBox(height: 12),
              if (p.description.trim().isNotEmpty) Text(p.description),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: (p.stock <= 0 || !p.isActive)
                    ? null
                    : () {
                        cart.addProduct(p, qty: 1);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Added: ${p.safeName}')),
                        );
                      },
                icon: const Icon(Icons.add_shopping_cart),
                label: const Text('Add to cart'),
              ),
            ],
          ),
        );
      },
    );
  }
}
