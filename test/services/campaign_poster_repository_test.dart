import 'package:flutter_test/flutter_test.dart';
import 'package:projetmobile/models/campaign_poster.dart';
import 'package:projetmobile/models/feature_content.dart';
import 'package:projetmobile/services/campaign_poster_repository.dart';

void main() {
  const repository = CampaignPosterRepository();
  final now = DateTime(2026, 12, 13);

  test('campaign role and publication windows are respected', () {
    final upcoming = CampaignPoster(
      id: 'upcoming',
      tag: 'À VENIR',
      title: 'Campagne',
      description: 'Description',
      campaignType: 'test',
      languages: const ['fr'],
      targetRole: 'athlete',
      altText: 'Description accessible',
      publishedAt: DateTime(2026, 12, 14),
    );
    final expired = CampaignPoster(
      id: 'expired',
      tag: 'ARCHIVE',
      title: 'Campagne',
      description: 'Description',
      campaignType: 'test',
      languages: const ['fr'],
      targetRole: 'athlete',
      altText: 'Description accessible',
      expiresAt: DateTime(2026, 12, 13),
    );

    expect(upcoming.isActiveFor('athlete', now), isFalse);
    expect(expired.isActiveFor('athlete', now), isFalse);
  });

  test('requires an attributed remote image for published campaigns', () {
    const record = FeatureContentRecord(
      feature: 'campaigns',
      key: 'strength',
      locale: 'fr',
      targetRole: 'all',
      sortOrder: 1,
      payload: {
        'tag': 'Campagne',
        'title': 'Force',
        'description': 'Programme de force',
        'campaignType': 'training',
        'languages': ['fr'],
        'altText': 'Affiche sportive',
      },
    );

    expect(() => CampaignPoster.fromContent(record), throwsFormatException);
  });

  test('loads licensed campaign videos from published content', () {
    const record = FeatureContentRecord(
      feature: 'campaigns',
      key: 'video-campaign',
      locale: 'fr',
      targetRole: 'all',
      sortOrder: 1,
      payload: {
        'tag': 'Campagne',
        'title': 'Vidéo',
        'description': 'Description',
        'campaignType': 'training',
        'languages': ['fr'],
        'imageUrl': 'https://media.example/poster.jpg',
        'altText': 'Affiche sportive',
        'license': 'CC BY 4.0',
        'licenseUrl': 'https://creativecommons.org/licenses/by/4.0/',
        'attribution': 'Photographe',
        'videoUrl': 'https://media.example/video.mp4',
        'videoLicense': 'CC BY 4.0',
        'videoLicenseUrl': 'https://creativecommons.org/licenses/by/4.0/',
        'videoAttribution': 'Réalisateur',
      },
    );

    final campaign = CampaignPoster.fromContent(record);
    expect(campaign.videoUrl, 'https://media.example/video.mp4');
    expect(
      campaign.videoLicenseUrl,
      'https://creativecommons.org/licenses/by/4.0/',
    );
    expect(campaign.videoAttribution, 'Réalisateur');
  });

  test('rejects campaign videos without HTTPS license provenance', () {
    const record = FeatureContentRecord(
      feature: 'campaigns',
      key: 'unlicensed-video',
      locale: 'fr',
      targetRole: 'all',
      sortOrder: 1,
      payload: {
        'tag': 'Campagne',
        'title': 'Vidéo',
        'description': 'Description',
        'campaignType': 'training',
        'languages': ['fr'],
        'imageUrl': 'https://media.example/poster.jpg',
        'altText': 'Affiche sportive',
        'license': 'CC BY 4.0',
        'licenseUrl': 'https://creativecommons.org/licenses/by/4.0/',
        'attribution': 'Photographe',
        'videoUrl': 'https://media.example/video.mp4',
        'videoLicense': 'CC BY 4.0',
        'videoLicenseUrl': 'http://example.org/license',
        'videoAttribution': 'Réalisateur',
      },
    );

    expect(() => CampaignPoster.fromContent(record), throwsFormatException);
  });

  test('only registered routes expose a CTA', () {
    final allowed = CampaignPoster(
      id: 'test',
      tag: 'INFO',
      title: 'Campagne',
      description: 'Description',
      campaignType: 'test',
      languages: const ['fr'],
      targetRole: 'all',
      altText: 'Description accessible',
      ctaLabel: 'Explorer',
      ctaRoute: '/workouts',
    );
    final invalid = CampaignPoster(
      id: 'no-route',
      tag: 'INFO',
      title: 'Campagne',
      description: 'Description',
      campaignType: 'test',
      languages: const ['fr'],
      targetRole: 'all',
      altText: 'Description accessible',
      ctaLabel: 'Ouvrir',
      ctaRoute: '/route-inconnue',
    );

    expect(repository.hasAvailableCta(allowed), isTrue);
    expect(repository.hasAvailableCta(invalid), isFalse);
  });
}
