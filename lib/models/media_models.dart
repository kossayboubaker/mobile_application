class CloudMediaVariant {
  final String quality;
  final int sizeBytes;
  final String? sha256;
  final String mimeType;

  const CloudMediaVariant({
    required this.quality,
    required this.sizeBytes,
    this.sha256,
    this.mimeType = 'video/mp4',
  });

  factory CloudMediaVariant.fromJson(Map<String, dynamic> json) {
    return CloudMediaVariant(
      quality: (json['quality'] ?? '720p').toString(),
      sizeBytes: (json['sizeBytes'] as num?)?.toInt() ?? 0,
      sha256: json['sha256']?.toString(),
      mimeType: (json['mimeType'] ?? 'video/mp4').toString(),
    );
  }
}

class CloudMediaCatalogItem {
  final String mediaId;
  final String exerciseId;
  final String title;
  final String description;
  final String category;
  final String difficulty;
  final List<String> targetMuscles;
  final List<String> equipment;
  final String mediaType;
  final int? durationSeconds;
  final List<String> availableQualities;
  final bool thumbnailAvailable;
  final int version;
  final String? resolution;
  final String? codec;
  final int fileSize;
  final bool offlineDownloadAllowed;

  const CloudMediaCatalogItem({
    required this.mediaId,
    required this.exerciseId,
    required this.title,
    required this.description,
    required this.category,
    required this.difficulty,
    required this.targetMuscles,
    required this.equipment,
    required this.mediaType,
    this.durationSeconds,
    required this.availableQualities,
    required this.thumbnailAvailable,
    required this.version,
    this.resolution,
    this.codec,
    this.fileSize = 0,
    this.offlineDownloadAllowed = false,
  });

