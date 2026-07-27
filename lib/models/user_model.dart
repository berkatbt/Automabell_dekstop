class UserModel {
  final int? id;
  final String username;
  final String password;
  final String role; // 'admin' atau 'user'

  UserModel({
    this.id,
    required this.username,
    required this.password,
    this.role = 'user',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'username': username,
      'password': password,
      'role': role,
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'],
      username: map['username'],
      password: map['password'],
      role: map['role'] ?? 'user',
    );
  }
}