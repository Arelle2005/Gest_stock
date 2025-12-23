class User {
  final String id;
  final String username;
  final String password;
  final String role;
  final String? fullName;
  final DateTime createdAt;

  User({
    required this.id,
    required this.username,
    required this.password,
    required this.role,
    this.fullName,
    required this.createdAt,
  });

  // Convertir User en Map pour SQLite
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'username': username,
      'password': password,
      'role': role,
      'fullName': fullName,
      'createdAt': createdAt.millisecondsSinceEpoch,
    };
  }

  // Convertir Map en User depuis SQLite
  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      id: map['id'],
      username: map['username'],
      password: map['password'],
      role: map['role'],
      fullName: map['fullName'],
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['createdAt']),
    );
  }
}