  factory CloudMediaCatalogItem.fromJson(Map<String, dynamic> json) {
    return CloudMediaCatalogItem(
      mediaId: (json['mediaId'] ?? '').toString(),
      exerciseId: (json['exerciseId'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      category: (json['category'] ?? '').toString(),
      difficulty: (json['difficulty'] ?? '').toString(),
      targetMuscles: (json['targetMuscles'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(),
      equipment: (json['equipment'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(),
      mediaType: (json['mediaType'] ?? 'video').toString(),
      durationSeconds: (json['durationSeconds'] as num?)?.toInt(),
      availableQualities: (json['availableQualities'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(),
      thumbnailAvailable: json['thumbnailAvailable'] == true,
      version: (json['version'] as num?)?.toInt() ?? 1,
      resolution: json['resolution']?.toString(),
      codec: json['codec']?.toString(),
      fileSize: (json['fileSize'] as num?)?.toInt() ?? 0,
      offlineDownloadAllowed: json['offlineDownloadAllowed'] == true,
    );
  }
}

class CloudMediaPlayback {
  final String playbackUrl;
  final String? thumbnailUrl;
  final String mediaId;
  final String exerciseId;
  final int version;
  final String quality;
  final String mimeType;
  final int sizeBytes;
  final String? resolution;
  final String? sha256;
  final DateTime? expiresAt;
  final int expiresInSeconds;
  final bool supportsRange;
  final bool offlineDownloadAllowed;
  final String cacheKey;

  const CloudMediaPlayback({
    required this.playbackUrl,
    this.thumbnailUrl,
    required this.mediaId,
    required this.exerciseId,
    required this.version,
    required this.quality,
    required this.mimeType,
    required this.sizeBytes,
    this.resolution,
    this.sha256,
    this.expiresAt,
    required this.expiresInSeconds,
    required this.supportsRange,
    required this.offlineDownloadAllowed,
    required this.cacheKey,
  });

  factory CloudMediaPlayback.fromJson(Map<String, dynamic> json) {
    final mediaId = (json['mediaId'] ?? '').toString();
    final version = (json['version'] as num?)?.toInt() ?? 1;
    return CloudMediaPlayback(
      playbackUrl: (json['playbackUrl'] ?? '').toString(),
      thumbnailUrl: json['thumbnailUrl']?.toString(),
      mediaId: mediaId,
      exerciseId: (json['exerciseId'] ?? '').toString(),
      version: version,
      quality: (json['quality'] ?? 'auto').toString(),
      mimeType: (json['mimeType'] ?? 'video/mp4').toString(),
      sizeBytes: (json['sizeBytes'] as num?)?.toInt() ?? 0,
      resolution: json['resolution']?.toString(),
      sha256: json['sha256']?.toString(),
      expiresAt: DateTime.tryParse((json['expiresAt'] ?? '').toString()),
      expiresInSeconds: (json['expiresIn'] as num?)?.toInt() ?? 0,
      supportsRange: json['supportsRange'] == true,
      offlineDownloadAllowed: json['offlineDownloadAllowed'] == true,
      cacheKey: (json['cacheKey'] ?? '$mediaId:v$version').toString(),
    );
  }
}

class CloudMediaManifestEntry {
  final String mediaId;
  final String exerciseId;
  final int version;
  final String cacheKey;
  final List<CloudMediaVariant> variants;
  final bool offlineDownloadAllowed;
  final String? thumbnailCacheKey;
  final int thumbnailSizeBytes;
  final String? thumbnailSha256;

  const CloudMediaManifestEntry({
    required this.mediaId,
    required this.exerciseId,
    required this.version,
    required this.cacheKey,
    required this.variants,
    required this.offlineDownloadAllowed,
    this.thumbnailCacheKey,
    this.thumbnailSizeBytes = 0,
    this.thumbnailSha256,
  });

  factory CloudMediaManifestEntry.fromJson(Map<String, dynamic> json) {
    final thumb = json['thumbnail'];
    return CloudMediaManifestEntry(
      mediaId: (json['mediaId'] ?? '').toString(),
      exerciseId: (json['exerciseId'] ?? '').toString(),
      version: (json['version'] as num?)?.toInt() ?? 1,
      cacheKey: (json['cacheKey'] ?? '').toString(),
      variants: (json['variants'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => CloudMediaVariant.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      offlineDownloadAllowed: json['offlineDownloadAllowed'] == true,
      thumbnailCacheKey:
          thumb is Map ? thumb['cacheKey']?.toString() : null,
      thumbnailSizeBytes:
          thumb is Map ? (thumb['sizeBytes'] as num?)?.toInt() ?? 0 : 0,
      thumbnailSha256:
          thumb is Map ? thumb['sha256']?.toString() : null,
    );
  }
}

class CloudMediaManifest {
  final int version;
  final DateTime? generatedAt;
  final List<CloudMediaManifestEntry> items;
  final int total;

  const CloudMediaManifest({
    required this.version,
    this.generatedAt,
    required this.items,
    required this.total,
  });

  factory CloudMediaManifest.fromJson(Map<String, dynamic> json) {
    return CloudMediaManifest(
      version: (json['version'] as num?)?.toInt() ?? 1,
      generatedAt: DateTime.tryParse((json['generatedAt'] ?? '').toString()),
      items: (json['items'] as List? ?? const [])
          .whereType<Map>()
          .map((e) =>
              CloudMediaManifestEntry.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      total: (json['total'] as num?)?.toInt() ?? 0,
    );
  }
}

class CloudMediaAdminRecord {
  final String mediaId;
  final String exerciseId;
  final String title;
  final String description;
  final String category;
  final String difficulty;
  final String creatorName;
  final String sourceType;
  final String sourceUrl;
  final String rightsStatus;
  final String importStatus;
  final String migrationStatus;
  final bool productionApproved;
  final bool canPlay;
  final String? rightsGateReason;
  final int version;
  final int fileSize;
  final List<String> authorizedUses;
  final String? evidenceReference;
  final DateTime? verifiedAt;
  final List<Map<String, dynamic>> contactAttempts;
  final List<Map<String, dynamic>> verificationHistory;
  final List<CloudMediaVariant> variants;
  final String? storageKey;

  const CloudMediaAdminRecord({
    required this.mediaId,
    required this.exerciseId,
    required this.title,
    required this.description,
    required this.category,
    required this.difficulty,
    required this.creatorName,
    required this.sourceType,
    required this.sourceUrl,
    required this.rightsStatus,
    required this.importStatus,
    required this.migrationStatus,
    required this.productionApproved,
    required this.canPlay,
    this.rightsGateReason,
    required this.version,
    required this.fileSize,
    required this.authorizedUses,
    this.evidenceReference,
    this.verifiedAt,
    required this.contactAttempts,
    required this.verificationHistory,
    required this.variants,
    this.storageKey,
  });

  factory CloudMediaAdminRecord.fromJson(Map<String, dynamic> json) {
    final rights = Map<String, dynamic>.from(json['rights'] as Map? ?? const {});
    final media = Map<String, dynamic>.from(json['media'] as Map? ?? const {});
    final rawVariants = media['variants'];
    return CloudMediaAdminRecord(
      mediaId: (json['mediaId'] ?? '').toString(),
      exerciseId: (json['exerciseId'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      category: (json['category'] ?? '').toString(),
      difficulty: (json['difficulty'] ?? '').toString(),
      creatorName: (json['creatorName'] ?? '').toString(),
      sourceType: (json['sourceType'] ?? '').toString(),
      sourceUrl: (json['sourceUrl'] ?? '').toString(),
      rightsStatus: (rights['rightsStatus'] ?? 'pending_verification').toString(),
      importStatus: (json['importStatus'] ?? '').toString(),
      migrationStatus: (json['migrationStatus'] ?? '').toString(),
      productionApproved: json['productionApproved'] == true,
      canPlay: json['canPlay'] == true,
      rightsGateReason: json['rightsGateReason']?.toString(),
      version: (json['version'] as num?)?.toInt() ?? 1,
      fileSize: (media['fileSize'] as num?)?.toInt() ?? 0,
      authorizedUses: (rights['authorizedUses'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(),
      evidenceReference: rights['evidenceReference']?.toString(),
      verifiedAt: DateTime.tryParse((rights['verifiedAt'] ?? '').toString()),
      contactAttempts: (rights['contactAttempts'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList(),
      verificationHistory:
          (json['verificationHistory'] as List? ?? const [])
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList(),
      variants: rawVariants is List
          ? rawVariants
              .whereType<Map>()
              .map((e) =>
                  CloudMediaVariant.fromJson(Map<String, dynamic>.from(e)))
              .toList()
          : const [],
      storageKey: media['storageKey']?.toString(),
    );
  }

  bool get hasStorage => storageKey != null && storageKey!.isNotEmpty;
}

class CloudMediaDashboardStats {
  final int totalRecords;
  final int authorizedVideos;
  final int productionApproved;
  final int pendingVerification;
  final int permissionRequired;
  final int rejected;
  final int metadataOnly;
  final int uploadedMedia;
  final int migrationFailures;
  final int storageUsedBytes;
  final int storageBudgetBytes;
  final double storageUsageRatio;
  final int egressUsedBytes;
  final int egressBudgetBytes;
  final List<MapEntry<String, int>> byCategory;

  const CloudMediaDashboardStats({
    required this.totalRecords,
    required this.authorizedVideos,
    required this.productionApproved,
    required this.pendingVerification,
    required this.permissionRequired,
    required this.rejected,
    required this.metadataOnly,
    required this.uploadedMedia,
    required this.migrationFailures,
    required this.storageUsedBytes,
    required this.storageBudgetBytes,
    required this.storageUsageRatio,
    required this.egressUsedBytes,
    required this.egressBudgetBytes,
    required this.byCategory,
  });

  factory CloudMediaDashboardStats.fromJson(Map<String, dynamic> json) {
    final categories = <MapEntry<String, int>>[];
    for (final raw in json['byCategory'] as List? ?? const []) {
      if (raw is Map) {
        final name = (raw['category'] ?? raw['_id'] ?? 'Inconnue').toString();
        final count = (raw['count'] as num?)?.toInt() ?? 0;
        categories.add(MapEntry(name, count));
      }
    }
    final storage = Map<String, dynamic>.from(json['budget'] as Map? ?? const {});
    final used = (json['storageUsedBytes'] as num?)?.toInt() ??
        (storage['storageUsedBytes'] as num?)?.toInt() ??
        0;
    final budget = (json['storageBudgetBytes'] as num?)?.toInt() ??
        (storage['storageBudgetBytes'] as num?)?.toInt() ??
        0;
    final rawRatio = (json['storageUsageRatio'] as num?)?.toDouble() ??
        (storage['storageUsageRatio'] as num?)?.toDouble();
    return CloudMediaDashboardStats(
      totalRecords: (json['totalRecords'] as num?)?.toInt() ?? 0,
      authorizedVideos: (json['authorizedVideos'] as num?)?.toInt() ?? 0,
      productionApproved: (json['productionApproved'] as num?)?.toInt() ?? 0,
      pendingVerification: (json['pendingVerification'] as num?)?.toInt() ?? 0,
      permissionRequired: (json['permissionRequired'] as num?)?.toInt() ?? 0,
      rejected: (json['rejected'] as num?)?.toInt() ?? 0,
      metadataOnly: (json['metadataOnly'] as num?)?.toInt() ?? 0,
      uploadedMedia: (json['uploadedMedia'] as num?)?.toInt() ?? 0,
      migrationFailures: (json['migrationFailures'] as num?)?.toInt() ?? 0,
      storageUsedBytes: used,
      storageBudgetBytes: budget,
      storageUsageRatio: rawRatio ?? (budget > 0 ? used / budget : 0),
      egressUsedBytes: (json['egressUsedBytes'] as num?)?.toInt() ??
          (storage['egressUsedBytes'] as num?)?.toInt() ??
          0,
      egressBudgetBytes: (json['egressBudgetBytes'] as num?)?.toInt() ??
          (storage['egressBudgetBytes'] as num?)?.toInt() ??
          0,
      byCategory: categories,
    );
  }
}
