class CartItem {
  final String productId;
  final String name;
  final num price;
  final String imageUrl;
  final int maxStock;
  int qty;

  CartItem({
    required this.productId,
    required this.name,
    required this.price,
    required this.imageUrl,
    required this.maxStock,
    required this.qty,
  });

  num get lineTotal => price * qty;
}
