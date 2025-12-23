// lib/pages/products/products_page.dart
import 'package:flutter/material.dart';
import '../../models/product.dart';
import '../../services/product_service.dart';

class ProductsPage extends StatefulWidget {
  const ProductsPage({super.key});

  @override
  State<ProductsPage> createState() => _ProductsPageState();
}

class _ProductsPageState extends State<ProductsPage> {
  final ProductService _productService = ProductService();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _quantityController = TextEditingController();
  final TextEditingController _categoryController = TextEditingController();

  List<Product> _products = [];
  List<Product> _filteredProducts = [];
  bool _isLoading = true;
  bool _showAddForm = false;
  bool _addingExistingProduct = false;
  String _searchQuery = '';
  String _selectedCategory = 'Tous';
  Product? _selectedExistingProduct;

  // Map pour suivre les modifications de quantité temporaires par ID de produit
  final Map<String, int> _tempQuantities = {};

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
      // Réinitialiser les quantités temporaires après le chargement
      _tempQuantities.clear();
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

  Future<void> _addProduct() async {
    if (_nameController.text.isEmpty ||
        _priceController.text.isEmpty ||
        _quantityController.text.isEmpty) {
      _showError('Veuillez remplir les champs obligatoires');
      return;
    }

    final price = double.tryParse(_priceController.text);
    final quantity = int.tryParse(_quantityController.text);

    if (price == null || quantity == null) {
      _showError('Prix et quantité doivent être des nombres valides');
      return;
    }

    // Vérifier si le produit existe déjà
    final existingProduct = _products.firstWhere(
          (p) => p.name.toLowerCase() == _nameController.text.toLowerCase(),
      orElse: () => Product(id: '', name: '', price: 0, quantity: 0, createdAt: DateTime.now()),
    );

    if (existingProduct.id.isNotEmpty) {
      setState(() {
        _addingExistingProduct = true;
        _selectedExistingProduct = existingProduct;
        _quantityController.text = '1';
        _nameController.clear();
        _priceController.clear();
        _categoryController.clear();
      });
      _showSelectExistingProductDialog(existingProduct);
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final success = await _productService.addProduct(
        _nameController.text,
        price,
        quantity,
        category: _categoryController.text.isEmpty ? null : _categoryController.text,
      );

      setState(() {
        _isLoading = false;
      });

      if (success) {
        _showSuccess('Produit ajouté avec succès');
        _clearForm();
        _loadProducts();
        setState(() {
          _showAddForm = false;
        });
      } else {
        _showError('Erreur lors de l\'ajout du produit');
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _showError('Erreur: $e');
    }
  }

  void _showSelectExistingProductDialog(Product product) {
    int quantityToAdd = 1;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Produit existant'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Le produit "${product.name}" existe déjà.',
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 16),
            Text('Souhaitez-vous incrémenter sa quantité ?'),
            const SizedBox(height: 16),
            Row(
              children: [
                IconButton(
                  onPressed: () {
                    if (quantityToAdd > 1) {
                      setState(() {
                        quantityToAdd--;
                      });
                    }
                  },
                  icon: const Icon(Icons.remove),
                ),
                Text('$quantityToAdd'),
                IconButton(
                  onPressed: () {
                    setState(() {
                      quantityToAdd++;
                    });
                  },
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Quantité actuelle: ${product.quantity}',
              style: const TextStyle(fontStyle: FontStyle.italic),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              setState(() {
                _addingExistingProduct = false;
                _selectedExistingProduct = null;
                _clearForm();
              });
            },
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await _confirmIncrementQuantity(product, quantityToAdd);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
            child: const Text('Incrémenter'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmIncrementQuantity(Product product, int quantityToAdd) async {
    setState(() {
      _isLoading = true;
    });

    try {
      final newQuantity = product.quantity + quantityToAdd;
      final updatedProduct = product.copyWith(quantity: newQuantity);
      final success = await _productService.updateProduct(updatedProduct);

      setState(() {
        _isLoading = false;
      });

      if (success) {
        _showSuccess('Quantité du produit "${product.name}" mise à jour avec succès');
        _loadProducts();
        setState(() {
          _addingExistingProduct = false;
          _selectedExistingProduct = null;
          _showAddForm = false;
        });
      } else {
        _showError('Erreur lors de la mise à jour du produit');
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _showError('Erreur: $e');
    }
  }

  Future<void> _deleteProduct(String productId, String productName) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmer la suppression'),
        content: Text('Supprimer le produit "$productName"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      setState(() {
        _isLoading = true;
      });

      try {
        final success = await _productService.deleteProduct(productId);

        setState(() {
          _isLoading = false;
        });

        if (success) {
          _showSuccess('Produit supprimé avec succès');
          _loadProducts();
        } else {
          _showError('Erreur lors de la suppression');
        }
      } catch (e) {
        setState(() {
          _isLoading = false;
        });
        _showError('Erreur: $e');
      }
    }
  }

  // Méthode pour mettre à jour la quantité temporaire
  void _updateTempQuantity(String productId, int delta) {
    setState(() {
      final currentValue = _tempQuantities[productId] ?? 0;
      final newDelta = currentValue + delta;
      // Empêche la quantité de descendre en dessous de 1
      if (newDelta >= -(_products.firstWhere((p) => p.id == productId, orElse: () => Product(id: '', name: '', price: 0, quantity: 1, createdAt: DateTime.now())).quantity + 1)) {
        _tempQuantities[productId] = newDelta;
      }
    });
  }

  // Méthode pour enregistrer la quantité mise à jour
  Future<void> _saveUpdatedQuantity(String productId, String productName) async {
    final delta = _tempQuantities[productId] ?? 0;
    if (delta == 0) {
      _showError('Aucune modification à enregistrer pour "$productName".');
      return;
    }

    final product = _products.firstWhere((p) => p.id == productId);
    final newQuantity = product.quantity + delta;

    // Vérifie que la nouvelle quantité n'est pas inférieure à 1
    if (newQuantity < 1) {
      _showError('La quantité ne peut pas être inférieure à 1 pour "$productName".');
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final updatedProduct = product.copyWith(quantity: newQuantity);
      final success = await _productService.updateProduct(updatedProduct);

      setState(() {
        _isLoading = false;
      });

      if (success) {
        _showSuccess('Quantité du produit "$productName" mise à jour avec succès');
        _tempQuantities.remove(productId); // Réinitialiser la quantité temporaire
        _loadProducts(); // Recharger pour avoir la vraie quantité
      } else {
        _showError('Erreur lors de la mise à jour du produit "$productName"');
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _showError('Erreur: $e');
    }
  }

  void _clearForm() {
    _nameController.clear();
    _priceController.clear();
    _quantityController.clear();
    _categoryController.clear();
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

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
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
          'Gestion des Produits',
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
      body: LayoutBuilder(
        builder: (context, constraints) {
          // Détermine si on est en mode paysage ou sur un écran large (ordinateur)
          final isLandscapeOrWide = constraints.maxWidth > 600; // Ajustez le seuil si nécessaire

          return CustomScrollView(
            slivers: [
              // Sliver pour la recherche, filtres, bouton et formulaire
              SliverToBoxAdapter(
                child: Column(
                  children: [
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

                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: ElevatedButton.icon(
                        onPressed: () {
                          setState(() {
                            _showAddForm = !_showAddForm;
                            if (!_showAddForm) _clearForm();
                          });
                        },
                        icon: Icon(_showAddForm ? Icons.close : Icons.add),
                        label: Text(_showAddForm ? 'Annuler' : 'Ajouter un produit'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF667eea),
                          foregroundColor: Colors.white,
                          minimumSize: const Size(double.infinity, 50),
                        ),
                      ),
                    ),

                    if (_showAddForm && !_addingExistingProduct) _buildAddForm(),

                    if (_addingExistingProduct && _selectedExistingProduct != null)
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Card(
                          color: Colors.orange[50],
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              children: [
                                const Icon(Icons.warning_amber_rounded, color: Colors.orange),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Incrémenter la quantité de "${_selectedExistingProduct!.name}" ?',
                                    style: const TextStyle(fontWeight: FontWeight.w500),
                                  ),
                                ),
                                ElevatedButton.icon(
                                  onPressed: () {
                                    _showSelectExistingProductDialog(_selectedExistingProduct!);
                                  },
                                  icon: const Icon(Icons.edit),
                                  label: const Text('Modifier'),
                                  style: ElevatedButton.styleFrom(backgroundColor: Colors.orange[300]),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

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
                  ],
                ),
              ),
              // Sliver pour la liste des produits
              SliverToBoxAdapter(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  // Utilise GridView si en mode paysage ou large, sinon ListView
                  child: isLandscapeOrWide
                      ? GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(), // Désactive le scroll de la GridView, le CustomScrollView gère le scroll global
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2, // 2 colonnes en mode paysage/large
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      childAspectRatio: 1.2, // Ajustez le ratio si nécessaire
                    ),
                    itemCount: _filteredProducts.length,
                    itemBuilder: (context, index) {
                      final product = _filteredProducts[index];
                      return _buildProductCard(product, isGrid: true); // Indique que c'est dans une grille
                    },
                  )
                      : ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(), // Désactive le scroll de la ListView
                    itemCount: _filteredProducts.length,
                    itemBuilder: (context, index) {
                      final product = _filteredProducts[index];
                      return _buildProductCard(product, isGrid: false); // Indique que c'est dans une liste
                    },
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildAddForm() {
    return Container(
      margin: const EdgeInsets.all(16),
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
        children: [
          TextFormField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: 'Nom du produit *',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.shopping_bag),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _priceController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Prix *',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.attach_money),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: TextFormField(
                  controller: _quantityController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Quantité *',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.inventory_2),
                  ),
                  // --- Correction ici ---
                  // Empêcher la quantité d'être inférieure à 1 dans le champ texte
                  onChanged: (value) {
                    final parsedValue = int.tryParse(value);
                    if (parsedValue != null && parsedValue < 1) {
                      // Si la valeur tapée est inférieure à 1, la ramener à 1
                      _quantityController.text = '1';
                      _quantityController.selection = TextSelection.fromPosition(
                        TextPosition(offset: _quantityController.text.length),
                      );
                    }
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _categoryController,
            decoration: const InputDecoration(
              labelText: 'Catégorie',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.category),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _addProduct,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
              ),
              child: _isLoading
                  ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation<Color>(Colors.white)),
              )
                  : const Text('Ajouter le produit'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductCard(Product product, {required bool isGrid}) {
    final isLowStock = product.quantity <= 5;
    final tempDelta = _tempQuantities[product.id] ?? 0;
    final finalQuantity = product.quantity + tempDelta;
    final hasTempChange = tempDelta != 0;

    // Conteneur principal avec ombre et coins arrondis
    return Container(
      // Marges adaptées selon le mode (grid ou list)
      margin: isGrid
          ? const EdgeInsets.all(8) // Marge sur tous les côtés en mode grille
          : const EdgeInsets.only(bottom: 8), // Marge que en bas en mode liste
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.08),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Avatar (icône du produit)
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: isLowStock ? Colors.orange[100] : Colors.green[100],
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.shopping_bag,
                    color: isLowStock ? Colors.orange : Colors.green,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),

                // Contenu principal (nom, prix, etc.)
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        product.name,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: isLowStock ? Colors.orange[800] : Colors.black87,
                          fontSize: 16,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Row(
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
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: isLowStock ? Colors.orange[50] : Colors.grey[100],
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'Stock: $finalQuantity${hasTempChange ? ' (${product.quantity} + $tempDelta)' : ''}',
                              style: TextStyle(
                                fontSize: 12,
                                color: isLowStock ? Colors.orange[700] : Colors.grey[600],
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (product.category != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Catégorie: ${product.category!}',
                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                      if (isLowStock) ...[
                        const SizedBox(height: 4),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.warning_amber_rounded, color: Colors.orange[700], size: 14),
                            const SizedBox(width: 4),
                            Flexible(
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

                // Bouton de suppression
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () => _deleteProduct(product.id, product.name),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                ),
              ],
            ),

            // Section de mise à jour de la quantité
            const SizedBox(height: 8),
            Row(
              children: [
                // Bouton -
                IconButton(
                  onPressed: () => _updateTempQuantity(product.id, -1), // Appelle la méthode corrigée
                  icon: const Icon(Icons.remove, color: Colors.red),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                ),
                // Affichage de la quantité temporaire
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    (tempDelta != 0 ? '$finalQuantity (${tempDelta > 0 ? '+' : ''}$tempDelta)' : '${product.quantity}'),
                    style: TextStyle(
                      fontWeight: hasTempChange ? FontWeight.bold : FontWeight.normal,
                      color: hasTempChange ? Colors.blue : Colors.black87,
                    ),
                  ),
                ),
                // Bouton +
                IconButton(
                  onPressed: () => _updateTempQuantity(product.id, 1), // Appelle la méthode corrigée
                  icon: const Icon(Icons.add, color: Colors.blue),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                ),
                const Spacer(), // Pousse le bouton de validation à droite
                // Bouton Valider
                if (hasTempChange)
                  ElevatedButton(
                    onPressed: () => _saveUpdatedQuantity(product.id, product.name), // Appelle la méthode corrigée
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      visualDensity: VisualDensity.compact, // Rend le bouton plus compact
                    ),
                    child: const Text('✓', style: TextStyle(fontSize: 12)),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}