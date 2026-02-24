import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'product_detail_page.dart';
import 'widgets/product_actions_sheet.dart';
import 'models/product.dart';

class ProductTile extends StatelessWidget {
  final QueryDocumentSnapshot<Map<String, dynamic>> doc;
  final CollectionReference<Map<String, dynamic>> productsRef;
  final bool showAll; // you use this to dim inactive items

  const ProductTile({
    super.key,
    required this.doc,
    required this.productsRef,
    required this.showAll,
  });

  @override
  Widget build(BuildContext context) {
    final p = Product.fromDoc(doc);

    final name = p.safeName;
    final category = p.category.trim().isEmpty ? '(No category)' : p.category.trim();
    final price = p.price;
    final stock = p.stock;

    final imageUrl = p.imageUrl;
    final isActive = p.isActive;

    final isDim = showAll && !isActive;

    return Dismissible(
      key: ValueKey(doc.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        color: Colors.red.withOpacity(0.15),
        child: const Icon(Icons.delete, color: Colors.red),
      ),
      confirmDismiss: (_) async {
        final ok = await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text('Delete product?'),
            content: const Text('This will remove it from Firestore.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Delete'),
              ),
            ],
          ),
        );
        return ok == true;
      },
      onDismissed: (_) async {
        final backup = Product.fromDoc(doc).toMapForCreate();
        await doc.reference.delete();
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Deleted: ${name.isEmpty ? doc.id : name}'),
            action: SnackBarAction(
              label: 'UNDO',
              onPressed: () async {
                await productsRef.doc(doc.id).set(backup);
              },
            ),
          ),
        );
      },
      child: Opacity(
        opacity: isDim ? 0.45 : 1.0,
        child: ListTile(
          leading: _ProductThumb(url: imageUrl, dim: isDim),
          isThreeLine: true,
          title: Row(
            children: [
              Expanded(child: Text(name.isEmpty ? '(No name)' : name)),
              const SizedBox(width: 8),
              _StatusBadge(isActive: isActive),
              if (p.isLowStock) ...[
                const SizedBox(width: 6),
                const _LowStockBadge(),
              ],
              if (p.isOutOfStock) ...[
                const SizedBox(width: 6),
                const _OutOfStockBadge(),
              ],
            ],
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(category.isEmpty ? '(No category)' : category),
              Row(
                children: [
                  const Text('Active: '),
                  Switch(
                    value: isActive,
                    onChanged: (v) async {
                      await doc.reference.update({'isActive': v});
                    },
                  ),
                ],
              ),
            ],
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'More',
                icon: const Icon(Icons.more_vert),
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                onPressed: () => showProductActionsSheet(
                  context: context,
                  doc: doc,
                  productsRef: productsRef,
                ),
              ),
              const SizedBox(width: 8),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('Price: $price'),
                  Text('Stock: $stock'),
                ],
              ),
            ],
          ),

          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => ProductDetailPage(docRef: doc.reference)),
            );
          },
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final bool isActive;
  const _StatusBadge({required this.isActive});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isActive ? Colors.green.withOpacity(0.15) : Colors.red.withOpacity(0.15),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        isActive ? 'Active' : 'Inactive',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: isActive ? Colors.green : Colors.red,
        ),
      ),
    );
  }
}

class _OutOfStockBadge extends StatelessWidget {
  const _OutOfStockBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.orange.withOpacity(0.18),
        borderRadius: BorderRadius.circular(999),
      ),
      child: const Text(
        'Out of stock',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Colors.orange,
        ),
      ),
    );
  }
}
class _LowStockBadge extends StatelessWidget {
  const _LowStockBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.amber.withOpacity(0.20),
        borderRadius: BorderRadius.circular(999),
      ),
      child: const Text(
        'Low stock',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Colors.amber,
        ),
      ),
    );
  }
}


class _ProductThumb extends StatelessWidget {
  final String url;
  final bool dim;
  const _ProductThumb({required this.url, required this.dim});

  @override
  Widget build(BuildContext context) {
    final size = 44.0;

    if (url.trim().isEmpty) {
      return CircleAvatar(
        radius: size / 2,
        child: const Icon(Icons.image_outlined),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.network(
        url.trim(),
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          color: Colors.black12,
          child: const Icon(Icons.broken_image_outlined),
        ),
      ),
    );
  }
}
