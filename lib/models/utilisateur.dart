
import 'dart:convert';

class Utilisateur {
  final String idUtilisateur;
  final String nom;
  final String prenom;
  final String email;
  final String motDePasse;
  final String role; // Roles: Admin, Coach, Athlete, Club Manager, Superuser
  final DateTime createdAt;
  final bool isActive;
  final Map<String, dynamic> preferences;
  final String? profileImage;
  final String? bio;
  final double? height; // in cm
  final double? weight; // in kg
  final int? age;
  final String? gender; // 'Male', 'Female', 'Other'

  Utilisateur({
    required this.idUtilisateur,
    required this.nom,
    required this.prenom,
    required this.email,
    required this.motDePasse,
    required this.role,
    required this.createdAt,
    required this.isActive,
    required this.preferences,
    this.profileImage,
    this.bio,
    this.height,
    this.weight,
    this.age,
    this.gender,
  });

  factory Utilisateur.fromApiJson(Map<String, dynamic> json) {
    final rawPreferences = json['preferences'];
    return Utilisateur(
      idUtilisateur: json['idUtilisateur']?.toString() ?? '',
      nom: json['nom']?.toString() ?? '',
      prenom: json['prenom']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      motDePasse: '',
      role: json['role']?.toString() ?? 'Athlete',
      createdAt:
          DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
              DateTime.now(),
      isActive: json['isActive'] != false && json['isActive'] != 0,
      preferences: rawPreferences is Map
          ? Map<String, dynamic>.from(rawPreferences)
          : const {},
      profileImage: json['profileImage'] as String?,
      bio: json['bio'] as String?,
      height: (json['height'] as num?)?.toDouble(),
      weight: (json['weight'] as num?)?.toDouble(),
      age: (json['age'] as num?)?.toInt(),
      gender: json['gender'] as String?,
    );
  }

  factory Utilisateur.fromJson(Map<String, dynamic> json) {
    return Utilisateur(
      idUtilisateur: json['idUtilisateur'] as String,
      nom: json['nom'] as String,
      prenom: json['prenom'] as String,
      email: json['email'] as String,
      motDePasse: json['motDePasse'] as String,
      role: json['role'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      isActive: json['isActive'] == 1,
      preferences: _decodePreferences(json['preferences']),
      profileImage: json['profileImage'] as String?,
      bio: json['bio'] as String?,
      height: json['height'] != null ? (json['height'] as num).toDouble() : null,
      weight: json['weight'] != null ? (json['weight'] as num).toDouble() : null,
      age: json['age'] as int?,
      gender: json['gender'] as String?,
    );
  }

  static Map<String, dynamic> _decodePreferences(dynamic raw) {
    if (raw == null) return {};
    if (raw is Map) return Map<String, dynamic>.from(raw);
    if (raw is String && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) return Map<String, dynamic>.from(decoded);
      } catch (_) {}
    }
    return {};
  }

  Map<String, dynamic> toJson() {
    return {
      'idUtilisateur': idUtilisateur,
      'nom': nom,
      'prenom': prenom,
      'email': email,
      'motDePasse': motDePasse,
      'role': role,
      'createdAt': createdAt.toIso8601String(),
      'isActive': isActive ? 1 : 0,
      'preferences': jsonEncode(preferences),
      'profileImage': profileImage,
      'bio': bio,
      'height': height,
      'weight': weight,
      'age': age,
      'gender': gender,
    };
  }

  Utilisateur copyWith({
    String? idUtilisateur,
    String? nom,
    String? prenom,
    String? email,
    String? motDePasse,
    String? role,
    DateTime? createdAt,
    bool? isActive,
    Map<String, dynamic>? preferences,
    String? profileImage,
    String? bio,
    double? height,
    double? weight,
    int? age,
    String? gender,
  }) {
    return Utilisateur(
      idUtilisateur: idUtilisateur ?? this.idUtilisateur,
      nom: nom ?? this.nom,
      prenom: prenom ?? this.prenom,
      email: email ?? this.email,
      motDePasse: motDePasse ?? this.motDePasse,
      role: role ?? this.role,
      createdAt: createdAt ?? this.createdAt,
      isActive: isActive ?? this.isActive,
      preferences: preferences ?? this.preferences,
      profileImage: profileImage ?? this.profileImage,
      bio: bio ?? this.bio,
      height: height ?? this.height,
      weight: weight ?? this.weight,
      age: age ?? this.age,
      gender: gender ?? this.gender,
    );
  }
}