import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'add_product_page.dart';
import 'product_tile.dart';
import 'models/product.dart';
import 'orders_page.dart';



class ProductsPage extends StatefulWidget {
  const ProductsPage({super.key});

  @override
  State<ProductsPage> createState() => _ProductsPageState();
}

class _ProductsPageState extends State<ProductsPage> {
  bool _showAll = false;

  final _searchCtrl = TextEditingController();
  final _searchFocus = FocusNode();

  String _query = '';
  String _category = 'All';
  String _sort = 'Newest';
  String _stockFilter = 'All';

  @override
  void dispose() {
    _searchCtrl.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final CollectionReference<Map<String, dynamic>> productsRef =
        FirebaseFirestore.instance.collection('products');

    final Stream<QuerySnapshot<Map<String, dynamic>>> stream = (_showAll
            ? productsRef.orderBy('createdAt', descending: true)
            : productsRef
                .where('isActive', isEqualTo: true)
                .orderBy('createdAt', descending: true))
        .snapshots();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Products'),
        actions: [
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.exit_to_app),
            onPressed: () async => FirebaseAuth.instance.signOut(),
          ),
          IconButton(
            icon: Icon(_showAll ? Icons.visibility : Icons.visibility_off),
            tooltip: _showAll ? 'Showing ALL' : 'Showing ACTIVE only',
            onPressed: () => setState(() => _showAll = !_showAll),
          ),
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Add Product',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AddProductPage()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.receipt_long),
            tooltip: 'Orders',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const OrdersPage()),
              );
            },
          ),

        ],
      ),
      body: Column(
        children: [
          // Search
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
            child: TextField(
              focusNode: _searchFocus,
              autofocus: true,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => FocusScope.of(context).unfocus(),
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'Search products',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _query = '');
                        },
                      ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
            ),
          ),

          // Sort (hide while searching)
          if (_query.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: Row(
                children: [
                  const Text('Sort: '),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButton<String>(
                      isExpanded: true,
                      value: _sort,
                      items: const [
                        DropdownMenuItem(value: 'Newest', child: Text('Newest')),
                        DropdownMenuItem(
                            value: 'Price: Low → High',
                            child: Text('Price: Low → High')),
                        DropdownMenuItem(
                            value: 'Price: High → Low',
                            child: Text('Price: High → Low')),
                        DropdownMenuItem(
                            value: 'Stock: Low → High',
                            child: Text('Stock: Low → High')),
                        DropdownMenuItem(
                            value: 'Stock: High → Low',
                            child: Text('Stock: High → Low')),
                      ],
                      onChanged: (v) => setState(() => _sort = v ?? 'Newest'),
                    ),
                  ),
                ],
              ),
            ),
          // Stock filter (hide while searching)
          if (_query.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: Row(
                children: [
                  const Text('Stock: '),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButton<String>(
                      isExpanded: true,
                      value: _stockFilter,
                      items: const [
                        DropdownMenuItem(value: 'All', child: Text('All')),
                        DropdownMenuItem(
                          value: 'Low stock (≤5)',
                          child: Text('Low stock (≤5)'),
                        ),
                        DropdownMenuItem(
                          value: 'Out of stock',
                          child: Text('Out of stock'),
                        ),
                      ],
                      onChanged: (v) => setState(() => _stockFilter = v ?? 'All'),
                    ),
                  ),
                ],
              ),
            ),


          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: stream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final allDocs = snapshot.data!.docs;

                // Build category options from existing docs
                final catMap = <String, String>{}; // key=lowercase, value=display
                for (final d in allDocs) {
                  final raw = (d.data()['category'] ?? '').toString().trim();
                  if (raw.isEmpty) continue;
                  catMap.putIfAbsent(raw.toLowerCase(), () => raw);
                }

                final catOptions = <String>[
                  'All',
                  ...catMap.values.toList()
                    ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase())),
                ];

                final selectedCat =
                    catOptions.contains(_category) ? _category : 'All';
                final selectedKey = selectedCat.trim().toLowerCase();

                // Filter
                final docs = allDocs.where((d) {
                  final data = d.data();
                  final name =
                      (data['name'] ?? '').toString().toLowerCase().trim();
                  final cat =
                      (data['category'] ?? '').toString().toLowerCase().trim();

                  final matchCat = selectedKey == 'all' || cat == selectedKey;

                  final isNumberQuery = RegExp(r'^\d+$').hasMatch(_query);

                  final priceNum = (data['price'] is num)
                      ? data['price'] as num
                      : num.tryParse('${data['price']}');

                  final stockNum = (data['stock'] is int)
                      ? data['stock'] as int
                      : int.tryParse('${data['stock']}');

                  final matchText = _query.isEmpty
                      ? true
                      : isNumberQuery
                          ? (priceNum?.toString() == _query ||
                              stockNum?.toString() == _query)
                          : (name.contains(_query) || cat.contains(_query));

                  final t = Product.lowStockThreshold;
                  final matchStock = switch (_stockFilter) {
                    'Low stock (≤5)' => (stockNum != null && stockNum > 0 && stockNum <= t),
                    'Out of stock' => (stockNum != null && stockNum <= 0),
                    _ => true,
                  };

                  return matchText && matchCat && matchStock;

                  
                }).toList();

                // Sort (UI sort)
                docs.sort((a, b) {
                  final da = a.data();
                  final db = b.data();

                  num pa() => (da['price'] is num)
                      ? da['price'] as num
                      : num.tryParse('${da['price']}') ?? 0;
                  num pb() => (db['price'] is num)
                      ? db['price'] as num
                      : num.tryParse('${db['price']}') ?? 0;

                  int sa() => (da['stock'] is int)
                      ? da['stock'] as int
                      : int.tryParse('${da['stock']}') ?? 0;
                  int sb() => (db['stock'] is int)
                      ? db['stock'] as int
                      : int.tryParse('${db['stock']}') ?? 0;

                  switch (_sort) {
                    case 'Price: Low → High':
                      return pa().compareTo(pb());
                    case 'Price: High → Low':
                      return pb().compareTo(pa());
                    case 'Stock: Low → High':
                      return sa().compareTo(sb());
                    case 'Stock: High → Low':
                      return sb().compareTo(sa());
                    case 'Newest':
                    default:
                      return 0; // keep Firestore order
                  }
                });

                if (docs.isEmpty) {
                  final q = _query.trim();
                  return Center(
                    child: Text(q.isEmpty
                        ? 'No products found.'
                        : 'No results for "$q".'),
                  );
                }

                return Column(
                  children: [
                    // Category (hide while searching)
                    if (_query.isEmpty)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                        child: Row(
                          children: [
                            const Text('Category: '),
                            const SizedBox(width: 8),
                            Expanded(
                              child: DropdownButton<String>(
                                isExpanded: true,
                                value: selectedCat,
                                items: catOptions
                                    .map((c) => DropdownMenuItem(
                                          value: c,
                                          child: Text(c),
                                        ))
                                    .toList(),
                                onChanged: (v) =>
                                    setState(() => _category = v ?? 'All'),
                              ),
                            ),
                          ],
                        ),
                      ),

                    Expanded(
                      child: RefreshIndicator(
                        onRefresh: () async {
                          await Future.delayed(
                              const Duration(milliseconds: 400));
                        },
                        child: ListView.separated(
                          physics: const AlwaysScrollableScrollPhysics(),
                          itemCount: docs.length,
                          separatorBuilder: (_, __) =>
                              const Divider(height: 1),
                          itemBuilder: (context, i) {
                            final doc = docs[i];
                            return ProductTile(
                              doc: doc,
                              productsRef: productsRef,
                              showAll: _showAll,
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
