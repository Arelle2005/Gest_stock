// lib/services/product_service.dart
import '../models/product.dart';
import 'database_service.dart';

class ProductService {
  final DatabaseService _dbService = DatabaseService();

  // Récupérer tous les produits
  Future<List<Product>> getProducts() async {
    try {
      return await _dbService.getProducts();
    } catch (e) {
      print('❌ Erreur récupération produits: $e');
      return [];
    }
  }

  // Ajouter un produit
  Future<bool> addProduct(String name, double price, int quantity, {String? category}) async {
    try {
      final product = Product(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: name,
        price: price,
        quantity: quantity,
        category: category,
        createdAt: DateTime.now(), // Utilise seulement createdAt
      );

      final result = await _dbService.addProduct(product);
      return result > 0;
    } catch (e) {
      print('❌ Erreur ajout produit: $e');
      return false;
    }
  }

  // Modifier un produit
  Future<bool> updateProduct(Product product) async {
    try {
      // La méthode copyWith du modèle mis à jour ne gère pas updatedAt
      final updatedProduct = product.copyWith();
      final result = await _dbService.updateProduct(updatedProduct);
      return result > 0;
    } catch (e) {
      print('❌ Erreur modification produit: $e');
      return false;
    }
  }

  // Supprimer un produit
  Future<bool> deleteProduct(String productId) async {
    try {
      final result = await _dbService.deleteProduct(productId);
      return result > 0;
    } catch (e) {
      print('❌ Erreur suppression produit: $e');
      return false;
    }
  }

  // Récupérer les produits en stock faible
  Future<List<Product>> getLowStockProducts() async {
    try {
      return await _dbService.getLowStockProducts();
    } catch (e) {
      print('❌ Erreur récupération stock faible: $e');
      return [];
    }
  }

  // Méthode pour compter les produits en stock faible
  Future<int> getLowStockCount() async {
    try {
      final lowStockProducts = await _dbService.getLowStockProducts();
      return lowStockProducts.length;
    } catch (e) {
      print('❌ Erreur comptage produits en stock faible: $e');
      return 0;
    }
  }

  // Mettre à jour le stock après une vente
  Future<bool> updateStock(String productId, int quantitySold) async {
    try {
      final product = await _dbService.getProduct(productId);
      if (product != null) {
        final newQuantity = product.quantity - quantitySold;
        if (newQuantity >= 0) {
          // La méthode copyWith du modèle mis à jour ne gère pas updatedAt
          final updatedProduct = product.copyWith(quantity: newQuantity);
          final result = await _dbService.updateProduct(updatedProduct);
          return result > 0;
        }
      }
      return false;
    } catch (e) {
      print('❌ Erreur mise à jour stock: $e');
      return false;
    }
  }
}