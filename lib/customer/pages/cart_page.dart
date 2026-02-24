import 'package:flutter/material.dart';

import '../cart/cart_scope.dart';
import 'checkout_page.dart';

class CartPage extends StatelessWidget {
  const CartPage({super.key});

  @override
  Widget build(BuildContext context) {
    final cart = CartScope.of(context);
    debugPrint('CART INSTANCE = ${identityHashCode(cart)}');

    return AnimatedBuilder(
      animation: cart,
      builder: (context, _) {
        if (cart.isEmpty) {
          return const Center(child: Text('Your cart is empty.'));
        }

        final items = cart.items;

        return Column(
          children: [
            Expanded(
              child: ListView.separated(
                itemCount: items.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final it = items[i];
                  return ListTile(
                    leading: (it.imageUrl.trim().isEmpty)
                        ? const CircleAvatar(child: Icon(Icons.shopping_bag))
                        : CircleAvatar(
                            backgroundImage: NetworkImage(it.imageUrl)),
                    title: Text(it.name),
                    subtitle:
                        Text('Price: ${it.price}  •  Line: ${it.lineTotal}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          onPressed: () => cart.dec(it.productId),
                          icon: const Icon(Icons.remove_circle_outline),
                        ),
                        Text('${it.qty}',
                            style:
                                const TextStyle(fontWeight: FontWeight.w700)),
                        IconButton(
                          onPressed: it.qty >= it.maxStock
                              ? null
                              : () => cart.inc(it.productId),
                          icon: const Icon(Icons.add_circle_outline),
                        ),
                        IconButton(
                          onPressed: () => cart.remove(it.productId),
                          icon: const Icon(Icons.delete_outline),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Subtotal: ${cart.subtotal}',
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                    ),
                    FilledButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const CheckoutPage()),
                        );
                      },
                      child: const Text('Checkout'),
                    ),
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
