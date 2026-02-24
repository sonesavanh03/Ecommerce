import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../add_product_page.dart';
import '../utils/ui_helpers.dart';


Future<void> showProductActionsSheet({
  required BuildContext context,
  required QueryDocumentSnapshot<Map<String, dynamic>> doc,
  required CollectionReference<Map<String, dynamic>> productsRef,
}) async {
  final data = doc.data();
  final name = (data['name'] ?? '').toString().trim();

  await showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (ctx) {
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Edit'),
              subtitle: Text(name.isEmpty ? doc.id : name),
              onTap: () async {
                
                Navigator.pop(ctx);
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => AddProductPage(doc: doc)),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.copy_outlined),
              title: const Text('Duplicate'),
              subtitle: const Text('Create a copy as a new product'),
              onTap: () async {
                final ok = await UiHelpers.confirm(
                  context,
                  title: 'Duplicate product?',
                  message: 'Create a copy of "${name.isEmpty ? doc.id : name}"?',
                  confirmText: 'Duplicate',
                );

                if (!ok) return;
                Navigator.pop(ctx);

                final copy = Map<String, dynamic>.from(data);

                // name -> "Name (Copy)"
                final oldName = (copy['name'] ?? '').toString().trim();
                copy['name'] = oldName.isEmpty ? 'New Product (Copy)' : '$oldName (Copy)';

                // reset stock
                copy['stock'] = 0;

                // new timestamp
                copy['createdAt'] = FieldValue.serverTimestamp();

                await productsRef.add(copy);

                UiHelpers.snack(context, 'Duplicated product.');
              },
            ),
            ListTile(
              leading: const Icon(Icons.tag_outlined),
              title: const Text('Copy Product ID'),
              subtitle: Text(doc.id),
              onTap: () async {
                final copyText = name.isEmpty ? doc.id : '$name — ${doc.id}';
                await UiHelpers.copyToClipboard(context, copyText, snackMessage: 'Copied name + ID.');
                if (ctx.mounted) Navigator.pop(ctx);
              },
            ),
            ListTile(
              leading: const Icon(Icons.share_outlined),
              title: const Text('Copy Share Template'),
              subtitle: const Text('Copy a clean product summary'),
              onTap: () async {
                final share = StringBuffer()
                  ..writeln('Name: ${name.isEmpty ? '(No name)' : name}')
                  ..writeln('Category: ${(data['category'] ?? '').toString()}')
                  ..writeln('Price: ${(data['price'] ?? 0).toString()}')
                  ..writeln('Stock: ${(data['stock'] ?? 0).toString()}')
                  ..writeln('ID: ${doc.id}');

                await UiHelpers.copyToClipboard(
                  context,
                  share.toString(),
                  snackMessage: 'Share template copied.',
                );
                if (ctx.mounted) Navigator.pop(ctx);

              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      );
    },
  );
}
