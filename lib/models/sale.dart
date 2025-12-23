// lib/models/sale.dart
import 'product.dart';

class Sale {
  final String id; // ID interne de la vente
  final String userId; // L'utilisateur qui a fait la vente
  final List<SaleItem> items; // Les produits vendus
  final double total; // Le total de la vente
  final DateTime saleDate; // La date de la vente
  final String invoiceNumber; // Le numéro de facture

  Sale({
    required this.id,
    required this.userId,
    required this.items,
    required this.total,
    required this.saleDate,
    required this.invoiceNumber, // Ajout du numéro de facture
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'total': total,
      'saleDate': saleDate.millisecondsSinceEpoch,
      'invoiceNumber': invoiceNumber, // Ajout dans le map
    };
  }

  factory Sale.fromMap(Map<String, dynamic> map, List<SaleItem> items) {
    return Sale(
      id: map['id'],
      userId: map['userId'],
      items: items, // Les items sont récupérés séparément
      total: map['total'],
      saleDate: DateTime.fromMillisecondsSinceEpoch(map['saleDate']),
      invoiceNumber: map['invoiceNumber'], // Récupération du numéro de facture
    );
  }
}

class SaleItem {
  final String saleId; // Référence à la vente
  final String productId; // Référence au produit
  final String productName; // Nom du produit au moment de la vente
  final double price; // Prix unitaire au moment de la vente
  final int quantity; // Quantité vendue

  SaleItem({
    required this.saleId,
    required this.productId,
    required this.productName,
    required this.price,
    required this.quantity,
  });

  Map<String, dynamic> toMap() {
    return {
      'saleId': saleId,
      'productId': productId,
      'productName': productName,
      'price': price,
      'quantity': quantity,
    };
  }

  factory SaleItem.fromMap(Map<String, dynamic> map) {
    return SaleItem(
      saleId: map['saleId'],
      productId: map['productId'],
      productName: map['productName'],
      price: map['price'],
      quantity: map['quantity'],
    );
  }
}

// Nouveau modèle pour la facture
class Invoice {
  final String id; // ID interne de la facture
  final String invoiceNumber; // Numéro de facture unique (ex: FACT-0001)
  final String saleId; // Référence à la vente
  final String userId; // Utilisateur
  final double total; // Total de la facture
  final DateTime date; // Date de la facture

  Invoice({
    required this.id,
    required this.invoiceNumber,
    required this.saleId,
    required this.userId,
    required this.total,
    required this.date,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'invoiceNumber': invoiceNumber,
      'saleId': saleId,
      'userId': userId,
      'total': total,
      'date': date.millisecondsSinceEpoch,
    };
  }

  factory Invoice.fromMap(Map<String, dynamic> map) {
    return Invoice(
      id: map['id'],
      invoiceNumber: map['invoiceNumber'],
      saleId: map['saleId'],
      userId: map['userId'],
      total: map['total'],
      date: DateTime.fromMillisecondsSinceEpoch(map['date']),
    );
  }
}