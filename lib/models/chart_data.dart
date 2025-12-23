// lib/models/chart_data.dart
class ProductSalesData {
  final String productName;
  final int quantitySold;
  final double revenue; // Prix total (quantité * prix unitaire)

  ProductSalesData({
    required this.productName,
    required this.quantitySold,
    required this.revenue,
  });
}