import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';
import '../../theme/sport_energy_tokens.dart';
import '../../widgets/common/sport_energy_ui.dart';

/// Catalogue produit SPORT ENERGY.
///
/// L'écran présente les sections du catalogue officiel puis permet de
/// consulter réellement le document PDF embarqué :
/// - lecture intégrée page par page (pages rendues du PDF, zoomables) ;
/// - partage / export du fichier PDF original.
class CataloguePage extends StatelessWidget {
  const CataloguePage({super.key});

  /// PDF officiel embarqué dans les assets.
  static const String cataloguePdfAsset =
      'book_catalogue/SPORT_ENERGY_Catalogue_2026.pdf';

  /// Pages du PDF rendues en images (assets statiques, ordre garanti).
  static const List<String> cataloguePages = [
    'assets/catalogue/pages/page-1.png',
    'assets/catalogue/pages/page-2.png',
    'assets/catalogue/pages/page-3.png',
    'assets/catalogue/pages/page-4.png',
    'assets/catalogue/pages/page-5.png',
    'assets/catalogue/pages/page-6.png',
    'assets/catalogue/pages/page-7.png',
    'assets/catalogue/pages/page-8.png',
  ];

  static const List<({String index, String title, String subtitle})> _sections = [
    (index: '01', title: 'Notre univers', subtitle: 'Promesse, signature et personnalité de la marque'),
    (index: '02', title: 'Équipements', subtitle: 'Familles de matériel et fiches d\'usage'),
    (index: '03', title: 'Exercices & anatomie', subtitle: 'Fiche complète et catégories musculaires'),
    (index: '04', title: 'Programmes & progression', subtitle: 'Objectifs, niveaux et personnalisation'),
    (index: '05', title: 'Bibliothèque vidéo & conseils', subtitle: 'Contenus courts et pédagogiques'),
    (index: '06', title: 'Direction artistique', subtitle: 'Palette, typographie et style visuel'),
  ];

  Future<void> _openReader(BuildContext context, {int initialPage = 0}) {
    return Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CatalogueReaderPage(initialPage: initialPage),
      ),
    );
  }

  Future<void> _sharePdf(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final data = await rootBundle.load(cataloguePdfAsset);
      final bytes = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/SPORT_ENERGY_Catalogue.pdf');
      await file.writeAsBytes(bytes, flush: true);

      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'application/pdf')],
          text: 'Catalogue SPORT ENERGY 2026',
        ),
      );
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Catalogue indisponible pour le moment.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Catalogue')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          _CoverHero(
            onRead: () => _openReader(context),
            onShare: () => _sharePdf(context),
          ),
          const SizedBox(height: SportEnergySpacing.xl),
          const SectionHeader(title: 'Sommaire'),
          const SizedBox(height: SportEnergySpacing.md),
          ..._sections.asMap().entries.map(
            (entry) => _SectionTile(
              index: entry.value.index,
              title: entry.value.title,
              subtitle: entry.value.subtitle,
              // Page 1 = couverture, page 2 = sommaire, puis sections 01..06.
              onTap: () => _openReader(context, initialPage: entry.key + 2),
            ),
          ),
          const SizedBox(height: SportEnergySpacing.xl),
          const SectionHeader(title: 'Aperçu du catalogue'),
          const SizedBox(height: SportEnergySpacing.md),
          _PagePreviewStrip(
            onPageTap: (page) => _openReader(context, initialPage: page),
          ),
        ],
      ),
    );
  }
}

class _CoverHero extends StatelessWidget {
  final VoidCallback onRead;
  final VoidCallback onShare;

  const _CoverHero({required this.onRead, required this.onShare});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: SportEnergyColors.heroGradient,
        borderRadius: SportEnergyRadius.xlAll,
        border: Border.all(color: SportEnergyColors.outline),
        boxShadow: SportEnergyShadows.elevated,
      ),
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(width: 26, height: 4, color: SportEnergyColors.lime),
              const SizedBox(width: 10),
              Text('SPORT ENERGY', style: SportEnergyTextStyles.overline),
            ],
          ),
          const SizedBox(height: 18),
          Text('CATALOGUE', style: SportEnergyTextStyles.displayLarge),
          Text('OFFICIEL', style: SportEnergyTextStyles.displayLarge),
          const SizedBox(height: 12),
          Text(
            'Train smarter. Get stronger.',
            style: SportEnergyTextStyles.cardTitle.copyWith(
              color: SportEnergyColors.lime,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Le guide de référence qui accompagne votre progression, du premier '
            'échauffement au dernier objectif atteint.',
            style: SportEnergyTextStyles.bodyMuted,
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              const StatusBadge(
                label: 'Édition 2026',
                icon: Icons.auto_awesome,
              ),
              const SizedBox(width: 8),
              StatusBadge(
                label: '${CataloguePage.cataloguePages.length} pages',
                color: SportEnergyColors.info,
                icon: Icons.menu_book_outlined,
              ),
            ],
          ),
          const SizedBox(height: 20),
          GradientActionButton(
            label: 'Lire le catalogue',
            icon: Icons.menu_book_rounded,
            onPressed: onRead,
          ),
          const SizedBox(height: 10),
          SecondaryActionButton(
            label: 'Partager le PDF',
            icon: Icons.ios_share,
            onPressed: onShare,
            fullWidth: true,
          ),
        ],
      ),
    );
  }
}

