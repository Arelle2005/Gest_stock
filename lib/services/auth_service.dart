// lib/services/auth_service.dart
import '../models/user.dart';
import 'database_service.dart';

class AuthService {
  final DatabaseService _dbService = DatabaseService();

  // Vérifier les identifiants
  Future<User?> login(String username, String password) async {
    try {
      print('🔐 Tentative de connexion: $username');
      final user = await _dbService.getUser(username, password);

      if (user != null) {
        print('✅ Connexion réussie pour: ${user.username}');
      } else {
        print('❌ Échec connexion pour: $username');
      }

      return user;
    } catch (e) {
      print('❌ Erreur lors de la connexion: $e');
      return null;
    }
  }

  // Ajouter un nouveau vendeur (admin seulement)
  Future<bool> addSeller(String username, String password, String fullName) async {
    // Vérifier si l'utilisateur existe déjà
    if (await _dbService.userExists(username)) {
      return false; // Utilisateur existe déjà
    }

    // Créer le nouveau vendeur
    final newUser = User(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      username: username,
      password: password,
      role: 'vendeur',
      fullName: fullName,
      createdAt: DateTime.now(),
    );

    final result = await _dbService.addUser(newUser);
    return result > 0; // Succès si l'insertion a fonctionné
  }

  // Récupérer tous les vendeurs (pour l'admin)
  Future<List<User>> getSellers() async {
    return await _dbService.getUsersByRole('vendeur');
  }

  // Supprimer un vendeur (admin seulement)
  Future<bool> removeSeller(String userId) async {
    final result = await _dbService.deleteUser(userId);
    return result > 0; // Succès si une ligne a été supprimée
  }

  // Nouvelle méthode : Mettre à jour un vendeur (nom complet, nom d'utilisateur, mot de passe)
  Future<bool> updateSeller(String userId, String newFullName, String newUsername, String? newPassword) async {
    try {
      // Vérifier si le nouveau nom d'utilisateur est déjà utilisé par un autre utilisateur
      final existingUser = await _dbService.getUserById(newUsername);
      if (existingUser != null && existingUser.id != userId) {
        print('❌ Le nom d\'utilisateur "$newUsername" est déjà utilisé par un autre utilisateur.');
        return false; // Nom d'utilisateur déjà pris par quelqu'un d'autre
      }

      final db = await _dbService.database; // Récupérer l'instance de la base de données

      // Préparer les données à mettre à jour
      final Map<String, dynamic> updateData = {
        'fullName': newFullName,
        'username': newUsername,
        // Ne mettez à jour le mot de passe que s'il est fourni
      };
      if (newPassword != null) {
        updateData['password'] = newPassword; // Hash le mot de passe ici si nécessaire
      }

      // Mettre à jour l'utilisateur
      final result = await db.update(
        'users', // Nom de la table
        updateData, // Données à mettre à jour
        where: 'id = ?', // Clause WHERE
        whereArgs: [userId], // Arguments pour la clause WHERE
      );

      print('✅ Mise à jour utilisateur ID $userId: ${result > 0 ? "Succès" : "Échec"}');
      return result > 0; // Retourne true si une ligne a été mise à jour

    } catch (e) {
      print('❌ Erreur lors de la mise à jour du vendeur: $e');
      return false;
    }
  }
}