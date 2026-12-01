/// Modèle d'abonnement Premium.
class Subscription {
  final String id;
  final String userId;
  final SubscriptionPlan plan;
  final SubscriptionStatus status;
  final DateTime startDate;
  final DateTime? endDate;
  final String? transactionId;
  final PaymentProvider? provider;

  const Subscription({
    required this.id,
    required this.userId,
    required this.plan,
    required this.status,
    required this.startDate,
    this.endDate,
    this.transactionId,
    this.provider,
  });

  bool get isActive =>
      status == SubscriptionStatus.active &&
      (endDate == null || endDate!.isAfter(DateTime.now()));

  bool get isPremium => isActive && plan != SubscriptionPlan.free;

  Map<String, dynamic> toJson() => {
    'id': id,
    'user_id': userId,
    'plan': plan.name,
    'status': status.name,
    'start_date': startDate.toIso8601String(),
    'end_date': endDate?.toIso8601String(),
    'transaction_id': transactionId,
    'provider': provider?.name,
  };

  factory Subscription.fromJson(Map<String, dynamic> json) => Subscription(
    id: json['id'] as String,
    userId: json['user_id'] as String,
    plan: SubscriptionPlan.values.firstWhere(
      (e) => e.name == json['plan'],
      orElse: () => SubscriptionPlan.free,
    ),
    status: SubscriptionStatus.values.firstWhere(
      (e) => e.name == json['status'],
      orElse: () => SubscriptionStatus.inactive,
    ),
    startDate: DateTime.parse(json['start_date'] as String),
    endDate: json['end_date'] != null
        ? DateTime.parse(json['end_date'] as String)
        : null,
    transactionId: json['transaction_id'] as String?,
    provider: json['provider'] != null
        ? PaymentProvider.values.firstWhere(
            (e) => e.name == json['provider'],
            orElse: () => PaymentProvider.stripe,
          )
        : null,
  );

  /// Abonnement gratuit par défaut.
  static Subscription free(String userId) => Subscription(
    id: 'free-$userId',
    userId: userId,
    plan: SubscriptionPlan.free,
    status: SubscriptionStatus.active,
    startDate: DateTime.now(),
  );
}

enum SubscriptionPlan {
  free,     // Gratuit — suivi, séances, IMC, 5 calculs IA/mois
  premium,  // Premium — IA illimité, programme adaptatif, 3D avancée
  coach,    // Coach — tout Premium + outils équipe
}

enum SubscriptionStatus {
  active,
  inactive,
  expired,
  cancelled,
  pending,
  gracePeriod,  // Période de grâce après échec de paiement
}

enum PaymentProvider {
  stripe,   // International
  konnect,  // Tunisie
  apple,    // App Store
  google,   // Google Play
}

/// Prix des plans (en dinars tunisiens et euros).
class SubscriptionPricing {
  static const Map<SubscriptionPlan, Map<String, dynamic>> pricing = {
    SubscriptionPlan.free: {
      'tnd': 0.0,
      'eur': 0.0,
      'label': 'Gratuit',
      'features': [
        'Suivi des séances',
        'Calcul IMC',
        'Base de plats (limitée)',
        '5 calculs IA / mois',
      ],
    },
    SubscriptionPlan.premium: {
      'tnd': 19.9,
      'eur': 5.99,
      'label': 'Premium',
      'features': [
        'Tout du plan Gratuit',
        'IA illimitée',
        'Programme adaptatif',
        'Carte musculaire 3D',
        'Score de récupération avancé',
        'Rapport hebdomadaire IA',
      ],
    },
    SubscriptionPlan.coach: {
      'tnd': 49.9,
      'eur': 14.99,
      'label': 'Coach Pro',
      'features': [
        'Tout du plan Premium',
        'Tableau de bord équipe',
        'Alertes abandons athlètes',
        'Retours vidéo/audio',
        'Jusqu\'à 50 athlètes',
      ],
    },
  };
}
