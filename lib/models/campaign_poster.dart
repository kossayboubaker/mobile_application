import 'feature_content.dart';

class CampaignPoster {
  final String id;
  final String tag;
  final String title;
  final String description;
  final String campaignType;
  final List<String> languages;
  final String targetRole;
  final DateTime? publishedAt;
  final DateTime? expiresAt;
  final String? ctaRoute;
  final String? ctaLabel;
  final String? imageUrl;
  final String? videoUrl;
  final String? license;
  final String? licenseUrl;
  final String? attribution;
  final String? videoLicense;
  final String? videoLicenseUrl;
  final String? videoAttribution;
  final String altText;

  const CampaignPoster({
    required this.id,
    required this.tag,
    required this.title,
    required this.description,
    required this.campaignType,
    required this.languages,
    required this.targetRole,
    required this.altText,
    this.publishedAt,
    this.expiresAt,
    this.ctaRoute,
    this.ctaLabel,
    this.imageUrl,
    this.videoUrl,
    this.license,
    this.licenseUrl,
    this.attribution,
    this.videoLicense,
    this.videoLicenseUrl,
    this.videoAttribution,
  });

  factory CampaignPoster.fromContent(FeatureContentRecord record) {
    final payload = record.payload;
    String requiredString(String key) {
      final value = payload[key];
      if (value is! String || value.trim().isEmpty) {
        throw FormatException('Campaign field "$key" is required.');
      }
      return value.trim();
    }

    String? optionalString(String key) {
      final value = payload[key];
      if (value == null) return null;
      if (value is! String) {
        throw FormatException('Campaign field "$key" must be a string.');
      }
      return value.trim().isEmpty ? null : value.trim();
    }

    final languages = payload['languages'];
    if (languages is! List || languages.any((item) => item is! String)) {
      throw const FormatException('Campaign languages are invalid.');
    }
    final imageUrl = requiredString('imageUrl');
    final imageUri = Uri.tryParse(imageUrl);
    final license = requiredString('license');
    final licenseUrl = requiredString('licenseUrl');
    final licenseUri = Uri.tryParse(licenseUrl);
    final attribution = requiredString('attribution');
    if (imageUri?.scheme != 'https' ||
        imageUri?.host.isEmpty != false ||
        licenseUri?.scheme != 'https' ||
        licenseUri?.host.isEmpty != false) {
      throw const FormatException(
        'Campaign image and license URLs must use HTTPS.',
      );
    }
    final videoUrl = optionalString('videoUrl');
    final videoUri = videoUrl == null ? null : Uri.tryParse(videoUrl);
    final videoLicense = optionalString('videoLicense');
    final videoLicenseUrl = optionalString('videoLicenseUrl');
    final videoLicenseUri = videoLicenseUrl == null
        ? null
        : Uri.tryParse(videoLicenseUrl);
    final videoAttribution = optionalString('videoAttribution');
    if (videoUri != null &&
        (videoUri.scheme != 'https' ||
            videoUri.host.isEmpty ||
            videoLicense == null ||
            videoLicenseUri?.scheme != 'https' ||
            videoLicenseUri?.host.isEmpty != false ||
            videoAttribution == null)) {
      throw const FormatException(
        'Campaign video requires HTTPS URLs, a license and attribution.',
      );
    }

    return CampaignPoster(
      id: record.key,
      tag: requiredString('tag'),
      title: requiredString('title'),
      description: requiredString('description'),
      campaignType: requiredString('campaignType'),
      languages: List<String>.from(languages),
      targetRole: record.targetRole,
      altText: requiredString('altText'),
      ctaLabel: optionalString('ctaLabel'),
      ctaRoute: optionalString('ctaRoute'),
      imageUrl: imageUrl,
      videoUrl: videoUrl,
      license: license,
      licenseUrl: licenseUrl,
      attribution: attribution,
      videoLicense: videoLicense,
      videoLicenseUrl: videoLicenseUrl,
      videoAttribution: videoAttribution,
    );
  }

  bool isActiveFor(String role, DateTime now) {
    final target = targetRole.trim().toLowerCase();
    if (target != 'all' && target != role.trim().toLowerCase()) return false;
    if (publishedAt != null && now.isBefore(publishedAt!)) return false;
    if (expiresAt != null && !now.isBefore(expiresAt!)) return false;
    return true;
  }
}
