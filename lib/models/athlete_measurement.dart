class AthleteMeasurement {
  final String id;
  final String userId;
  final String type;
  final double value;
  final String unit;
  final String measuredDate;
  final DateTime? measuredAt;
  final String source;
  final bool isEstimated;
  final String validationStatus;
  final String? batchId;
  final String? notes;
  final DateTime? createdAt;

  const AthleteMeasurement({
    required this.id,
    required this.userId,
    required this.type,
    required this.value,
    required this.unit,
    required this.measuredDate,
    this.measuredAt,
    this.source = 'manual',
    this.isEstimated = false,
    this.validationStatus = 'validated',
    this.batchId,
    this.notes,
    this.createdAt,
  });

  factory AthleteMeasurement.fromJson(Map<String, dynamic> json) {
    return AthleteMeasurement(
      id: (json['id'] ?? '').toString(),
      userId: (json['userId'] ?? '').toString(),
      type: (json['type'] ?? '').toString(),
      value: (json['value'] as num?)?.toDouble() ?? 0,
      unit: (json['unit'] ?? '').toString(),
      measuredDate: (json['measuredDate'] ?? '').toString(),
      measuredAt: DateTime.tryParse(json['measuredAt']?.toString() ?? ''),
      source: (json['source'] ?? 'manual').toString(),
      isEstimated: json['isEstimated'] == true,
      validationStatus: (json['validationStatus'] ?? 'validated').toString(),
      batchId: json['batchId']?.toString(),
      notes: json['notes']?.toString(),
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
    );
  }

  static const List<String> types = [
    'weight',
    'height',
    'waist',
    'chest',
    'arms',
    'thighs',
    'body_fat_percent',
    'muscle_mass',
    'bmi',
  ];

  static String typeLabel(String? type) {
    switch (type) {
      case 'weight':
        return 'Poids';
      case 'height':
        return 'Taille';
      case 'bmi':
        return 'IMC';
      case 'waist':
        return 'Tour de taille';
      case 'chest':
        return 'Tour de poitrine';
      case 'arms':
        return 'Bras';
      case 'thighs':
        return 'Cuisses';
      case 'body_fat_percent':
        return 'Masse grasse';
      case 'muscle_mass':
        return 'Masse musculaire';
      default:
        return 'Mesure';
    }
  }

  static String unitFor(String type) {
    switch (type) {
      case 'weight':
      case 'muscle_mass':
        return 'kg';
      case 'height':
      case 'waist':
      case 'chest':
      case 'arms':
      case 'thighs':
        return 'cm';
      case 'body_fat_percent':
        return '%';
      case 'bmi':
        return 'kg/m2';
      default:
        return '';
    }
  }

  static String sourceLabel(String? source) {
    switch (source) {
      case 'manual':
        return 'Saisie manuelle';
      case 'manual_correction':
        return 'Correction manuelle';
      case 'camera_estimate':
        return 'Estimation caméra';
      case 'camera_estimate_confirmed':
        return 'Estimation confirmée';
      case 'connected_device':
        return 'Appareil connecté';
      default:
        return 'Source inconnue';
    }
  }

  static String validationLabel(String? status) {
    switch (status) {
      case 'validated':
        return 'Validée';
      case 'pending':
        return 'En attente';
      case 'rejected':
        return 'Rejetée';
      default:
        return status ?? '—';
    }
  }

  bool get isPending => validationStatus == 'pending';
  bool get isValidated => validationStatus == 'validated';
}
