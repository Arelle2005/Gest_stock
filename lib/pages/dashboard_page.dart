// lib/pages/dashboard_page.dart
import 'package:flutter/material.dart';
import '../models/user.dart';
import 'sellers_page.dart';
import 'products_page.dart';
import 'sales/new_sale_page.dart'; // Importez la page de nouvelle vente
import 'products/view_products_page.dart'; // Importez la nouvelle page de consultation
import '../services/product_service.dart';
import '../services/sale_service.dart';
import 'reports/reports_page.dart'; // Importez la nouvelle page de rapports
import 'statistics/statistics_page.dart'; // Importez la nouvelle page de statistiques

class DashboardPage extends StatefulWidget {
  final User user;

  const DashboardPage({super.key, required this.user});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final ProductService _productService = ProductService();
  final SaleService _saleService = SaleService();

  int _lowStockCount = 0;
  List<String> _lowStockMessages = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Récupérer les données
      final products = await _productService.getProducts();
      final todaySalesCount = await _saleService.getTodaySalesCount();
      final lowStockProducts = await _productService.getLowStockProducts();
      final todayRevenue = await _saleService.getTodayRevenue();

      // Mettre à jour l'état
      setState(() {
        _lowStockCount = lowStockProducts.length;
        _lowStockMessages = lowStockProducts.map((p) => "Le stock de ${p.name} est faible (${p.quantity} restant).").toList();
        _isLoading = false;
      });

    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      print('❌ Erreur chargement dashboard: $e');
      // Gérer l'erreur si nécessaire
    }
  }

  void _resetLowStockNotifications() {
    setState(() {
      _lowStockCount = 0; // Remettre le compteur à zéro
      _lowStockMessages.clear(); // Effacer les messages
    });
  }

  void _showLowStockNotifications() {
    if (_lowStockMessages.isNotEmpty) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Alertes de stock faible'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: _lowStockMessages.map((msg) => Text(msg)).toList(),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _resetLowStockNotifications(); // Remettre à zéro quand on ferme
              },
              child: const Text('OK'),
            ),
          ],
        ),
      );
    } else {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Aucune alerte'),
          content: const Text('Aucun produit n\'a un stock faible actuellement.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Fermer'),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isAdmin = widget.user.role == 'admin';

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Text(
          'Tableau de bord',
          style: TextStyle(
            color: Colors.grey[800],
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          // Icône de notification de stock faible
          Stack(
            children: [
              IconButton(
                icon: Icon(Icons.notifications_outlined, color: Colors.grey[600]),
                onPressed: _showLowStockNotifications,
              ),
              if (_lowStockCount > 0)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 14,
                      minHeight: 14,
                    ),
                    child: Text(
                      '$_lowStockCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
          IconButton(
            icon: Icon(Icons.logout, color: Colors.grey[600]),
            onPressed: () {
              Navigator.pushReplacementNamed(context, '/');
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // En-tête de bienvenue
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF667eea), Color(0xFF764ba2)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.blue.withOpacity(0.3),
                    blurRadius: 15,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Bonjour, ${widget.user.fullName ?? widget.user.username} !',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isAdmin ? 'Administrateur système' : 'Vendeur',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.white.withOpacity(0.9),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 30),

            // Cartes de statistiques
            Text(
              'Aperçu rapide',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: Colors.grey[800],
              ),
            ),
            const SizedBox(height: 16),

            FutureBuilder(
              future: Future.wait([
                _productService.getProducts(),
                _saleService.getTodaySalesCount(),
                _productService.getLowStockCount(),
                _saleService.getTodayRevenue(),
              ]),
              builder: (context, AsyncSnapshot<List<Object>> snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.hasError) {
                  print('Erreur FutureBuilder dashboard: ${snapshot.error}');
                  return const Center(child: Text('Erreur de chargement'));
                }

                final data = snapshot.data!;
                final productsCount = (data[0] as List).length;
                final todaySalesCount = data[1] as int;
                final lowStockCount = data[2] as int;
                final todayRevenue = data[3] as double;

                return GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 2,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  children: [
                    _buildStatCard(
                      'Produits',
                      productsCount.toString(), // Valeur réelle
                      Icons.inventory_2,
                      Colors.blue,
                    ),
                    _buildStatCard(
                      'Ventes aujourd\'hui',
                      todaySalesCount.toString(), // Valeur réelle
                      Icons.shopping_cart,
                      Colors.green,
                    ),
                    _buildStatCard(
                      'Stock faible',
                      lowStockCount.toString(), // Valeur réelle
                      Icons.warning,
                      Colors.orange,
                    ),
                    _buildStatCard(
                      'Chiffre d\'affaires (Auj.)',
                      '${todayRevenue.toStringAsFixed(0)} FCFA', // Valeur réelle
                      Icons.attach_money,
                      Colors.purple,
                    ),
                  ],
                );
              },
            ),

            const SizedBox(height: 30),

            // Actions rapides
            Text(
              'Actions rapides',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: Colors.grey[800],
              ),
            ),
            const SizedBox(height: 16),

            // ✅ ADMIN SEULEMENT - Gestion vendeurs
            if (isAdmin) ...[
              _buildActionCard(
                'Gérer les vendeurs',
                Icons.people_outline,
                Colors.blue,
                    () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const SellersPage()),
                  );
                },
              ),
              const SizedBox(height: 12),
            ],

            // ✅ ADMIN SEULEMENT - Gestion produits
            if (isAdmin) ...[
              _buildActionCard(
                'Gérer les produits',
                Icons.inventory_2_outlined,
                Colors.green,
                    () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const ProductsPage()),
                  );
                },
              ),
              const SizedBox(height: 12),
            ],

            // ✅ TOUT LE MONDE - Ventes - Mise à jour ici
            _buildActionCard(
              'Nouvelle vente',
              Icons.point_of_sale,
              Colors.orange,
                  () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => NewSalePage(user: widget.user)),
                );
              },
            ),
            const SizedBox(height: 12),

            // ✅ TOUT LE MONDE - Voir produits (consultation seulement pour vendeurs)
            _buildActionCard(
              isAdmin ? 'Voir les produits' : 'Consulter les produits',
              Icons.inventory_2,
              Colors.teal,
                  () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const ViewProductsPage()),
                );
              },
            ),
            const SizedBox(height: 12),

            // ✅ TOUT LE MONDE - Rapports
            _buildActionCard(
              'Rapports de ventes',
              Icons.bar_chart,
              Colors.purple,
                  () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const ReportsPage()),
                );
              },
            ),
            const SizedBox(height: 12),

            // ✅ TOUT LE MONDE - Statistiques
            _buildActionCard(
              'Statistiques',
              Icons.analytics, // Icône pour les statistiques
              Colors.orange,   // Couleur pour les statistiques
                  () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const StatisticsPage()),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showComingSoon(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Fonctionnalité bientôt disponible !'),
        backgroundColor: Colors.blue,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.grey[800],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionCard(String title, IconData icon, Color color, VoidCallback onTap) {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: color),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.w500,
            color: Colors.grey[800],
          ),
        ),
        trailing: Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey[400]),
        onTap: onTap,
      ),
    );
  }
}