import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../../routes/app_routes.dart';
import '../../theme/sport_energy_animations.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';
import '../../theme/sport_energy_tokens.dart';

class _CampaignSpec {
  final String tag;
  final String title;
  final String subtitle;
  final String ctaLabel;
  final String route;
  final IconData icon;
  final Color accent;
  final List<Color> gradient;
  final int motifKind; // 0..3 distinct 3D geometry motifs
  final bool usesStudioPoster;

  const _CampaignSpec({
    required this.tag,
    required this.title,
    required this.subtitle,
    required this.ctaLabel,
    required this.route,
    required this.icon,
    required this.accent,
    required this.gradient,
    required this.motifKind,
    this.usesStudioPoster = false,
  });
}

/// 8-campaign 3D cinematic poster carousel with scroll parallax,
/// touch tilt depth, and real navigation actions.
class Sport3DPosterCarousel extends StatefulWidget {
  const Sport3DPosterCarousel({super.key});

  @override
  State<Sport3DPosterCarousel> createState() => _Sport3DPosterCarouselState();
}

class _Sport3DPosterCarouselState extends State<Sport3DPosterCarousel> {
  late final PageController _pageController;
  double _page = 0;

  static const List<_CampaignSpec> _campaigns = [
    _CampaignSpec(
      tag: 'CAMPAGNE',
      title: 'SPORT ENERGY\nTHE NEXT LEVEL',
      subtitle: 'Performance 3D & suivi athlétique de précision',
      ctaLabel: 'Explorer',
      route: AppRoutes.workouts,
      icon: Icons.bolt_rounded,
      accent: SportEnergyColors.lime,
      gradient: [Color(0xFF1C2918), Color(0xFF0A0E0B)],
      motifKind: 0,
      usesStudioPoster: true,
    ),
    _CampaignSpec(
      tag: 'IA COACH',
      title: 'AI FITNESS\nCOACH',
      subtitle: 'Conseils personnalisés & réponses instantanées',
      ctaLabel: 'Poser une question',
      route: '/athlete/ask-me-gym',
      icon: Icons.psychology_outlined,
      accent: SportEnergyColors.info,
      gradient: [Color(0xFF0F212E), Color(0xFF0A0D10)],
      motifKind: 1,
    ),
    _CampaignSpec(
      tag: 'INTENSITÉ',
      title: 'PUSH YOUR\nLIMITS',
      subtitle: 'Évaluez votre charge RPE et dépassez vos records',
      ctaLabel: 'Noter mon effort',
      route: '/athlete/rpe-feedback',
      icon: Icons.local_fire_department_rounded,
      accent: SportEnergyColors.warning,
      gradient: [Color(0xFF281D0F), Color(0xFF0C0A09)],
      motifKind: 2,
    ),
    _CampaignSpec(
      tag: 'ANATOMIE 3D',
      title: 'MUSCLE\nANATOMY',
      subtitle: 'Explorez chaque groupe musculaire en 3D',
      ctaLabel: 'Ouvrir 3D',
      route: AppRoutes.muscleMap,
      icon: Icons.accessibility_new_rounded,
      accent: SportEnergyColors.lime,
      gradient: [Color(0xFF16261E), Color(0xFF090C0B)],
      motifKind: 3,
    ),
    _CampaignSpec(
      tag: 'PROGRAMMES',
      title: 'ELITE\nTRAINING',
      subtitle: 'Plans structurés force, cardio & mobilité',
      ctaLabel: 'Voir le catalogue',
      route: AppRoutes.workouts,
      icon: Icons.fitness_center_rounded,
      accent: SportEnergyColors.emerald,
      gradient: [Color(0xFF0E2920), Color(0xFF090C0B)],
      motifKind: 0,
    ),
    _CampaignSpec(
      tag: 'COMMUNAUTÉ',
      title: 'FITNESS\nCHALLENGE',
      subtitle: 'Relevez les défis collectifs avec votre équipe',
      ctaLabel: 'Voir les défis',
      route: AppRoutes.challenges,
      icon: Icons.emoji_events_outlined,
      accent: SportEnergyColors.violet,
      gradient: [Color(0xFF1D1730), Color(0xFF090B0E)],
      motifKind: 1,
    ),
    _CampaignSpec(
      tag: 'NUTRITION',
      title: 'NUTRITION &\nPERFORMANCE',
      subtitle: 'Macros, hydratation et calculateur calories',
      ctaLabel: 'Calculer',
      route: '/athlete/calories-calculator',
      icon: Icons.eco_outlined,
      accent: SportEnergyColors.emerald,
      gradient: [Color(0xFF122619), Color(0xFF090B0A)],
      motifKind: 2,
    ),
    _CampaignSpec(
      tag: 'PROGRESSION',
      title: 'YOUR FITNESS\nJOURNEY',
      subtitle: 'Historiques datés & courbes Power BI en direct',
      ctaLabel: 'Mes statistiques',
      route: AppRoutes.progressCharts,
      icon: Icons.insights_rounded,
      accent: SportEnergyColors.lime,
      gradient: [Color(0xFF1A2419), Color(0xFF090B0A)],
      motifKind: 3,
    ),
  ];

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
    final activeIndex = _page.round().clamp(0, _campaigns.length - 1);

    return Column(
      children: [
        SizedBox(
          height: 184,
          child: PageView.builder(
            controller: _pageController,
            itemCount: _campaigns.length,
            itemBuilder: (context, index) {
              final delta = (index - _page).clamp(-1.0, 1.0);
              final scale = 1.0 - (delta.abs() * 0.05);
              final spec = _campaigns[index];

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
          children: List.generate(_campaigns.length, (idx) {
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
          onTap: () => Navigator.pushNamed(context, spec.route),
          child: Stack(
            children: [
              if (spec.usesStudioPoster)
                Positioned.fill(
                  child: Transform.translate(
                    offset: Offset(parallaxOffset * 0.5, 0),
                    child: Opacity(
                      opacity: 0.42,
                      child: Image.asset(
                        'assets/images/posters/poster_strength.jpg',
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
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
