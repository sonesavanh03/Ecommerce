import 'package:cloud_firestore/cloud_firestore.dart';

class Product {
  final String id;
  final String name;
  final num price; // use int (cents) later if you want
  final int stock;
  final String category;
  final String imageUrl;
  final String description;
  final bool isActive;
  final Timestamp? createdAt;

  Product({
    required this.id,
    required this.name,
    required this.price,
    required this.stock,
    required this.category,
    required this.imageUrl,
    required this.description,
    required this.isActive,
    required this.createdAt,
  });

  factory Product.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? <String, dynamic>{};

    num _toNum(dynamic v) {
      if (v == null) return 0;
      if (v is num) return v;
      return num.tryParse(v.toString()) ?? 0;
    }

    int _toInt(dynamic v) {
      if (v == null) return 0;
      if (v is int) return v;
      if (v is num) return v.toInt();
      return int.tryParse(v.toString()) ?? 0;
    }

    String _toStr(dynamic v) => (v ?? '').toString();
    bool _toBool(dynamic v, {bool def = true}) => v is bool ? v : def;

    return Product(
      id: doc.id,
      name: _toStr(d['name']),
      price: _toNum(d['price']),
      stock: _toInt(d['stock']),
      category: _toStr(d['category']),
      imageUrl: _toStr(d['imageUrl']),
      description: _toStr(d['description']),
      isActive: _toBool(d['isActive'], def: true),
      createdAt: d['createdAt'] is Timestamp ? d['createdAt'] as Timestamp : null,
    );
  }


  Map<String, dynamic> toMapForCreate() => {
    
        'name': name,
        'price': price,
        'stock': stock,
        'category': category,
        'imageUrl': imageUrl,
        'description': description,
        'isActive': isActive,
        'createdAt': FieldValue.serverTimestamp(), // ✅ server time
      };
  String get safeName => name.trim().isEmpty ? '(No name)' : name.trim();
  bool get isOutOfStock => stock <= 0;

  static const int lowStockThreshold = 5;
  bool get isLowStock => stock > 0 && stock <= lowStockThreshold;

}
