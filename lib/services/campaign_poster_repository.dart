import '../models/campaign_poster.dart';
import '../routes/app_routes.dart';
import 'feature_content_repository.dart';

class CampaignPosterRepository {
  final FeatureContentRepository _contentRepository;

  const CampaignPosterRepository({
    FeatureContentRepository contentRepository = const FeatureContentRepository(),
  }) : _contentRepository = contentRepository;

  static const Set<String> supportedCtaRoutes = {
    AppRoutes.workouts,
    AppRoutes.askMeGym,
    AppRoutes.rpeFeedback,
    AppRoutes.muscleMap,
    AppRoutes.challenges,
    AppRoutes.caloriesCalculator,
    AppRoutes.progressCharts,
  };

  Future<List<CampaignPoster>> activeCampaigns({
    required String role,
    String locale = 'fr',
    DateTime? now,
  }) async {
    final date = now ?? DateTime.now();
    final records = await _contentRepository.loadPublished(
      feature: 'campaigns',
      locale: locale,
      role: role,
    );
    return records
        .map(CampaignPoster.fromContent)
        .where((campaign) => campaign.isActiveFor(role, date))
        .toList(growable: false);
  }

  bool hasAvailableCta(CampaignPoster campaign) {
    final route = campaign.ctaRoute;
    final label = campaign.ctaLabel;
    return route != null &&
        label != null &&
        label.isNotEmpty &&
        supportedCtaRoutes.contains(route);
  }
}
