import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../../models/campaign_poster.dart';
import '../../services/campaign_poster_repository.dart';
import '../../theme/sport_energy_animations.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';
import '../../theme/sport_energy_tokens.dart';

class _CampaignSpec {
  final String tag;
  final String title;
  final String subtitle;
  final String ctaLabel;
  final String? route;
  final String? imageUrl;
  final String? altText;
  final String? attribution;
  final String? license;
  final IconData icon;
  final Color accent;
  final List<Color> gradient;
  final int motifKind; // 0..3 distinct 3D geometry motifs

  const _CampaignSpec({
    required this.tag,
    required this.title,
    required this.subtitle,
    required this.ctaLabel,
    required this.route,
    required this.imageUrl,
    required this.altText,
    required this.attribution,
    required this.license,
    required this.icon,
    required this.accent,
    required this.gradient,
    required this.motifKind,
  });
}

/// Cinematic 3D poster carousel driven by the published `campaigns` feature
/// content. Campaigns are filtered for the viewer role; when the backend content
/// is unavailable, an explicit unavailable state is shown instead of
/// fabricated demo posters.
class Sport3DPosterCarousel extends StatefulWidget {
  /// Optional role used to target campaigns published for that role.
  final String? role;

  const Sport3DPosterCarousel({super.key, this.role});

  @override
  State<Sport3DPosterCarousel> createState() => _Sport3DPosterCarouselState();
}

class _Sport3DPosterCarouselState extends State<Sport3DPosterCarousel> {
  final CampaignPosterRepository _campaignRepository =
      const CampaignPosterRepository();
  late Future<List<CampaignPoster>> _campaignsFuture;

  static const List<Color> _accents = [
    SportEnergyColors.lime,
    SportEnergyColors.info,
    SportEnergyColors.warning,
    SportEnergyColors.emerald,
    SportEnergyColors.violet,
  ];

  static const List<List<Color>> _gradients = [
    [Color(0xFF1C2918), Color(0xFF0A0E0B)],
    [Color(0xFF0F212E), Color(0xFF0A0D10)],
    [Color(0xFF281D0F), Color(0xFF0C0A09)],
    [Color(0xFF0E2920), Color(0xFF090C0B)],
    [Color(0xFF1D1730), Color(0xFF090B0E)],
  ];

  static const List<IconData> _icons = [
    Icons.bolt_rounded,
    Icons.psychology_outlined,
    Icons.local_fire_department_rounded,
    Icons.accessibility_new_rounded,
    Icons.fitness_center_rounded,
    Icons.emoji_events_outlined,
    Icons.eco_outlined,
    Icons.insights_rounded,
  ];

  @override
  void initState() {
    super.initState();
    _campaignsFuture = _loadCampaigns();
  }

  Future<List<CampaignPoster>> _loadCampaigns() {
    return _campaignRepository.activeCampaigns(role: widget.role ?? 'all');
  }

  void _retry() {
    setState(() => _campaignsFuture = _loadCampaigns());
  }

  _CampaignSpec _specFor(int index, CampaignPoster campaign) {
    final ctaRoute = _campaignRepository.hasAvailableCta(campaign)
        ? campaign.ctaRoute
        : null;
    return _CampaignSpec(
      tag: campaign.tag,
      title: campaign.title,
      subtitle: campaign.description,
      ctaLabel: campaign.ctaLabel ?? 'Découvrir',
      route: ctaRoute,
      imageUrl: campaign.imageUrl,
      altText: campaign.altText,
      attribution: campaign.attribution,
      license: campaign.license,
      icon: _icons[index % _icons.length],
      accent: _accents[index % _accents.length],
      gradient: _gradients[index % _gradients.length],
      motifKind: index % 4,
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<CampaignPoster>>(
      future: _campaignsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox(
            height: 184,
            child: Center(
              child: CircularProgressIndicator(color: SportEnergyColors.lime),
            ),
          );
        }
        if (snapshot.hasError) {
          return _CarouselMessageCard(
            message: 'Les campagnes ne peuvent pas être chargées.',
            onRetry: _retry,
          );
        }
        final campaigns = snapshot.data ?? const <CampaignPoster>[];
        if (campaigns.isEmpty) {
          return const _CarouselMessageCard(
            message: 'Aucune campagne publiée.',
          );
        }
        final specs = campaigns
            .asMap()
            .entries
            .map((entry) => _specFor(entry.key, entry.value))
            .toList(growable: false);

        return _CampaignPager(specs: specs);
      },
    );
  }
}

class _CarouselMessageCard extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;

  const _CarouselMessageCard({required this.message, this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 184,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: SportEnergyColors.surface,
        borderRadius: SportEnergyRadius.xlAll,
        border: Border.all(
          color: SportEnergyColors.lime.withValues(alpha: 0.35),
          width: 1.2,
        ),
        boxShadow: SportEnergyShadows.elevated,
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: SportEnergyTextStyles.bodyMuted,
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 10),
              TextButton(onPressed: onRetry, child: const Text('Réessayer')),
            ],
          ],
        ),
      ),
    );
  }
}

class _CampaignPager extends StatefulWidget {
  final List<_CampaignSpec> specs;

  const _CampaignPager({required this.specs});

  @override
  State<_CampaignPager> createState() => _CampaignPagerState();
}

