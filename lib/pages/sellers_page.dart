// lib/pages/sellers_page.dart
import 'package:flutter/material.dart';
import '../models/user.dart';
import '../services/auth_service.dart';

class SellersPage extends StatefulWidget {
  const SellersPage({super.key});

  @override
  State<SellersPage> createState() => _SellersPageState();
}

class _SellersPageState extends State<SellersPage> {
  final AuthService _authService = AuthService();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _fullNameController = TextEditingController();

  List<User> _sellers = [];
  bool _isLoading = true;
  bool _showAddForm = false;

  @override
  void initState() {
    super.initState();
    _loadSellers();
  }

  Future<void> _loadSellers() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final sellers = await _authService.getSellers();
      setState(() {
        _sellers = sellers;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _showError('Erreur lors du chargement: $e');
    }
  }

  Future<void> _addSeller() async {
    if (_usernameController.text.isEmpty ||
        _passwordController.text.isEmpty ||
        _fullNameController.text.isEmpty) {
      _showError('Veuillez remplir tous les champs');
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final success = await _authService.addSeller(
        _usernameController.text,
        _passwordController.text,
        _fullNameController.text,
      );

      setState(() {
        _isLoading = false;
      });

      if (success) {
        _showSuccess('Vendeur ajouté avec succès');
        _clearForm();
        _loadSellers();
        setState(() {
          _showAddForm = false;
        });
      } else {
        _showError('Ce nom d\'utilisateur existe déjà');
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _showError('Erreur: $e');
    }
  }

  Future<void> _deleteSeller(String userId, String username) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmer la suppression'),
        content: Text('Supprimer le vendeur "$username"?'),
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
        final success = await _authService.removeSeller(userId);

        setState(() {
          _isLoading = false;
        });

        if (success) {
          _showSuccess('Vendeur supprimé avec succès');
          _loadSellers();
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

  // Nouvelle méthode pour afficher le dialogue de modification
  Future<void> _showEditDialog(User seller) async {
    final TextEditingController fullNameController = TextEditingController(text: seller.fullName ?? '');
    final TextEditingController usernameController = TextEditingController(text: seller.username); // Champ pour le nom d'utilisateur
    final TextEditingController passwordController = TextEditingController(); // Champ vide pour le mot de passe

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Modifier le vendeur'),
        content: Column(
          mainAxisSize: MainAxisSize.min, // Important pour ne pas forcer la hauteur
          children: [
            TextFormField(
              controller: fullNameController,
              decoration: const InputDecoration(
                labelText: 'Nom complet',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.person),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: usernameController,
              decoration: const InputDecoration(
                labelText: 'Nom d\'utilisateur',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.person_outline),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: passwordController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Nouveau mot de passe (laisser vide pour ne pas changer)',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.lock),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false), // Annuler
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () async {
              final newFullName = fullNameController.text.trim();
              final newUsername = usernameController.text.trim();
              final newPassword = passwordController.text; // Peut être vide

              // Validation simple (vous pouvez l'ajuster)
              if (newFullName.isEmpty || newUsername.isEmpty) {
                _showError('Le nom complet et le nom d\'utilisateur ne peuvent pas être vides.');
                return;
              }

              setState(() {
                _isLoading = true; // Met à jour l'état de la page parente
              });

              try {
                // Appeler la méthode de mise à jour dans le service
                // Si le mot de passe est vide, on passe null pour ne pas le changer
                final success = await _authService.updateSeller(
                  seller.id,
                  newFullName,
                  newUsername,
                  newPassword.isEmpty ? null : newPassword,
                );

                if (success) {
                  _showSuccess('Vendeur mis à jour avec succès');
                  _loadSellers(); // Recharger la liste
                } else {
                  _showError('Erreur lors de la mise à jour du vendeur (nom d\'utilisateur peut-être déjà pris)');
                }
              } catch (e) {
                _showError('Erreur lors de la mise à jour: $e');
              } finally {
                setState(() {
                  _isLoading = false; // Réinitialise l'état de chargement
                });
              }

              Navigator.pop(context, true); // Confirmer et fermer le dialogue
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );

    // Optionnel : Gérer le résultat si nécessaire (par exemple, rafraîchir la liste si confirmé)
    // La liste est rafraîchie dans la méthode updateSeller si elle réussit.
  }


  void _clearForm() {
    _usernameController.clear();
    _passwordController.clear();
    _fullNameController.clear();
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
          'Gestion des Vendeurs',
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
          // Bouton Ajouter
          Padding(
            padding: const EdgeInsets.all(16),
            child: ElevatedButton.icon(
              onPressed: () {
                setState(() {
                  _showAddForm = !_showAddForm;
                  if (!_showAddForm) _clearForm();
                });
              },
              icon: Icon(_showAddForm ? Icons.close : Icons.add),
              label: Text(_showAddForm ? 'Annuler' : 'Ajouter un vendeur'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF667eea),
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 50),
              ),
            ),
          ),

          // Formulaire d'ajout
          if (_showAddForm) _buildAddForm(),

          // Liste des vendeurs
          Expanded(
            child: _sellers.isEmpty
                ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.people_outline, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    'Aucun vendeur',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            )
                : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _sellers.length,
              itemBuilder: (context, index) {
                final seller = _sellers[index];
                return _buildSellerCard(seller);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddForm() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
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
            controller: _fullNameController,
            decoration: const InputDecoration(
              labelText: 'Nom complet',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.person),
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _usernameController,
            decoration: const InputDecoration(
              labelText: 'Nom d\'utilisateur',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.person_outline),
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _passwordController,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'Mot de passe',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.lock),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _addSeller,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
              ),
              child: _isLoading
                  ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
                  : const Text('Ajouter le vendeur'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSellerCard(User seller) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.blue[100],
          child: const Icon(Icons.person, color: Colors.blue),
        ),
        title: Text(
          seller.fullName ?? seller.username,
          style: const TextStyle(fontWeight: FontWeight.w500),
        ),
        subtitle: Text('@${seller.username}'),
        // Ajout d'un bouton d'édition à droite (avant le bouton de suppression)
        trailing: Row(
          mainAxisSize: MainAxisSize.min, // Empêche l'expansion horizontale
          children: [
            IconButton(
              icon: const Icon(Icons.edit, color: Colors.blue), // Icône d'édition
              onPressed: () => _showEditDialog(seller), // Appel de la méthode de modification
            ),
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.red),
              onPressed: () => _deleteSeller(seller.id, seller.username),
            ),
          ],
        ),
      ),
    );
  }
}