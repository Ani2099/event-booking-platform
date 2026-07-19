class UserModel {
  final String id;
  final String email;
  final String name;
  final String role; // "USER", "ORGANIZER", "ADMIN"
  final int loyaltyPoints;

  UserModel({
    required this.id,
    required this.email,
    required this.name,
    required this.role,
    required this.loyaltyPoints,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] ?? '',
      email: json['email'] ?? '',
      name: json['name'] ?? '',
      role: json['role'] ?? 'USER',
      loyaltyPoints: json['loyaltyPoints'] ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'name': name,
      'role': role,
      'loyaltyPoints': loyaltyPoints,
    };
  }
}
