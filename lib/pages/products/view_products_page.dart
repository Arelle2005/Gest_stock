// lib/pages/products/view_products_page.dart
import 'package:flutter/material.dart';
import '../../models/product.dart';
import '../../services/product_service.dart';

class ViewProductsPage extends StatefulWidget {
  const ViewProductsPage({super.key});

  @override
  State<ViewProductsPage> createState() => _ViewProductsPageState();
}

class _ViewProductsPageState extends State<ViewProductsPage> {
  final ProductService _productService = ProductService();
  List<Product> _products = [];
  List<Product> _filteredProducts = [];
  bool _isLoading = true;
  String _searchQuery = '';
  String _selectedCategory = 'Tous';

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final products = await _productService.getProducts();
      setState(() {
        _products = products;
        _filteredProducts = products;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _showError('Erreur lors du chargement: $e');
    }
  }

  void _filterProducts() {
    setState(() {
      _filteredProducts = _products.where((product) {
        final matchesSearch = product.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
            (product.category?.toLowerCase().contains(_searchQuery.toLowerCase()) ?? false);

        final matchesCategory = _selectedCategory == 'Tous' ||
            product.category == _selectedCategory;

        return matchesSearch && matchesCategory;
      }).toList();
    });
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  List<String> get _categories {
    final categories = _products.map((p) => p.category).whereType<String>().toSet().toList();
    categories.sort();
    return ['Tous', ...categories];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Consultation Produits',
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
          : Column(
        children: [
          // Barre de recherche et filtres
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                TextField(
                  decoration: InputDecoration(
                    hintText: 'Rechercher un produit...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value;
                    });
                    _filterProducts();
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _selectedCategory,
                  items: _categories.map((category) {
                    return DropdownMenuItem(
                      value: category,
                      child: Text(category),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedCategory = value!;
                    });
                    _filterProducts();
                  },
                  decoration: InputDecoration(
                    labelText: 'Catégorie',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // En-tête liste
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Produits (${_filteredProducts.length})',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (_filteredProducts.isNotEmpty)
                  Text(
                    'Stock total: ${_filteredProducts.fold(0, (sum, product) => sum + product.quantity)}',
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontWeight: FontWeight.w500,
                    ),
                  ),
              ],
            ),
          ),

          // Liste des produits (en lecture seule)
          Expanded(
            child: _filteredProducts.isEmpty
                ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.inventory_2_outlined, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    'Aucun produit trouvé',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            )
                : ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _filteredProducts.length,
              itemBuilder: (context, index) {
                final product = _filteredProducts[index];
                return _buildProductCard(product);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductCard(Product product) {
    final isLowStock = product.quantity <= 5;

    // Conteneur principal avec ombre et coins arrondis (similaire à la version mise à jour de ProductsPage)
    return Container(
      margin: const EdgeInsets.only(bottom: 8), // Réduit l'espacement vertical entre les éléments
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12), // Coins plus arrondis pour un look moderne
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.08), // Légère ombre pour le style
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), // Réduit le padding interne
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start, // Alignement en haut
          children: [
            // Avatar (icône du produit)
            Container(
              width: 40, // Largeur fixe
              height: 40, // Hauteur fixe
              decoration: BoxDecoration(
                color: isLowStock ? Colors.orange[100] : Colors.green[100],
                shape: BoxShape.circle, // Assure la forme circulaire
              ),
              child: Icon(
                Icons.shopping_bag,
                color: isLowStock ? Colors.orange : Colors.green,
                size: 20, // Taille de l'icône
              ),
            ),
            const SizedBox(width: 12),

            // Contenu principal (nom, prix, etc.) - Utilise Expanded pour s'adapter
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min, // Important: évite l'expansion verticale inutile
                children: [
                  Text(
                    product.name,
                    style: TextStyle(
                      fontWeight: FontWeight.w600, // Plus gras pour le nom
                      color: isLowStock ? Colors.orange[800] : Colors.black87,
                      fontSize: 16, // Taille de police ajustée
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row( // Ligne pour prix et stock
                    children: [
                      Text(
                        '${product.price} FCFA',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: Colors.grey,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container( // Conteneur pour le stock
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: isLowStock ? Colors.orange[50] : Colors.grey[100],
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Stock: ${product.quantity}',
                          style: TextStyle(
                            fontSize: 12,
                            color: isLowStock ? Colors.orange[700] : Colors.grey[600],
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (product.category != null) ...[ // Catégorie si présente
                    const SizedBox(height: 4),
                    Text(
                      'Catégorie: ${product.category!}',
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                  if (isLowStock) ...[ // Avertissement stock faible
                    const SizedBox(height: 4),
                    Row(
                      mainAxisSize: MainAxisSize.min, // Empêche l'expansion horizontale
                      children: [
                        Icon(Icons.warning_amber_rounded, color: Colors.orange[700], size: 14),
                        const SizedBox(width: 4),
                        Flexible( // Rend le texte flexible
                          child: Text(
                            'Stock faible !',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.orange[700],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),

            // Aucun bouton d'action ici, donc juste un espace vide ou une icône d'information
            // Par exemple, une icône d'information cliquable pour plus de détails (optionnel)
            // IconButton(
            //   icon: const Icon(Icons.info_outline, color: Colors.grey),
            //   onPressed: () {
            //     // Afficher les détails du produit dans un dialog ou une nouvelle page
            //   },
            // ),

          ],
        ),
      ),
    );
  }
}