class _SectionTile extends StatelessWidget {
  final String index;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SectionTile({
    required this.index,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SportEnergyCard(
      onTap: onTap,
      margin: const EdgeInsets.only(bottom: SportEnergySpacing.sm),
      child: Row(
        children: [
          Text(
            index,
            style: SportEnergyTextStyles.headline.copyWith(
              color: SportEnergyColors.lime,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: SportEnergyTextStyles.cardTitle),
                const SizedBox(height: 2),
                Text(subtitle, style: SportEnergyTextStyles.bodyMuted),
              ],
            ),
          ),
          const Icon(
            Icons.chevron_right_rounded,
            color: SportEnergyColors.textSecondary,
          ),
        ],
      ),
    );
  }
}

class _PagePreviewStrip extends StatelessWidget {
  final ValueChanged<int> onPageTap;

  const _PagePreviewStrip({required this.onPageTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 196,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: CataloguePage.cataloguePages.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, i) {
          return GestureDetector(
            onTap: () => onPageTap(i),
            child: Container(
              width: 132,
              decoration: BoxDecoration(
                borderRadius: SportEnergyRadius.mdAll,
                border: Border.all(color: SportEnergyColors.outline),
                color: SportEnergyColors.surface,
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    CataloguePage.cataloguePages[i],
                    fit: BoxFit.cover,
                    alignment: Alignment.topCenter,
                    errorBuilder: (_, __, ___) => const Center(
                      child: Icon(
                        Icons.broken_image_outlined,
                        color: SportEnergyColors.textSecondary,
                      ),
                    ),
                  ),
                  Positioned(
                    left: 8,
                    bottom: 8,
                    child: StatusBadge(
                      label: '${i + 1}',
                      color: SportEnergyColors.lime,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Lecteur intégré du catalogue : défilement horizontal page par page,
/// zoom par pincement, compteur et accès au partage du PDF.
class CatalogueReaderPage extends StatefulWidget {
  final int initialPage;

  const CatalogueReaderPage({super.key, this.initialPage = 0});

  @override
  State<CatalogueReaderPage> createState() => _CatalogueReaderPageState();
}

class _CatalogueReaderPageState extends State<CatalogueReaderPage> {
  late final PageController _controller;
  late int _current;

  @override
  void initState() {
    super.initState();
    _current = widget.initialPage.clamp(
      0,
      CataloguePage.cataloguePages.length - 1,
    );
    _controller = PageController(initialPage: _current);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final total = CataloguePage.cataloguePages.length;
    return Scaffold(
      backgroundColor: SportEnergyColors.background,
      appBar: AppBar(
        title: const Text('Catalogue officiel'),
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Text(
                '${_current + 1} / $total',
                style: SportEnergyTextStyles.label,
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: PageView.builder(
              controller: _controller,
              itemCount: total,
              onPageChanged: (i) => setState(() => _current = i),
              itemBuilder: (context, i) {
                return InteractiveViewer(
                  maxScale: 4,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: ClipRRect(
                      borderRadius: SportEnergyRadius.mdAll,
                      child: Image.asset(
                        CataloguePage.cataloguePages[i],
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const ErrorState(
                          message: 'Page du catalogue indisponible.',
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          _ReaderDots(current: _current, total: total),
        ],
      ),
    );
  }
}

class _ReaderDots extends StatelessWidget {
  final int current;
  final int total;

  const _ReaderDots({required this.current, required this.total});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(total, (i) {
            final active = i == current;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: active ? 18 : 7,
              height: 7,
              decoration: BoxDecoration(
                color: active
                    ? SportEnergyColors.lime
                    : SportEnergyColors.surfaceElevated,
                borderRadius: BorderRadius.circular(4),
              ),
            );
          }),
        ),
      ),
    );
  }
}
