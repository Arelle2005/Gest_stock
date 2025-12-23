// lib/services/database_service.dart
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/user.dart';
import '../models/product.dart';
import '../models/sale.dart'; // Importez le modèle Sale et Invoice

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'stock_manager.db');
    return await openDatabase(
      path,
      version: 3, // Mise à jour de la version pour inclure la table invoices
      onCreate: _createTables,
      onUpgrade: _onUpgrade, // Gestion de la mise à jour
    );
  }

  // Méthode pour gérer les mises à jour de version
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Créer les tables sales et sale_items pour la mise à jour vers la v2
      await _createSalesTables(db);
    }
    if (oldVersion < 3) {
      // Créer la table invoices pour la mise à jour vers la v3
      await _createInvoiceTable(db);
    }
  }

  Future<void> _createTables(Database db, int version) async {
    // Table des utilisateurs
    await db.execute('''
      CREATE TABLE users(
        id TEXT PRIMARY KEY,
        username TEXT UNIQUE NOT NULL,
        password TEXT NOT NULL,
        role TEXT NOT NULL,
        fullName TEXT,
        createdAt INTEGER NOT NULL
      )
    ''');

    print('✅ Table users créée');

    // Table des produits
    await db.execute('''
      CREATE TABLE products(
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        price REAL NOT NULL,
        quantity INTEGER NOT NULL,
        category TEXT,
        createdAt INTEGER NOT NULL
      )
    ''');

    print('✅ Table products créée');

    // Créer les tables de vente si la version est >= 2
    if (version >= 2) {
      await _createSalesTables(db);
    }
    if (version >= 3) {
      await _createInvoiceTable(db);
    }
  }

  // Méthode séparée pour créer les tables de vente
  Future<void> _createSalesTables(Database db) async {
    // Table des ventes - Ajout de la colonne invoiceNumber
    await db.execute('''
      CREATE TABLE sales(
        id TEXT PRIMARY KEY,
        userId TEXT NOT NULL,
        total REAL NOT NULL,
        saleDate INTEGER NOT NULL,
        invoiceNumber TEXT UNIQUE, -- Numéro de facture unique
        FOREIGN KEY (userId) REFERENCES users (id)
      )
    ''');
    print('✅ Table sales créée');

    // Table des articles de vente
    await db.execute('''
      CREATE TABLE sale_items(
        saleId TEXT NOT NULL,
        productId TEXT NOT NULL,
        productName TEXT NOT NULL,
        price REAL NOT NULL,
        quantity INTEGER NOT NULL,
        PRIMARY KEY (saleId, productId),
        FOREIGN KEY (saleId) REFERENCES sales (id) ON DELETE CASCADE,
        FOREIGN KEY (productId) REFERENCES products (id)
      )
    ''');
    print('✅ Table sale_items créée');
  }

  // Nouvelle méthode pour créer la table invoices
  Future<void> _createInvoiceTable(Database db) async {
    await db.execute('''
      CREATE TABLE invoices(
        id TEXT PRIMARY KEY,
        invoiceNumber TEXT UNIQUE NOT NULL, -- Numéro de facture unique
        saleId TEXT NOT NULL,
        userId TEXT NOT NULL,
        total REAL NOT NULL,
        date INTEGER NOT NULL,
        FOREIGN KEY (saleId) REFERENCES sales (id),
        FOREIGN KEY (userId) REFERENCES users (id)
      )
    ''');
    print('✅ Table invoices créée');
  }

  // Vérifier si l'admin existe, sinon le créer
  Future<void> _ensureAdminExists() async {
    final db = await database;
    final List<Map<String, dynamic>> adminCheck = await db.query(
      'users',
      where: 'username = ?',
      whereArgs: ['admin'],
    );

    if (adminCheck.isEmpty) {
      // Créer l'admin
      await db.insert('users', {
        'id': '1',
        'username': 'admin',
        'password': 'admin123',
        'role': 'admin',
        'fullName': 'Administrateur Principal',
        'createdAt': DateTime.now().millisecondsSinceEpoch,
      });
      print('✅ Admin créé: admin / admin123');
    } else {
      print('✅ Admin existe déjà');
    }
  }

  // USER METHODS (inchangées)
  Future<User?> getUser(String username, String password) async {
    await _ensureAdminExists();
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'users',
      where: 'username = ? AND password = ?',
      whereArgs: [username, password],
    );
    print('🔍 Recherche utilisateur: $username');
    print('📊 Résultats: ${maps.length}');
    if (maps.isNotEmpty) {
      print('✅ Utilisateur trouvé: ${maps.first['username']}');
      return User.fromMap(maps.first);
    } else {
      print('❌ Utilisateur non trouvé ou mot de passe incorrect');
    }
    return null;
  }

  Future<bool> userExists(String username) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'users',
      where: 'username = ?',
      whereArgs: [username],
    );
    return maps.isNotEmpty;
  }

  Future<int> addUser(User user) async {
    final db = await database;
    return await db.insert('users', user.toMap());
  }

  Future<List<User>> getUsersByRole(String role) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'users',
      where: 'role = ?',
      whereArgs: [role],
    );
    return List.generate(maps.length, (i) => User.fromMap(maps[i]));
  }

  Future<int> deleteUser(String userId) async {
    final db = await database;
    return await db.delete(
      'users',
      where: 'id = ?',
      whereArgs: [userId],
    );
  }

  // Nouvelle méthode : Récupérer un utilisateur par son ID
  Future<User?> getUserById(String id) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'users',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isNotEmpty) {
      return User.fromMap(maps.first);
    }
    return null;
  }

  // PRODUCT METHODS (inchangées)
  Future<List<Product>> getProducts() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'products',
      orderBy: 'name ASC',
    );
    return List.generate(maps.length, (i) => Product.fromMap(maps[i]));
  }

  Future<Product?> getProduct(String id) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'products',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isNotEmpty) {
      return Product.fromMap(maps.first);
    }
    return null;
  }

  Future<int> addProduct(Product product) async {
    final db = await database;
    return await db.insert('products', product.toMap());
  }

  Future<int> updateProduct(Product product) async {
    final db = await database;
    return await db.update(
      'products',
      product.toMap(),
      where: 'id = ?',
      whereArgs: [product.id],
    );
  }

  Future<int> deleteProduct(String productId) async {
    final db = await database;
    return await db.delete(
      'products',
      where: 'id = ?',
      whereArgs: [productId],
    );
  }

  Future<List<Product>> getLowStockProducts() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'products',
      where: 'quantity <= ?',
      whereArgs: [5], // Seuil de stock faible
      orderBy: 'quantity ASC',
    );
    return List.generate(maps.length, (i) => Product.fromMap(maps[i]));
  }

  // SALES METHODS (mise à jour pour inclure le numéro de facture)
  Future<int> addSale(Sale sale) async {
    final db = await database;
    int saleId = -1;
    await db.transaction((txn) async {
      // Insérer la vente principale avec le numéro de facture
      saleId = await txn.insert('sales', sale.toMap());
      if (saleId != -1) {
        // Insérer les articles de la vente
        for (final item in sale.items) {
          // Créer un nouveau SaleItem avec le saleId réel obtenu de la vente nouvellement créée
          final itemToInsert = SaleItem(
            saleId: saleId.toString(), // Utiliser l'ID réel de la vente
            productId: item.productId,
            productName: item.productName,
            price: item.price,
            quantity: item.quantity,
          );
          // Insérer l'item mis à jour dans la transaction
          await txn.insert('sale_items', itemToInsert.toMap());
        }
      }
    });
    return saleId;
  }

  // Récupérer une vente avec ses articles
  Future<Sale?> getSale(String saleId) async {
    final db = await database;
    final List<Map<String, dynamic>> saleMaps = await db.query(
      'sales',
      where: 'id = ?',
      whereArgs: [saleId],
    );

    if (saleMaps.isNotEmpty) {
      final List<Map<String, dynamic>> itemMaps = await db.query(
        'sale_items',
        where: 'saleId = ?',
        whereArgs: [saleId],
      );
      final items = itemMaps.map((map) => SaleItem.fromMap(map)).toList();
      return Sale.fromMap(saleMaps.first, items);
    }
    return null;
  }

  // Récupérer toutes les ventes
  Future<List<Sale>> getSales() async {
    final db = await database;
    final List<Map<String, dynamic>> saleMaps = await db.query(
      'sales',
      orderBy: 'saleDate DESC',
    );

    final List<Sale> sales = [];
    for (final saleMap in saleMaps) {
      final List<Map<String, dynamic>> itemMaps = await db.query(
        'sale_items',
        where: 'saleId = ?',
        whereArgs: [saleMap['id']],
      );
      final items = itemMaps.map((map) => SaleItem.fromMap(map)).toList();
      sales.add(Sale.fromMap(saleMap, items));
    }
    return sales;
  }

  // Récupérer les ventes d'un utilisateur
  Future<List<Sale>> getSalesByUser(String userId) async {
    final db = await database;
    final List<Map<String, dynamic>> saleMaps = await db.query(
      'sales',
      where: 'userId = ?',
      whereArgs: [userId],
      orderBy: 'saleDate DESC',
    );

    final List<Sale> sales = [];
    for (final saleMap in saleMaps) {
      final List<Map<String, dynamic>> itemMaps = await db.query(
        'sale_items',
        where: 'saleId = ?',
        whereArgs: [saleMap['id']],
      );
      final items = itemMaps.map((map) => SaleItem.fromMap(map)).toList();
      sales.add(Sale.fromMap(saleMap, items));
    }
    return sales;
  }

  // Récupérer les ventes d'une date spécifique - CORRIGÉ
  Future<List<Sale>> getSalesByDate(DateTime date) async {
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));
    final db = await database; // Récupérer l'instance de la base de données

    // Récupérer les ventes pour la date donnée
    final List<Map<String, dynamic>> saleMaps = await db.query(
      'sales',
      where: 'saleDate >= ? AND saleDate < ?',
      whereArgs: [startOfDay.millisecondsSinceEpoch, endOfDay.millisecondsSinceEpoch],
      orderBy: 'saleDate DESC',
    );

    final List<Sale> sales = [];
    // Pour chaque vente récupérée, récupérer ses items
    for (final saleMap in saleMaps) {
      final List<Map<String, dynamic>> itemMaps = await db.query(
        'sale_items', // Requête sur sale_items
        where: 'saleId = ?', // Filtrer par l'ID de la vente en cours
        whereArgs: [saleMap['id']], // Utiliser l'ID de la vente
      );
      // Convertir les Maps des items en objets SaleItem
      final items = itemMaps.map((map) => SaleItem.fromMap(map)).toList();
      // Créer l'objet Sale avec les items récupérés
      sales.add(Sale.fromMap(saleMap, items)); // Utiliser la factory Sale.fromMap
    }
    return sales;
  }

  // Nouvelle méthode : Récupérer les ventes agrégées par produit
  Future<List<Map<String, dynamic>>> getAggregatedSalesData({DateTime? startDate, DateTime? endDate}) async {
    final db = await database;
    String whereClause = '';
    List<dynamic> whereArgs = [];

    if (startDate != null && endDate != null) {
      whereClause = 'WHERE s.saleDate >= ? AND s.saleDate <= ?';
      whereArgs = [startDate.millisecondsSinceEpoch, endDate.millisecondsSinceEpoch];
    } else if (startDate != null) {
      whereClause = 'WHERE s.saleDate >= ?';
      whereArgs = [startDate.millisecondsSinceEpoch];
    } else if (endDate != null) {
      whereClause = 'WHERE s.saleDate <= ?';
      whereArgs = [endDate.millisecondsSinceEpoch];
    }

    final List<Map<String, dynamic>> result = await db.rawQuery('''
      SELECT 
        si.productName,
        SUM(si.quantity) as totalQuantity,
        SUM(si.price * si.quantity) as totalRevenue
      FROM sale_items si
      JOIN sales s ON si.saleId = s.id
      $whereClause
      GROUP BY si.productId, si.productName
      ORDER BY totalQuantity DESC
    ''', whereArgs);

    return result;
  }

  // Nouvelle méthode pour générer le prochain numéro de facture
  Future<String> getNextInvoiceNumber() async {
    final db = await database;
    // On récupère le dernier numéro de facture enregistré dans la table sales
    final List<Map<String, dynamic>> result = await db.rawQuery(
        'SELECT invoiceNumber FROM sales ORDER BY saleDate DESC LIMIT 1');
    if (result.isNotEmpty) {
      final lastInvoiceNumber = result.first['invoiceNumber'] as String;
      // On extrait le numéro (après le préfixe, ici "FACT-")
      final prefix = 'FACT-';
      if (lastInvoiceNumber.startsWith(prefix)) {
        final numberPart = lastInvoiceNumber.substring(prefix.length);
        int number = int.tryParse(numberPart) ?? 0;
        number++; // Incrémente
        return prefix + number.toString().padLeft(4, '0'); // Format FACT-000X
      }
    }
    // Si aucune facture n'existe, commence à FACT-0001
    return 'FACT-0001';
  }

  // Méthode pour insérer une facture dans la table invoices
  Future<int> addInvoice(Invoice invoice) async {
    final db = await database;
    return await db.insert('invoices', invoice.toMap());
  }

  // Méthode pour récupérer une facture par son numéro
  Future<Invoice?> getInvoiceByNumber(String invoiceNumber) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'invoices',
      where: 'invoiceNumber = ?',
      whereArgs: [invoiceNumber],
    );
    if (maps.isNotEmpty) {
      return Invoice.fromMap(maps.first);
    }
    return null;
  }
}