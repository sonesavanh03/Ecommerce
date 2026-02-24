import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/product.dart';

class ProductService {
  final _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _products =>
      _db.collection('products');

  Future<void> addTestProduct() async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final p = Product(
      id: '',
      name: 'Test Product $now',
      price: 10,
      stock: 5,
      category: 'test',
      imageUrl: '',
      description: 'Created from Flutter',
      isActive: true,
      createdAt: null,
    );

    await _products.add(p.toMapForCreate());
  }

  Stream<int> productCount() {
    return _products.snapshots().map((s) => s.size);
  }
}
