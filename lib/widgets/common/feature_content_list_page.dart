import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/feature_content.dart';
import '../../services/feature_content_repository.dart';
import '../../theme/sport_energy_colors.dart';
import '../../widgets/common/sport_energy_ui.dart';
import 'sport_image.dart';
import 'video_player_widget.dart';

class FeatureContentListPage extends StatefulWidget {
  final String feature;
  final String title;

  const FeatureContentListPage({
    super.key,
    required this.feature,
    required this.title,
  });

  @override
  State<FeatureContentListPage> createState() => _FeatureContentListPageState();
}

class _FeatureContentListPageState extends State<FeatureContentListPage> {
  late Future<List<_FeatureCardContent>> _content;

  @override
  void initState() {
    super.initState();
    _content = _load();
  }

  Future<List<_FeatureCardContent>> _load() async {
    final records = await const FeatureContentRepository().loadPublished(
      feature: widget.feature,
    );
    return records.map(_FeatureCardContent.fromRecord).toList(growable: false);
  }

  void _retry() {
    setState(() => _content = _load());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SportEnergyColors.background,
      appBar: AppBar(title: Text(widget.title)),
      body: FutureBuilder<List<_FeatureCardContent>>(
        future: _content,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return ErrorState(
              message: 'Le contenu de cette fonctionnalité est indisponible.',
              onRetry: _retry,
            );
          }
          final items = snapshot.data ?? const <_FeatureCardContent>[];
          if (items.isEmpty) {
            return const EmptyState(
              icon: Icons.article_outlined,
              title: 'Aucun contenu publié',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) =>
                _FeatureContentCard(content: items[index]),
          );
        },
      ),
    );
  }
}

class _FeatureCardContent {
  final String title;
  final String description;
  final String body;
  final List<String> details;
  final _RemoteMedia? image;
  final _RemoteMedia? video;

  const _FeatureCardContent({
    required this.title,
    required this.description,
    required this.body,
    required this.details,
    required this.image,
    required this.video,
  });

  factory _FeatureCardContent.fromRecord(FeatureContentRecord record) {
    final payload = record.payload;
    String readText(String key) {
      final value = payload[key];
      if (value == null) return '';
      if (value is! String) {
        throw FormatException('Le champ "$key" doit être du texte.');
      }
      return value.trim();
    }

    final title = readText('title');
    final description = readText('description');
    final body = readText('body');
    final rawDetails = payload['details'];
    final details = <String>[];
    if (rawDetails != null) {
      if (rawDetails is! List) {
        throw const FormatException('La liste de détails est invalide.');
      }
      for (final item in rawDetails) {
        if (item is! String) {
          throw const FormatException('La liste de détails est invalide.');
        }
        details.add(item);
      }
    }
    if (title.isEmpty || (description.isEmpty && body.isEmpty)) {
      throw const FormatException(
        'Chaque fiche doit contenir un titre et un texte descriptif.',
      );
    }
    return _FeatureCardContent(
      title: title,
      description: description,
      body: body,
      details: details,
      image: _RemoteMedia.tryParse(payload['image'], image: true),
      video: _RemoteMedia.tryParse(payload['video'], image: false),
    );
  }
}

class _RemoteMedia {
  final String url;
  final String license;
  final String licenseUrl;
  final String attribution;
  final String altText;

  const _RemoteMedia({
    required this.url,
    required this.license,
    required this.licenseUrl,
    required this.attribution,
    required this.altText,
  });

  static _RemoteMedia? tryParse(Object? value, {required bool image}) {
    if (value == null) return null;
    if (value is! Map) {
      throw const FormatException('Les métadonnées média sont invalides.');
    }
    final data = Map<String, Object?>.from(value);
    final url = data['url'];
    final license = data['license'];
    final licenseUrl = data['licenseUrl'];
    final attribution = data['attribution'];
    final altText = data['altText'];
    if (url is! String ||
        license is! String ||
        licenseUrl is! String ||
        attribution is! String ||
        altText is! String ||
        license.trim().isEmpty ||
        attribution.trim().isEmpty ||
        (image && altText.trim().isEmpty)) {
      throw const FormatException(
        'Un média publié doit inclure son URL, sa licence et son attribution.',
      );
    }
    final uri = Uri.tryParse(url);
    final licenseUri = Uri.tryParse(licenseUrl);
    if (uri?.scheme != 'https' ||
        uri?.host.isEmpty != false ||
        licenseUri?.scheme != 'https' ||
        licenseUri?.host.isEmpty != false) {
      throw const FormatException('Les URLs média doivent utiliser HTTPS.');
    }
    return _RemoteMedia(
      url: uri.toString(),
      license: license.trim(),
      licenseUrl: licenseUri.toString(),
      attribution: attribution.trim(),
      altText: altText.trim(),
    );
  }
}

class _FeatureContentCard extends StatelessWidget {
  final _FeatureCardContent content;

  const _FeatureContentCard({required this.content});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: SportEnergyColors.surface,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (content.image case final image?)
            Semantics(
              image: true,
              label: image.altText,
              child: SportImage(
                imageUrl: image.url,
                width: double.infinity,
                height: 190,
                fallbackIcon: Icons.image_not_supported_outlined,
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  content.title,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                if (content.description.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(content.description),
                ],
                if (content.body.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    content.body,
                    style: const TextStyle(
                      color: SportEnergyColors.textSecondary,
                    ),
                  ),
                ],
                for (final detail in content.details)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text('• $detail'),
                  ),
                if (content.image case final image?) ...[
                  const SizedBox(height: 8),
                  _MediaAttribution(media: image),
                ],
                if (content.video case final video?) ...[
                  const SizedBox(height: 12),
                  VideoPlayerWidget(videoUrl: video.url),
                  const SizedBox(height: 6),
                  _MediaAttribution(media: video),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MediaAttribution extends StatelessWidget {
  final _RemoteMedia media;

  const _MediaAttribution({required this.media});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => _openLicense(context),
      child: Text(
        '${media.attribution} • ${media.license}',
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: SportEnergyColors.textSecondary,
          decoration: TextDecoration.underline,
        ),
      ),
    );
  }

  Future<void> _openLicense(BuildContext context) async {
    try {
      final opened = await launchUrl(
        Uri.parse(media.licenseUrl),
        mode: LaunchMode.externalApplication,
      );
      if (!opened && context.mounted) _showLinkError(context);
    } on Exception catch (error) {
      debugPrint('Failed to open media license: $error');
      if (context.mounted) _showLinkError(context);
    }
  }

  void _showLinkError(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Impossible d’ouvrir la licence.')),
    );
  }
}