class _CampaignPagerState extends State<_CampaignPager> {
  late final PageController _pageController;
  double _page = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 0.90)
      ..addListener(() {
        if (mounted && _pageController.hasClients) {
          setState(() => _page = _pageController.page ?? 0);
        }
      });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activeIndex = _page.round().clamp(0, widget.specs.length - 1);

    return Column(
      children: [
        SizedBox(
          height: 184,
          child: PageView.builder(
            controller: _pageController,
            itemCount: widget.specs.length,
            itemBuilder: (context, index) {
              final delta = (index - _page).clamp(-1.0, 1.0);
              final scale = 1.0 - (delta.abs() * 0.05);
              final spec = widget.specs[index];

              return Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.001)
                  ..rotateY(delta * 0.14)
                  ..scaleByDouble(scale, scale, 1.0, 1.0),
                child: Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: _PosterSlide(
                    spec: spec,
                    parallaxOffset: delta * 26,
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(widget.specs.length, (idx) {
            final isActive = idx == activeIndex;
            return AnimatedContainer(
              duration: SportEnergyDurations.fast,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              height: 5,
              width: isActive ? 20 : 6,
              decoration: BoxDecoration(
                color: isActive
                    ? SportEnergyColors.lime
                    : SportEnergyColors.outline,
                borderRadius: SportEnergyRadius.pillAll,
              ),
            );
          }),
        ),
      ],
    );
  }
}

class _PosterSlide extends StatelessWidget {
  final _CampaignSpec spec;
  final double parallaxOffset;

  const _PosterSlide({
    required this.spec,
    required this.parallaxOffset,
  });

  @override
  Widget build(BuildContext context) {
    final imageUrl = spec.imageUrl;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: spec.gradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: SportEnergyRadius.xlAll,
        border: Border.all(
          color: spec.accent.withValues(alpha: 0.35),
          width: 1.2,
        ),
        boxShadow: SportEnergyShadows.elevated,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: spec.route == null
              ? null
              : () => Navigator.pushNamed(context, spec.route!),
          child: Stack(
            children: [
              if (imageUrl != null)
                Positioned.fill(
                  child: Transform.translate(
                    offset: Offset(parallaxOffset * 0.5, 0),
                    child: Opacity(
                      opacity: 0.42,
                      child: Semantics(
                        image: true,
                        label: spec.altText,
                        child: Image.network(
                          imageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                        ),
                      ),
                    ),
                  ),
                ),
              Positioned.fill(
                child: CustomPaint(
                  painter: _Poster3DGeometryPainter(
                    accent: spec.accent,
                    motifKind: spec.motifKind,
                    parallax: parallaxOffset,
                  ),
                ),
              ),
              Positioned(
                right: 14 - parallaxOffset * 0.4,
                top: 20,
                child: Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: spec.accent.withValues(alpha: 0.14),
                    border: Border.all(
                      color: spec.accent.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Icon(spec.icon, size: 32, color: spec.accent),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: spec.accent.withValues(alpha: 0.16),
                        borderRadius: SportEnergyRadius.pillAll,
                        border: Border.all(
                          color: spec.accent.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Text(
                        spec.tag,
                        style: SportEnergyTextStyles.overline.copyWith(
                          color: spec.accent,
                          fontSize: 9.5,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(right: 76),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            spec.title,
                            style: SportEnergyTextStyles.headline.copyWith(
                              fontSize: 19,
                              height: 1.08,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            spec.subtitle,
                            style: SportEnergyTextStyles.caption,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (spec.route != null)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                spec.ctaLabel,
                                style: SportEnergyTextStyles.label.copyWith(
                                  color: spec.accent,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(
                                Icons.arrow_forward_rounded,
                                size: 14,
                                color: spec.accent,
                              ),
                            ],
                          ),
                        if (spec.attribution != null &&
                            spec.license != null) ...[
                          const SizedBox(height: 3),
                          Text(
                            '${spec.attribution} • ${spec.license}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: SportEnergyTextStyles.bodyMuted.copyWith(
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Poster3DGeometryPainter extends CustomPainter {
  final Color accent;
  final int motifKind;
  final double parallax;

  _Poster3DGeometryPainter({
    required this.accent,
    required this.motifKind,
    required this.parallax,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.80 + parallax, size.height * 0.42);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    if (motifKind == 0 || motifKind == 3) {
      for (int i = 1; i <= 3; i++) {
        stroke.color = accent.withValues(alpha: 0.22 / i);
        canvas.drawOval(
          Rect.fromCenter(
            center: center,
            width: 64.0 * i,
            height: 42.0 * i,
          ),
          stroke,
        );
      }
    } else if (motifKind == 1) {
      for (int i = 0; i < 4; i++) {
        stroke.color = accent.withValues(alpha: 0.14);
        final y = size.height * (0.25 + i * 0.18);
        canvas.drawLine(
          Offset(0, y + parallax * 0.2),
          Offset(size.width, y - parallax * 0.2),
          stroke,
        );
      }
    } else {
      for (int i = 1; i <= 3; i++) {
        stroke.color = accent.withValues(alpha: 0.20 / i);
        canvas.drawCircle(
          center,
          28.0 * i + math.sin(parallax * 0.05) * 4,
          stroke,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _Poster3DGeometryPainter oldDelegate) =>
      oldDelegate.parallax != parallax ||
      oldDelegate.accent != accent ||
      oldDelegate.motifKind != motifKind;
}
