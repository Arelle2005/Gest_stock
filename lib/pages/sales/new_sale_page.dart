// lib/pages/sales/new_sale_page.dart
import 'package:flutter/material.dart';
import 'package:printing/printing.dart'; // Importer printing
import 'package:pdf/pdf.dart'; // Ajoutez cette ligne pour PdfPageFormat
import '../../models/product.dart';
import '../../models/sale.dart';
import '../../services/product_service.dart';
import '../../services/sale_service.dart';
import '../../services/invoice_service.dart'; // Importer le nouveau service
import '../../models/user.dart';

class NewSalePage extends StatefulWidget {
  final User user; // L'utilisateur connecté

  const NewSalePage({super.key, required this.user});

  @override
  State<NewSalePage> createState() => _NewSalePageState();
}

class _NewSalePageState extends State<NewSalePage> {
  final ProductService _productService = ProductService();
  final SaleService _saleService = SaleService();
  final InvoiceService _invoiceService = InvoiceService(); // Instance du service
  final TextEditingController _searchController = TextEditingController();

  // Map productId -> quantity pour le panier
  final Map<String, int> _cart = {};
  List<Product> _products = [];
  List<Product> _filteredProducts = [];
  bool _isLoading = true;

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
      _showError('Erreur chargement produits: $e');
    }
  }

  void _filterProducts(String query) {
    setState(() {
      _filteredProducts = _products.where((product) {
        return product.name.toLowerCase().contains(query.toLowerCase());
      }).toList();
    });
  }

  void _addToCart(Product product) {
    if (product.quantity <= 0) {
      _showError('Stock insuffisant pour ${product.name}');
      return;
    }
    // Incrémenter la quantité dans le panier
    _cart[product.id] = (_cart[product.id] ?? 0) + 1;
    if (_cart[product.id]! > product.quantity) {
      _cart[product.id] = product.quantity; // Limiter à la quantité disponible
      _showError('Quantité maximale atteinte pour ${product.name}');
    }
    setState(() {}); // Rafraîchir l'interface
  }

  void _removeFromCart(String productId) {
    final currentQty = _cart[productId] ?? 0;
    if (currentQty > 1) {
      _cart[productId] = currentQty - 1; // Décrémenter
    } else {
      _cart.remove(productId); // Supprimer si quantité <= 1
    }
    setState(() {}); // Rafraîchir l'interface
  }

  // Nouvelle méthode pour annuler un produit du panier
  void _cancelProductFromCart(String productId) {
    _cart.remove(productId); // Supprimer complètement le produit du panier
    setState(() {}); // Rafraîchir l'interface
  }

  void _clearCart() {
    _cart.clear();
    setState(() {});
  }

  double _calculateTotal() {
    double total = 0.0;
    for (final entry in _cart.entries) {
      final product = _products.firstWhere((p) => p.id == entry.key, orElse: () => Product(id: '', name: 'Inconnu', price: 0, quantity: 0, createdAt: DateTime.now()));
      total += product.price * entry.value;
    }
    return total;
  }

  Future<void> _finalizeSale() async {
    if (_cart.isEmpty) {
      _showError('Le panier est vide');
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // Convertir le panier en liste de SaleItem
      final List<SaleItem> saleItems = [];
      for (final entry in _cart.entries) {
        final product = _products.firstWhere((p) => p.id == entry.key);
        saleItems.add(
          SaleItem(
            saleId: '', // L'ID de la vente sera affecté plus tard dans le service
            productId: product.id,
            productName: product.name,
            price: product.price,
            quantity: entry.value,
          ),
        );
      }

      // Enregistrer la vente
      final success = await _saleService.recordSale(widget.user.id, saleItems);

      setState(() {
        _isLoading = false;
      });

      if (success) {
        _showSuccess('Vente enregistrée avec succès');
        _clearCart(); // Vider le panier
        _loadProducts(); // Rafraîchir les stocks

        // Récupérer la vente la plus récente de l'utilisateur pour obtenir son ID
        final userSales = await _saleService.getSalesByUser(widget.user.id);
        if (userSales.isNotEmpty) {
          final latestSale = userSales.first; // getSalesByUser devrait trier par date DESC
          final pdfBytes = await _invoiceService.generateInvoicePdf(latestSale.id);
          if (pdfBytes != null) {
            // Afficher l'aperçu avant impression
            await Printing.layoutPdf(
              onLayout: (PdfPageFormat format) async => pdfBytes,
            );
          } else {
            _showError('Erreur lors de la génération du PDF de la facture.');
          }
        } else {
          _showError('Impossible de retrouver la vente enregistrée.');
        }
      } else {
        _showError('Erreur lors de l\'enregistrement de la vente');
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _showError('Erreur: $e');
    }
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Nouvelle Vente',
          style: TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.w600,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.black87),
            onPressed: _loadProducts,
          ),
        ],
      ),
      body: Column(
        children: [
          // Barre de recherche
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Rechercher un produit...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onChanged: _filterProducts,
            ),
          ),

          // Liste des produits disponibles (haut de l'écran)
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredProducts.isEmpty
                ? const Center(
              child: Text('Aucun produit trouvé'),
            )
                : ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _filteredProducts.length,
              itemBuilder: (context, index) {
                final product = _filteredProducts[index];
                final isInCart = _cart.containsKey(product.id);
                final cartQuantity = _cart[product.id] ?? 0;
                final canAdd = product.quantity > 0 && (!isInCart || cartQuantity < product.quantity);

                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: product.quantity <= 5 ? Colors.orange[100] : Colors.green[100],
                          child: Icon(
                            Icons.shopping_bag,
                            color: product.quantity <= 5 ? Colors.orange : Colors.green,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                product.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w500,
                                  fontSize: 16,
                                ),
                              ),
                              Text(
                                '${product.price} FCFA • Stock: ${product.quantity}',
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 14,
                                ),
                              ),
                              if (product.quantity <= 5)
                                Text(
                                  'Stock faible !',
                                  style: TextStyle(
                                    color: Colors.orange[800],
                                    fontWeight: FontWeight.w500,
                                    fontSize: 12,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        // Affichage de la quantité dans le panier et boutons +/- ou bouton "Ajouter"
                        if (isInCart)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                onPressed: () => _removeFromCart(product.id),
                                icon: const Icon(Icons.remove, size: 18),
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
                              ),
                              Text(
                                '$cartQuantity',
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                              IconButton(
                                onPressed: canAdd ? () => _addToCart(product) : null,
                                icon: const Icon(Icons.add, size: 18),
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
                              ),
                            ],
                          )
                        else
                        // Bouton "Ajouter" à droite si le produit n'est pas dans le panier
                          ElevatedButton(
                            onPressed: canAdd ? () => _addToCart(product) : null,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: canAdd ? Colors.blue : Colors.grey,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            ),
                            child: const Text('Ajouter'),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // Panier en bas de l'écran - Affichage résumé
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(
                top: BorderSide(color: Colors.grey[300]!),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min, // Important pour ne pas prendre toute la hauteur
              children: [
                // En-tête panier
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Panier',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'Articles: ${_cart.values.fold(0, (sum, quantity) => sum + quantity)}',
                      style: const TextStyle(
                        fontSize: 16,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Affichage des articles du panier avec bouton d'annulation
                if (_cart.isNotEmpty)
                  Container(
                    height: 150, // Hauteur fixe pour la zone de résumé du panier
                    child: ListView(
                      children: _cart.entries.map((entry) {
                        final product = _products.firstWhere((p) => p.id == entry.key);
                        return Dismissible( // Widget Dismissible pour l'annulation par glissement
                          key: Key(entry.key), // Clé unique pour l'élément
                          direction: DismissDirection.endToStart, // Glissement de droite à gauche
                          onDismissed: (direction) {
                            _cancelProductFromCart(entry.key); // Appeler la fonction d'annulation
                            _showSuccess('Produit "${product.name}" retiré du panier'); // Afficher un message
                          },
                          confirmDismiss: (direction) async { // Confirmation facultative
                            return await showDialog(
                              context: context,
                              builder: (context) {
                                return AlertDialog(
                                  title: const Text('Confirmer l\'annulation'),
                                  content: Text('Retirer "${product.name}" du panier ?'),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.of(context).pop(false), // Annuler
                                      child: const Text('Non'),
                                    ),
                                    TextButton(
                                      onPressed: () => Navigator.of(context).pop(true), // Confirmer
                                      style: TextButton.styleFrom(foregroundColor: Colors.red),
                                      child: const Text('Oui'),
                                    ),
                                  ],
                                );
                              },
                            );
                          },
                          background: Container( // Fond affiché pendant le glissement
                            color: Colors.red,
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 16),
                            child: const Icon(Icons.delete, color: Colors.white),
                          ),
                          child: Row( // Ligne pour le nom, la quantité, le prix et le bouton annuler
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded( // Pour que le nom et la quantité prennent l'espace restant
                                child: Text(
                                  '${product.name} x${entry.value}',
                                  style: const TextStyle(fontWeight: FontWeight.w500),
                                ),
                              ),
                              Text(
                                '${(product.price * entry.value).toStringAsFixed(0)} FCFA',
                                style: const TextStyle(fontWeight: FontWeight.w500),
                              ),
                              IconButton( // Bouton annuler (croix rouge)
                                icon: const Icon(Icons.cancel, color: Colors.red),
                                onPressed: () {
                                  _cancelProductFromCart(entry.key); // Appeler la fonction d'annulation
                                  _showSuccess('Produit "${product.name}" retiré du panier'); // Afficher un message
                                },
                                padding: EdgeInsets.zero, // Enlève le padding par défaut de IconButton
                                constraints: const BoxConstraints(minWidth: 30, minHeight: 30), // Taille minimale du bouton
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  )
                else
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text('Panier vide'),
                  ),

                const Divider(height: 24),

                // Total et bouton finaliser
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Total:',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '${_calculateTotal().toStringAsFixed(0)} FCFA',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Colors.green,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isLoading || _cart.isEmpty ? null : _finalizeSale,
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
                        : const Text('Finaliser la vente'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}