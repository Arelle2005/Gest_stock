// lib/services/sale_service.dart
import '../models/sale.dart';
import '../models/product.dart';
import 'database_service.dart';
import 'product_service.dart';
import 'dart:core';

class SaleService {
  final DatabaseService _dbService = DatabaseService();
  final ProductService _productService = ProductService();

  // Enregistrer une nouvelle vente avec numéro de facture
  Future<bool> recordSale(String userId, List<SaleItem> items) async {
    try {
      double total = 0.0;
      for (final item in items) {
        total += (item.price * item.quantity);
      }

      // Générer le numéro de facture
      final invoiceNumber = await _dbService.getNextInvoiceNumber();

      final sale = Sale(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        userId: userId,
        items: items, // Note: items contient saleId vide ici
        total: total,
        saleDate: DateTime.now(),
        invoiceNumber: invoiceNumber, // Utiliser le numéro généré
      );

      // DEBUG : Afficher les items avant l'ajout
      print('DEBUG: Items envoyés à addSale: ${sale.items.map((i) => "${i.productId}: ${i.quantity}").toList()}');

      final result = await _dbService.addSale(sale);
      if (result != -1) {
        // Mise à jour du stock
        for (final item in items) {
          await _productService.updateStock(item.productId, item.quantity);
        }
        print('✅ Vente enregistrée, ID: ${sale.id}, Facture: ${sale.invoiceNumber}');

        // Créer un enregistrement dans la table invoices
        final invoice = Invoice(
          id: DateTime.now().millisecondsSinceEpoch.toString(), // Générer un ID unique pour la facture
          invoiceNumber: sale.invoiceNumber,
          saleId: sale.id,
          userId: userId,
          total: total,
          date: DateTime.now(),
        );
        await _dbService.addInvoice(invoice);
        print('✅ Facture enregistrée: ${invoice.invoiceNumber}');

        return true;
      } else {
        print('❌ Échec de l\'enregistrement de la vente dans la base de données');
        return false;
      }
    } catch (e) {
      print('❌ Erreur lors de l\'enregistrement de la vente: $e');
      return false;
    }
  }

  // Récupérer une vente spécifique
  Future<Sale?> getSale(String saleId) async {
    try {
      return await _dbService.getSale(saleId);
    } catch (e) {
      print('❌ Erreur lors de la récupération de la vente: $e');
      return null;
    }
  }

  // Récupérer toutes les ventes
  Future<List<Sale>> getSales() async {
    try {
      return await _dbService.getSales();
    } catch (e) {
      print('❌ Erreur lors de la récupération des ventes: $e');
      return [];
    }
  }

  // Récupérer les ventes d'un utilisateur
  Future<List<Sale>> getSalesByUser(String userId) async {
    try {
      return await _dbService.getSalesByUser(userId);
    } catch (e) {
      print('❌ Erreur lors de la récupération des ventes de l\'utilisateur: $e');
      return [];
    }
  }

  // Récupérer les ventes d'une date spécifique
  Future<List<Sale>> getSalesByDate(DateTime date) async {
    try {
      return await _dbService.getSalesByDate(date);
    } catch (e) {
      print('❌ Erreur lors de la récupération des ventes de la date: $e');
      return [];
    }
  }

  // Nouvelle méthode : Récupérer les ventes d'aujourd'hui
  Future<List<Sale>> getSalesToday() async {
    final today = DateTime.now();
    return await getSalesByDate(today);
  }

  // Nouvelle méthode : Récupérer les ventes du mois
  Future<List<Sale>> getSalesThisMonth() async {
    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);
    final endOfMonth = DateTime(now.year, now.month + 1, 0); // Dernier jour du mois
    final db = await _dbService.database;
    final List<Map<String, dynamic>> saleMaps = await db.query(
      'sales',
      where: 'saleDate >= ? AND saleDate <= ?',
      whereArgs: [startOfMonth.millisecondsSinceEpoch, endOfMonth.millisecondsSinceEpoch],
      orderBy: 'saleDate DESC',
    );

    final List<Sale> sales = [];
    for (final saleMap in saleMaps) {
      final List<Map<String, dynamic>> itemMaps = await db.query(
        'sale_items',
        where: 'saleId = ?',
        whereArgs: [saleMap['id']],
      );
      final items = itemMaps.map((map) => SaleItem.fromMap(map)).toList();
      sales.add(Sale.fromMap(saleMap, items));
    }
    return sales;
  }

  // Nouvelle méthode : Calculer le chiffre d'affaires d'aujourd'hui
  Future<double> getTodayRevenue() async {
    final sales = await getSalesToday();
    double total = 0.0;
    for (final sale in sales) {
      total += sale.total;
    }
    return total;
  }

  // Nouvelle méthode : Calculer le chiffre d'affaires du mois
  Future<double> getMonthlyRevenue() async {
    final sales = await getSalesThisMonth();
    double total = 0.0;
    for (final sale in sales) {
      total += sale.total;
    }
    return total;
  }

  // Nouvelle méthode : Compter le nombre de ventes d'aujourd'hui
  Future<int> getTodaySalesCount() async {
    final sales = await getSalesToday();
    return sales.length;
  }
}