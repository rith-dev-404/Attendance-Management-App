import 'dart:io';

class User {
  final int id;
  final String name;
  final String email;
  final String password;
  final String position;
  final String phoneNumber;
  final String avatarUrl;
  final String role;
  final File? localImage;

  User({
    required this.id,
    required this.name,
    required this.email,
    required this.password,
    required this.position,
    required this.phoneNumber,
    required this.avatarUrl,
    required this.role,
    this.localImage,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] is String
          ? int.tryParse(json['id'].toString()) ?? 0
          : json['id'] ?? 0,
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      password: json['password'] ?? '',
      position: json['position'] ?? '',
      phoneNumber: json['phoneNumber'] ?? json['phone_number'] ?? '',
      avatarUrl:
          json['avatar'] ??
          json['avatarUrl'] ??
          json['avatar_url'] ??
          json['profile_picture'] ??
          '',
      role: json['role'] ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'phone_number': phoneNumber,
    'position': position,
    'role': role,
  };

  User copyWith({
    int? id,
    String? name,
    String? password,
    String? position,
    String? phoneNumber,
    String? role,
    String? avatarUrl,
    File? localImage,
  }) {
    return User(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email,
      password: password ?? this.password,
      position: position ?? this.position,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      role: role ?? this.role,
      localImage: localImage ?? this.localImage,
    );
  }
}
