// lib/models/product.dart
class Product {
  final String id;
  final String name;
  final double price;
  int quantity;
  final String? category;
  final DateTime createdAt;

  Product({
    required this.id,
    required this.name,
    required this.price,
    required this.quantity,
    this.category,
    required this.createdAt,
  });

  // Convertir Product en Map pour SQLite
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'price': price,
      'quantity': quantity,
      'category': category,
      'createdAt': createdAt.millisecondsSinceEpoch, // Utilise createdAt
    };
  }

  // Convertir Map en Product depuis SQLite
  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: map['id'],
      name: map['name'],
      price: map['price'],
      quantity: map['quantity'],
      category: map['category'],
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['createdAt']),
    );
  }

  // Copier avec modifications
  // Note: La date de création ne change pas, seule la quantité peut être mise à jour via une vente
  Product copyWith({
    String? name,
    double? price,
    int? quantity,
    String? category,
  }) {
    return Product(
      id: id,
      name: name ?? this.name,
      price: price ?? this.price,
      quantity: quantity ?? this.quantity,
      category: category ?? this.category,
      createdAt: createdAt, // createdAt reste inchangé
    );
  }
}