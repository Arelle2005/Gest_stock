// lib/services/invoice_service.dart
import 'dart:typed_data';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart'; // Ajout de l'import pour PdfPageFormat
import 'package:printing/printing.dart';
import '../models/sale.dart';
import '../models/user.dart';
import '../services/database_service.dart';

class InvoiceService {
  final DatabaseService _dbService = DatabaseService();

  Future<Uint8List?> generateInvoicePdf(String saleId) async {
    try {
      final sale = await _dbService.getSale(saleId);
      if (sale == null) {
        print('❌ Facture non trouvée pour l\'ID: $saleId');
        return null;
      }

      final user = await _dbService.getUserById(sale.userId);
      if (user == null) {
        print('❌ Utilisateur non trouvé pour l\'ID: ${sale.userId}');
        return null; // Ou continuer sans nom d'utilisateur
      }

      final pdf = pw.Document();

      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4, // Format A4, mais on le rétrécira pour le ticket
          build: (pw.Context context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                // En-tête de la facture
                pw.Center(
                  child: pw.Text(
                    'SUPERMARCHÉ XYZ',
                    style: pw.TextStyle(
                      fontSize: 18,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
                pw.Center(
                  child: pw.Text(
                    '123 Rue du Commerce, Ville',
                    style: pw.TextStyle(fontSize: 10),
                  ),
                ),
                pw.Center(
                  child: pw.Text(
                    'Tél: +243 123 456 789',
                    style: pw.TextStyle(fontSize: 10),
                  ),
                ),
                pw.SizedBox(height: 10),
                pw.Divider(),
                pw.SizedBox(height: 5),

                // Informations de la facture
                pw.Text('Facture #: ${sale.invoiceNumber}'),
                pw.Text('Date: ${_formatDate(sale.saleDate)}'),
                pw.Text('Vendeur: ${user.fullName ?? user.username}'),
                pw.SizedBox(height: 10),

                // Détails des articles
                pw.Expanded(
                  child: pw.ListView.builder(
                    itemCount: sale.items.length,
                    itemBuilder: (context, index) {
                      final item = sale.items[index];
                      return pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Expanded(
                            child: pw.Text(
                              '${item.productName} x${item.quantity}',
                              softWrap: true, // Permet le retour à la ligne si le nom est long
                            ),
                          ),
                          pw.Text(
                            '${(item.price * item.quantity).toStringAsFixed(0)} FCFA',
                          ),
                        ],
                      );
                    },
                  ),
                ),
                pw.SizedBox(height: 10),
                pw.Divider(),
                pw.SizedBox(height: 5),

                // Total
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'TOTAL:',
                      style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      '${sale.total.toStringAsFixed(0)} FCFA',
                      style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 20),

                // Pied de page
                pw.Center(
                  child: pw.Text(
                    'Merci de votre visite !',
                    style: pw.TextStyle(
                      fontStyle: pw.FontStyle.italic,
                    ),
                  ),
                ),
                pw.Center(
                  child: pw.Text(
                    'Avez-vous une carte de fidélité ?',
                    style: pw.TextStyle(fontSize: 8),
                  ),
                ),
              ],
            );
          },
        ),
      );

      return await pdf.save();
    } catch (e) {
      print('❌ Erreur lors de la génération du PDF de la facture: $e');
      return null;
    }
  }

  String _formatDate(DateTime date) {
    // Format JJ/MM/AAAA HH:MM
    return "${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}";
  }
}