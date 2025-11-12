class AuditLog {
  final String id;
  final DateTime timestamp;
  final String userEmail;
  final String action;
  final String? details;
  final String? ipAddress;
  final String? userAgent;

  AuditLog({
    required this.id,
    required this.timestamp,
    required this.userEmail,
    required this.action,
    this.details,
    this.ipAddress,
    this.userAgent,
  });

  factory AuditLog.fromJson(Map<String, dynamic> json) {
    return AuditLog(
      id: json['id'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
      userEmail: json['userEmail'] as String,
      action: json['action'] as String,
      details: json['details'] as String?,
      ipAddress: json['ipAddress'] as String?,
      userAgent: json['userAgent'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'timestamp': timestamp.toIso8601String(),
      'userEmail': userEmail,
      'action': action,
      'details': details,
      'ipAddress': ipAddress,
      'userAgent': userAgent,
    };
  }

  String get formattedTimestamp {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inDays > 0) {
      return '${difference.inDays} jour(s) ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} heure(s) ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} minute(s) ago';
    } else {
      return 'À l\'instant';
    }
  }

  String get actionDisplayName {
    switch (action) {
      case 'LOGIN':
        return 'Connexion';
      case 'LOGOUT':
        return 'Déconnexion';
      case 'USER_CREATED':
        return 'Utilisateur créé';
      case 'USER_DELETED':
        return 'Utilisateur supprimé';
      case 'USER_UPDATED':
        return 'Utilisateur modifié';
      case 'PROGRAM_CREATED':
        return 'Programme créé';
      case 'PROGRAM_DELETED':
        return 'Programme supprimé';
      case 'PROGRAM_UPDATED':
        return 'Programme modifié';
      case 'ROLE_CHANGED':
        return 'Rôle changé';
      case 'SETTINGS_UPDATED':
        return 'Paramètres mis à jour';
      default:
        return action;
    }
  }
}