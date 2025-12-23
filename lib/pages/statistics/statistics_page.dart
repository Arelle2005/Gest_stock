// lib/pages/statistics/statistics_page.dart
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart'; // Importez fl_chart
import '../../models/chart_data.dart'; // Assurez-vous que le chemin est correct
import '../../services/database_service.dart';

class StatisticsPage extends StatefulWidget {
  const StatisticsPage({super.key});

  @override
  State<StatisticsPage> createState() => _StatisticsPageState();
}

class _StatisticsPageState extends State<StatisticsPage> {
  final DatabaseService _dbService = DatabaseService();
  List<ProductSalesData> _topSellingProducts = [];
  List<ProductSalesData> _leastSellingProducts = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadChartData();
  }

  Future<void> _loadChartData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final rawData = await _dbService.getAggregatedSalesData(); // Récupérer toutes les données
      final allProductsData = rawData.map((map) => ProductSalesData(
        productName: map['productName'] as String,
        quantitySold: map['totalQuantity'] as int,
        revenue: map['totalRevenue'] as double,
      )).toList();

      // Trier pour obtenir les plus/moins vendus
      allProductsData.sort((a, b) => b.quantitySold.compareTo(a.quantitySold));
      _topSellingProducts = allProductsData.take(10).toList(); // Les 10 premiers

      allProductsData.sort((a, b) => a.quantitySold.compareTo(b.quantitySold));
      _leastSellingProducts = allProductsData.take(10).toList(); // Les 10 premiers (les moins)

    } catch (e) {
      print('❌ Erreur lors du chargement des données de statistiques: $e');
      // Gérer l'erreur (afficher un message, réinitialiser les listes, etc.)
      _topSellingProducts = [];
      _leastSellingProducts = [];
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Statistiques',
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
          : SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Produits les plus vendus',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 16),
            _buildBarChart(_topSellingProducts),
            const SizedBox(height: 30),
            const Text(
              'Produits les moins vendus',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 16),
            _buildBarChart(_leastSellingProducts),
          ],
        ),
      ),
    );
  }

  Widget _buildBarChart(List<ProductSalesData> data) {
    if (data.isEmpty) {
      return const Center(child: Text('Aucune donnée à afficher'));
    }

    // Préparer les données pour fl_chart
    List<BarChartGroupData> chartBars = [];
    List<String> xAxisLabels = [];
    int index = 0;

    for (final item in data) {
      xAxisLabels.add(item.productName);
      chartBars.add(
        BarChartGroupData(
          x: index, // Position sur l'axe X (0, 1, 2, ...)
          barRods: [
            BarChartRodData(
              toY: item.quantitySold.toDouble(), // Hauteur de la barre
              color: Colors.blue, // Couleur des barres
              width: 10, // Largeur de la barre
              borderRadius: BorderRadius.zero, // Bord droit
              borderSide: const BorderSide(color: Colors.white, width: 0), // Bordure
            ),
          ],
        ),
      );
      index++;
    }

    // Fonction pour générer les labels de l'axe X
    SideTitles getXAxisTitles() {
      return SideTitles(
        showTitles: true,
        // Utilisez getTitlesWidget pour personnaliser chaque label
        getTitlesWidget: (value, meta) {
          int index = value.toInt();
          if (index >= 0 && index < xAxisLabels.length) {
            return RotatedBox( // Widget pour rotation
              quarterTurns: 3, // Tourne de 270 degrés (vers la gauche), équivalent à 90 degrés vers la droite par rapport à l'horizontale
              child: Text(
                xAxisLabels[index],
                style: const TextStyle(fontSize: 10, color: Colors.black87),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            );
          }
          return const Text(''); // Retourne un Text vide si l'index est hors limites
        },
        reservedSize: 60, // Espace réservé pour les labels tournés
      );
    }

    // Fonction pour générer les labels de l'axe Y
    SideTitles getYAxisTitles() {
      return SideTitles(
        showTitles: true,
        reservedSize: 40, // Espace réservé pour les labels Y
        interval: 1, // Intervalle entre les ticks Y (optionnel, ajustez si nécessaire)
      );
    }


    return SizedBox(
      height: 300 + (xAxisLabels.length * 10), // Ajustez la hauteur en fonction du nombre d'éléments et de la rotation
      child: BarChart(
        BarChartData(
          // Titres des axes - CORRECTION : Enveloppez SideTitles dans AxisTitles
          titlesData: FlTitlesData(
            show: true,
            bottomTitles: AxisTitles( // Enveloppe dans AxisTitles
              sideTitles: getXAxisTitles(), // Passe SideTitles ici
            ),
            leftTitles: AxisTitles( // Enveloppe dans AxisTitles
              sideTitles: getYAxisTitles(), // Passe SideTitles ici
            ),
            topTitles: const AxisTitles( // Désactive les titres en haut
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles( // Désactive les titres à droite
              sideTitles: SideTitles(showTitles: false),
            ),
          ),
          // Grilles
          gridData: const FlGridData(
            show: true,
            drawVerticalLine: false, // Masquer les lignes verticales
          ),
          // Barres
          barGroups: chartBars,
          // Espacement entre les groupes de barres (si plusieurs séries)
          alignment: BarChartAlignment.spaceAround,
          // Bornes Y
          maxY: data.isNotEmpty ? data.map((e) => e.quantitySold).reduce((a, b) => a > b ? a : b).toDouble() * 1.2 : 10, // Ajuster le maxY pour un peu d'espace en haut
        ),
      ),
    );
  }
}