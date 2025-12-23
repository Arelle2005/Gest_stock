// lib/pages/reports/reports_page.dart
import 'dart:typed_data'; // Ajout de l'import pour Uint8List
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:pdf/widgets.dart' as pw; // Import pdf widgets
import 'package:pdf/pdf.dart'; // Ajout de l'import pour PdfPageFormat
import '../../services/sale_service.dart';
import '../../models/sale.dart';

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  final SaleService _saleService = SaleService();
  bool _isLoading = false;

  Future<void> _generateAndShowReport(bool isDaily) async {
    setState(() {
      _isLoading = true;
    });

    try {
      List<Sale> sales;
      String title;

      if (isDaily) {
        sales = await _saleService.getSalesToday();
        title = 'Rapport de Ventes Journalier';
      } else {
        sales = await _saleService.getSalesThisMonth();
        title = 'Rapport de Ventes Mensuel';
      }

      print('DEBUG: Nombre de ventes récupérées pour $title: ${sales.length}'); // Message de débogage

      if (sales.isEmpty) {
        print('DEBUG: Aucune vente trouvée pour la période sélectionnée.'); // Message de débogage
        _showMessage('Aucune vente trouvée pour la période sélectionnée.');
        return;
      }

      // Afficher les détails des ventes récupérées
      for (int i = 0; i < sales.length; i++) {
        print('DEBUG: Vente ${i+1} - ID: ${sales[i].id}, Items: ${sales[i].items.length}');
        for (int j = 0; j < sales[i].items.length; j++) {
          print('  - Item ${j+1}: ${sales[i].items[j].productName}, Qté: ${sales[i].items[j].quantity}, Prix: ${sales[i].items[j].price}');
        }
      }

      final pdf = await _generatePdf(sales, title);

      // Afficher la taille du PDF pour vérifier qu'il est généré
      print('DEBUG: Taille du PDF généré: ${pdf.lengthInBytes} octets');

      // Afficher l'aperçu du PDF
      await Printing.layoutPdf(
        onLayout: (PdfPageFormat format) async => pdf,
      );

    } catch (e) {
      print('❌ Erreur lors de la génération du rapport: $e');
      _showMessage('Erreur lors de la génération du rapport: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<Uint8List> _generatePdf(List<Sale> sales, String title) async {
    final pdf = pw.Document();

    // Structure pour accumuler les totaux par produit
    final Map<String, Map<String, dynamic>> aggregatedItems = {};

    for (final sale in sales) {
      for (final item in sale.items) {
        final productId = item.productId;
        print('DEBUG: Traitement item - ID: $productId, Nom: ${item.productName}, Qté: ${item.quantity}, Prix: ${item.price}'); // Message de débogage
        if (aggregatedItems.containsKey(productId)) {
          // Si le produit existe déjà, on additionne les quantités et les totaux
          aggregatedItems[productId]!['quantity'] += item.quantity;
          aggregatedItems[productId]!['totalPrice'] += (item.price * item.quantity);
        } else {
          // Sinon, on crée une nouvelle entrée pour ce produit
          aggregatedItems[productId] = {
            'name': item.productName,
            'unitPrice': item.price,
            'quantity': item.quantity,
            'totalPrice': item.price * item.quantity,
          };
        }
      }
    }

    print('DEBUG: Map agrégée finale: $aggregatedItems'); // Message de débogage

    // Calcul du total global
    double totalGlobal = aggregatedItems.values.fold(0.0, (sum, item) => sum + item['totalPrice']);
    print('DEBUG: Total global calculé: $totalGlobal'); // Message de débogage

    pdf.addPage(
      pw.Page(
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                title,
                style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
              ),
              pw.SizedBox(height: 20),
              pw.Text(
                'Date: ${DateTime.now().toString().split(' ')[0]}', // Format YYYY-MM-DD
                style: pw.TextStyle(fontSize: 12),
              ),
              pw.SizedBox(height: 20),
              // En-tête du tableau
              pw.Row(
                children: [
                  pw.Expanded(flex: 3, child: pw.Text('Produit', style: pw.TextStyle(fontWeight: pw.FontWeight.bold))),
                  pw.Expanded(flex: 1, child: pw.Text('Qté', style: pw.TextStyle(fontWeight: pw.FontWeight.bold))),
                  pw.Expanded(flex: 2, child: pw.Text('Prix U (FCFA)', style: pw.TextStyle(fontWeight: pw.FontWeight.bold))),
                  pw.Expanded(flex: 2, child: pw.Text('Total (FCFA)', style: pw.TextStyle(fontWeight: pw.FontWeight.bold))),
                ],
              ),
              pw.Divider(),
              // Corps du tableau - Affichage des produits agrégés
              if (aggregatedItems.isNotEmpty) // Vérifie si la map n'est pas vide
                pw.ListView.builder( // CHANGEMENT ICI: Remplacé pw.Expanded par pw.ListView.builder
                  itemCount: aggregatedItems.length,
                  itemBuilder: (context, index) {
                    final itemEntry = aggregatedItems.entries.elementAt(index);
                    final itemData = itemEntry.value;
                    return pw.Row(
                      children: [
                        pw.Expanded(flex: 3, child: pw.Text(itemData['name'])),
                        pw.Expanded(flex: 1, child: pw.Text(itemData['quantity'].toString(), textAlign: pw.TextAlign.center)),
                        pw.Expanded(flex: 2, child: pw.Text(itemData['unitPrice'].toStringAsFixed(0), textAlign: pw.TextAlign.center)),
                        pw.Expanded(flex: 2, child: pw.Text(itemData['totalPrice'].toStringAsFixed(0), textAlign: pw.TextAlign.right)),
                      ],
                    );
                  },
                )
              else
                pw.Text('Aucun produit vendu trouvé.'), // Message si la map est vide
              pw.SizedBox(height: 20),
              // Total global
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.end,
                children: [
                  pw.Text(
                    'TOTAL GLOBAL: ',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                  pw.Text(
                    totalGlobal.toStringAsFixed(0) + ' FCFA',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );

    return await pdf.save();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.blue,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Génération de Rapports',
          style: TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.w600,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'Sélectionnez le type de rapport à générer :',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 40),
            ElevatedButton.icon(
              onPressed: () => _generateAndShowReport(true), // Rapport journalier
              icon: const Icon(Icons.today),
              label: const Text('Rapport Journalier'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 60),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () => _generateAndShowReport(false), // Rapport mensuel
              icon: const Icon(Icons.calendar_month),
              label: const Text('Rapport Mensuel'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 60),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}