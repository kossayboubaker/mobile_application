class FeatureContentRecord {
  final String feature;
  final String key;
  final String locale;
  final String targetRole;
  final int sortOrder;
  final Map<String, Object?> payload;

  const FeatureContentRecord({
    required this.feature,
    required this.key,
    required this.locale,
    required this.targetRole,
    required this.sortOrder,
    required this.payload,
  });

  factory FeatureContentRecord.fromJson(Map<String, Object?> json) {
    final feature = json['feature'];
    final key = json['content_key'];
    final locale = json['locale'];
    final role = json['target_role'];
    final sortOrder = json['sort_order'];
    final payload = json['payload'];
    if (feature is! String ||
        key is! String ||
        locale is! String ||
        role is! String ||
        sortOrder is! num ||
        payload is! Map) {
      throw const FormatException('Contenu distant invalide.');
    }

    return FeatureContentRecord(
      feature: feature,
      key: key,
      locale: locale,
      targetRole: role,
      sortOrder: sortOrder.toInt(),
      payload: Map<String, Object?>.from(payload),
    );
  }
}
