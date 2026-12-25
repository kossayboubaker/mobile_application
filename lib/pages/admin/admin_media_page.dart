import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../models/media_models.dart';
import '../../services/media_cache_service.dart';
import '../../services/media_playback_service.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';
import '../../widgets/common/sport_energy_ui.dart';

const _rightsStatuses = [
  'pending_verification',
  'permission_required',
  'authorized_for_download',
  'authorized_for_hosting',
  'authorized_for_reuse',
  'rejected',
  'metadata_only',
];

String _rightsLabel(String status) {
  switch (status) {
    case 'pending_verification':
      return 'À vérifier';
    case 'permission_required':
      return 'Permission requise';
    case 'authorized_for_download':
      return 'Téléchargement autorisé';
    case 'authorized_for_hosting':
      return 'Hébergement autorisé';
    case 'authorized_for_reuse':
      return 'Réutilisation autorisée';
    case 'rejected':
      return 'Rejeté';
    case 'metadata_only':
      return 'Métadonnées seules';
    default:
      return status;
  }
}

Color _rightsColor(String status) {
  switch (status) {
    case 'authorized_for_reuse':
      return SportEnergyColors.lime;
    case 'rejected':
      return SportEnergyColors.error;
    case 'permission_required':
      return SportEnergyColors.warning;
    case 'pending_verification':
      return SportEnergyColors.info;
    default:
      return SportEnergyColors.textSecondary;
  }
}

String _formatBytes(int bytes) {
  if (bytes <= 0) return '0 o';
  const units = ['o', 'Ko', 'Mo', 'Go'];
  var value = bytes.toDouble();
  var unit = 0;
  while (value >= 1024 && unit < units.length - 1) {
    value /= 1024;
    unit++;
  }
  return '${value.toStringAsFixed(unit == 0 ? 0 : 1)} ${units[unit]}';
}

/// Tableau de bord administrateur des médias cloud.
/// Réservé aux administrateurs via [RouteGuard.admin].
class AdminMediaPage extends StatefulWidget {
  const AdminMediaPage({super.key});

  @override
  State<AdminMediaPage> createState() => _AdminMediaPageState();
}

class _AdminMediaPageState extends State<AdminMediaPage> {
  final MediaCacheService _cache = MediaCacheService.instance;
  final TextEditingController _searchController = TextEditingController();

  CloudMediaDashboardStats? _stats;
  MediaCacheStats? _cacheStats;
  List<CloudMediaAdminRecord> _records = const [];
  bool _loading = true;
  String? _error;
  String? _rightsFilter;
  String? _categoryFilter;
  String? _creatorFilter;
  String? _uploadFilter;
  String? _verificationFilter;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final results = await Future.wait([
        MediaPlaybackService.adminDashboard(),
        MediaPlaybackService.adminList(
          q: _query,
          rightsStatus: _rightsFilter,
          category: _categoryFilter,
          creator: _creatorFilter,
          uploadStatus: _uploadFilter,
          verificationStatus: _verificationFilter,
        ),
      ]);
      MediaCacheStats? cacheStats;
      try {
        cacheStats = await _cache.stats();
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        _stats = results[0] as CloudMediaDashboardStats;
        _records = results[1] as List<CloudMediaAdminRecord>;
        _cacheStats = cacheStats;
        _loading = false;
      });
    } on MediaApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Tableau de bord média indisponible.';
      });
    }
  }

  void _notify(String message) {
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _openRights(CloudMediaAdminRecord record) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: SportEnergyColors.backgroundSecondary,
      builder: (_) => _RightsSheet(record: record),
    );
    if (saved == true) {
      _notify('Droits mis à jour.');
      await _load();
    }
  }

  Future<void> _toggleApproval(
    CloudMediaAdminRecord record, {
    required bool approve,
  }) async {
    try {
      if (approve) {
        await MediaPlaybackService.adminApprove(
          record.mediaId,
          approve: true,
          evidenceReference: record.evidenceReference,
        );
        _notify('Média approuvé pour la production.');
      } else {
        await MediaPlaybackService.adminApprove(
          record.mediaId,
          approve: false,
        );
        _notify('Approbation révoquée.');
      }
      await _load();
    } on MediaApiException catch (error) {
      _notify(error.message);
    } catch (_) {
      _notify('Action impossible pour le moment.');
    }
  }

  Future<void> _openUpload(CloudMediaAdminRecord record) async {
    final uploaded = await showDialog<bool>(
      context: context,
      builder: (_) => _UploadDialog(record: record),
    );
    if (uploaded == true) {
      _notify('Média téléversé et vérifié.');
      await _load();
    }
  }

  Future<void> _runPinterestDryRun() async {
    try {
      final report = await MediaPlaybackService.adminImportPinterest(
        dryRun: true,
      );
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (_) => AlertDialog(
          backgroundColor: SportEnergyColors.surface,
          title: const Text('Inventaire Pinterest — dry-run'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final pair in const [
                  ['totalCandidates', 'Candidats'],
                  ['pendingVerification', 'À vérifier'],
                  ['permissionRequired', 'Permission requise'],
                  ['authorized', 'Autorisés'],
                  ['createdRecords', 'Créés'],
                  ['mediaDownloaded', 'Téléchargés'],
                  ['mediaUploaded', 'Téléversés'],
                ])
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(pair[1]),
                        Text(
                          '${report[pair[0]] ?? '—'}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: SportEnergyColors.lime,
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 8),
                const Text(
                  'Aucune vidéo Pinterest n’est téléchargée ni téléversée '
                  'sans autorisation documentée.',
                  style: SportEnergyTextStyles.caption,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Fermer'),
            ),
          ],
        ),
      );
    } on MediaApiException catch (error) {
      _notify(error.message);
    } catch (_) {
      _notify('Dry-run indisponible.');
    }
  }

  Future<void> _openFilters() async {
    final categoryController = TextEditingController(text: _categoryFilter);
    final creatorController = TextEditingController(text: _creatorFilter);
    String? upload = _uploadFilter;
    String? verification = _verificationFilter;
    final applied = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: SportEnergyColors.backgroundSecondary,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: MediaQuery.of(context).viewInsets.bottom + 16,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Filtres média',
                  style: SportEnergyTextStyles.sectionTitle,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: categoryController,
                  decoration: const InputDecoration(labelText: 'Catégorie'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: creatorController,
                  decoration: const InputDecoration(labelText: 'Créateur'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String?>(
                  initialValue: upload,
                  decoration: const InputDecoration(
                    labelText: 'Statut de téléversement',
                  ),
                  items: const [
                    DropdownMenuItem(value: null, child: Text('Tous')),
                    DropdownMenuItem(
                      value: 'metadata_only',
                      child: Text('Métadonnées seules'),
                    ),
                    DropdownMenuItem(value: 'uploaded', child: Text('Téléversé')),
                    DropdownMenuItem(
                      value: 'production_ready',
                      child: Text('Prêt production'),
                    ),
                    DropdownMenuItem(value: 'failed', child: Text('Échec')),
                  ],
                  onChanged: (value) => setSheetState(() => upload = value),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String?>(
                  initialValue: verification,
                  decoration: const InputDecoration(
                    labelText: 'Vérification',
                  ),
                  items: const [
                    DropdownMenuItem(value: null, child: Text('Toutes')),
                    DropdownMenuItem(
                      value: 'approved',
                      child: Text('Approuvé'),
                    ),
                    DropdownMenuItem(
                      value: 'not_approved',
                      child: Text('Non approuvé'),
                    ),
                  ],
                  onChanged: (value) =>
                      setSheetState(() => verification = value),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(sheetContext, false),
                        child: const Text('Annuler'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: GradientActionButton(
                        label: 'Appliquer',
                        icon: Icons.filter_alt_rounded,
                        onPressed: () {
                          _categoryFilter =
                              categoryController.text.trim().isEmpty
                                  ? null
                                  : categoryController.text.trim();
                          _creatorFilter =
                              creatorController.text.trim().isEmpty
                                  ? null
                                  : creatorController.text.trim();
                          _uploadFilter = upload;
                          _verificationFilter = verification;
                          Navigator.pop(sheetContext, true);
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    categoryController.dispose();
    creatorController.dispose();
    if (applied == true) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final stats = _stats;
    return Scaffold(
      backgroundColor: SportEnergyColors.background,
      appBar: AppBar(
        title: const Text('Médias cloud'),
        actions: [
          IconButton(
            tooltip: 'Vérifier l’import Pinterest (dry-run)',
            icon: const Icon(Icons.fact_check_outlined),
            onPressed: _runPinterestDryRun,
          ),
          IconButton(
            tooltip: 'Filtres',
            icon: const Icon(Icons.filter_alt_outlined),
            onPressed: _openFilters,
          ),
          IconButton(
            tooltip: 'Rafraîchir',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _load,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: TextField(
              controller: _searchController,
              style: const TextStyle(color: SportEnergyColors.textPrimary),
              textInputAction: TextInputAction.search,
              onSubmitted: (value) {
                _query = value.trim();
                _load();
              },
              decoration: InputDecoration(
                hintText: 'Rechercher titre, ID, créateur...',
                prefixIcon: const Icon(
                  Icons.search,
                  color: SportEnergyColors.lime,
                ),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchController.clear();
                    _query = '';
                    _load();
                  },
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  _filterChip('Tous', null),
                  for (final status in _rightsStatuses)
                    _filterChip(_rightsLabel(status), status),
                ],
              ),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: SportEnergyColors.lime,
                    ),
                  )
                : _error != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.cloud_off_rounded,
                                color: SportEnergyColors.warning,
                                size: 42,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                _error!,
                                textAlign: TextAlign.center,
                                style: SportEnergyTextStyles.bodyMuted,
                              ),
                              const SizedBox(height: 8),
                              TextButton(
                                onPressed: _load,
                                child: const Text('Réessayer'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : RefreshIndicator(
                        color: SportEnergyColors.lime,
                        onRefresh: _load,
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                          children: [
                            if (stats != null) _buildMetrics(stats),
                            if (stats != null &&
                                stats.byCategory.isNotEmpty) ...[
                              const SizedBox(height: 16),
                              _buildCategoryDistribution(stats),
                            ],
                            if (_cacheStats != null) ...[
                              const SizedBox(height: 16),
                              _buildCacheStats(_cacheStats!),
                            ],
                            const SizedBox(height: 18),
                            SectionHeader(
                              title:
                                  'Bibliothèque (${_records.length})',
                            ),
                            const SizedBox(height: 8),
                            if (_records.isEmpty)
                              const EmptyState(
                                icon: Icons.video_library_outlined,
                                title: 'Aucun média',
                                subtitle:
                                    'Aucun enregistrement ne correspond aux '
                                    'filtres sélectionnés.',
                              )
                            else
                              for (final record in _records)
                                _buildRecord(record),
                          ],
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _filterChip(String label, String? status) {
    final selected = _rightsFilter == status;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) {
          setState(() => _rightsFilter = status);
          _load();
        },
        selectedColor: SportEnergyColors.lime,
        checkmarkColor: SportEnergyColors.onLime,
        backgroundColor: SportEnergyColors.surface,
        labelStyle: TextStyle(
          color: selected
              ? SportEnergyColors.onLime
              : SportEnergyColors.textPrimary,
          fontWeight: selected ? FontWeight.bold : FontWeight.normal,
        ),
        side: BorderSide(
          color: selected ? SportEnergyColors.lime : SportEnergyColors.outline,
        ),
      ),
    );
  }

  Widget _buildMetrics(CloudMediaDashboardStats stats) {
    final cards = [
      _MetricCard(
        label: 'Total médias',
        value: '${stats.totalRecords}',
        icon: Icons.video_library_rounded,
        color: SportEnergyColors.info,
      ),
      _MetricCard(
        label: 'Autorisés',
        value: '${stats.authorizedVideos}',
        icon: Icons.verified_rounded,
        color: SportEnergyColors.lime,
      ),
      _MetricCard(
        label: 'Approuvés prod.',
        value: '${stats.productionApproved}',
        icon: Icons.verified_user_rounded,
        color: SportEnergyColors.emerald,
      ),
      _MetricCard(
        label: 'À vérifier',
        value: '${stats.pendingVerification}',
        icon: Icons.pending_actions_rounded,
        color: SportEnergyColors.info,
      ),
      _MetricCard(
        label: 'Permission requise',
        value: '${stats.permissionRequired}',
        icon: Icons.gavel_rounded,
        color: SportEnergyColors.warning,
      ),
      _MetricCard(
        label: 'Rejetés',
        value: '${stats.rejected}',
        icon: Icons.block_rounded,
        color: SportEnergyColors.error,
      ),
      _MetricCard(
        label: 'Téléversés',
        value: '${stats.uploadedMedia}',
        icon: Icons.cloud_upload_rounded,
        color: SportEnergyColors.violet,
      ),
      _MetricCard(
        label: 'Échecs migration',
        value: '${stats.migrationFailures}',
        icon: Icons.error_outline_rounded,
        color: SportEnergyColors.error,
      ),
      _MetricCard(
        label: 'Stockage utilisé',
        value: _formatBytes(stats.storageUsedBytes),
        icon: Icons.storage_rounded,
        color: SportEnergyColors.lime,
      ),
      _MetricCard(
        label: 'Budget stockage',
        value: _formatBytes(stats.storageBudgetBytes),
        icon: Icons.account_balance_wallet_outlined,
        color: SportEnergyColors.textSecondary,
      ),
    ];
    final ratio = stats.storageBudgetBytes > 0
        ? stats.storageUsedBytes / stats.storageBudgetBytes
        : 0.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final width = (constraints.maxWidth - 10) / 2;
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final card in cards)
                  SizedBox(width: width, child: card),
              ],
            );
          },
        ),
        const SizedBox(height: 10),
        SportEnergyCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Consommation stockage mensuelle',
                    style: SportEnergyTextStyles.caption,
                  ),
                  Text(
                    '${(ratio * 100).clamp(0, 999).toStringAsFixed(1)} %',
                    style: const TextStyle(
                      color: SportEnergyColors.lime,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: ratio.clamp(0.0, 1.0),
                  minHeight: 8,
                  backgroundColor: SportEnergyColors.outline,
                  color: ratio >= 0.8
                      ? SportEnergyColors.error
                      : SportEnergyColors.lime,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Égress estimé : ${_formatBytes(stats.egressUsedBytes)} / '
                '${_formatBytes(stats.egressBudgetBytes)}',
                style: SportEnergyTextStyles.caption,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryDistribution(CloudMediaDashboardStats stats) {
    final maxCount = stats.byCategory
        .map((e) => e.value)
        .fold<int>(1, (a, b) => a > b ? a : b);
    return SportEnergyCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Répartition par catégorie',
            style: SportEnergyTextStyles.cardTitle,
          ),
          const SizedBox(height: 10),
          for (final entry in stats.byCategory.take(8))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  SizedBox(
                    width: 110,
                    child: Text(
                      entry.key.isEmpty ? 'Général' : entry.key,
                      style: SportEnergyTextStyles.caption,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: entry.value / maxCount,
                        minHeight: 7,
                        backgroundColor: SportEnergyColors.outline,
                        color: SportEnergyColors.lime,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 32,
                    child: Text(
                      '${entry.value}',
                      textAlign: TextAlign.right,
                      style: SportEnergyTextStyles.caption,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCacheStats(MediaCacheStats stats) {
    return SportEnergyCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Cache local du téléphone',
            style: SportEnergyTextStyles.cardTitle,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              StatusBadge(
                label:
                    'Vidéos ${_formatBytes(stats.mediaBytes)} / ${_formatBytes(stats.mediaBudgetBytes)}',
                icon: Icons.sd_storage_outlined,
                color: SportEnergyColors.lime,
              ),
              StatusBadge(
                label:
                    'Miniatures ${_formatBytes(stats.thumbnailBytes)} / ${_formatBytes(stats.thumbnailBudgetBytes)}',
                icon: Icons.image_outlined,
                color: SportEnergyColors.info,
              ),
              StatusBadge(
                label: '${stats.entryCount} entrée(s)',
                icon: Icons.inventory_2_outlined,
                color: SportEnergyColors.textSecondary,
              ),
              StatusBadge(
                label: '${stats.pinnedCount} hors ligne épinglé(s)',
                icon: Icons.offline_pin_rounded,
                color: SportEnergyColors.emerald,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRecord(CloudMediaAdminRecord record) {
    final rightsColor = _rightsColor(record.rightsStatus);
    return SportEnergyCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      record.title.isEmpty ? 'Sans titre' : record.title,
                      style: SportEnergyTextStyles.cardTitle.copyWith(
                        fontSize: 15,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${record.mediaId} • exercice ${record.exerciseId} • v${record.version}',
                      style: SportEnergyTextStyles.caption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusBadge(
                label: _rightsLabel(record.rightsStatus),
                color: rightsColor,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (record.category.isNotEmpty)
                StatusBadge(
                  label: record.category,
                  icon: Icons.category_outlined,
                  color: SportEnergyColors.info,
                ),
              if (record.creatorName.isNotEmpty)
                StatusBadge(
                  label: record.creatorName,
                  icon: Icons.person_outline,
                  color: SportEnergyColors.textSecondary,
                ),
              StatusBadge(
                label: record.productionApproved
                    ? 'Approuvé'
                    : 'Non approuvé',
                icon: record.productionApproved
                    ? Icons.verified_rounded
                    : Icons.hourglass_empty_rounded,
                color: record.productionApproved
                    ? SportEnergyColors.lime
                    : SportEnergyColors.warning,
              ),
              StatusBadge(
                label: record.hasStorage
                    ? 'Stocké (${_formatBytes(record.fileSize)})'
                    : 'Métadonnées seules',
                icon: record.hasStorage
                    ? Icons.cloud_done_outlined
                    : Icons.description_outlined,
                color: record.hasStorage
                    ? SportEnergyColors.emerald
                    : SportEnergyColors.textSecondary,
              ),
              if (record.sourceType.isNotEmpty)
                StatusBadge(
                  label: record.sourceType,
                  icon: Icons.source_outlined,
                  color: SportEnergyColors.violet,
                ),
            ],
          ),
          if (record.rightsGateReason != null &&
              record.rightsGateReason != 'media_not_found') ...[
            const SizedBox(height: 8),
            Text(
              'Verrou lecture : ${record.rightsGateReason}',
              style: SportEnergyTextStyles.caption.copyWith(
                color: SportEnergyColors.warning,
              ),
            ),
          ],
          if (record.contactAttempts.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              '${record.contactAttempts.length} tentative(s) de contact enregistrée(s)',
              style: SportEnergyTextStyles.caption,
            ),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () => _openRights(record),
                icon: const Icon(Icons.gavel_rounded, size: 17),
                label: const Text('Droits'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: SportEnergyColors.lime,
                  side: const BorderSide(color: SportEnergyColors.outline),
                ),
              ),
              if (!record.productionApproved)
                OutlinedButton.icon(
                  onPressed: () =>
                      _toggleApproval(record, approve: true),
                  icon: const Icon(Icons.verified_rounded, size: 17),
                  label: const Text('Approuver'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: SportEnergyColors.emerald,
                    side: const BorderSide(color: SportEnergyColors.outline),
                  ),
                )
              else
                OutlinedButton.icon(
                  onPressed: () =>
                      _toggleApproval(record, approve: false),
                  icon: const Icon(Icons.unpublished_outlined, size: 17),
                  label: const Text('Révoquer'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: SportEnergyColors.warning,
                    side: const BorderSide(color: SportEnergyColors.outline),
                  ),
                ),
              if (!record.productionApproved)
                OutlinedButton.icon(
                  onPressed: () => _openUpload(record),
                  icon: const Icon(Icons.cloud_upload_outlined, size: 17),
                  label: const Text('Téléverser'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: SportEnergyColors.info,
                    side: const BorderSide(color: SportEnergyColors.outline),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return SportEnergyCard(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 20, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: SportEnergyColors.textPrimary,
                  ),
                ),
                Text(
                  label,
                  style: SportEnergyTextStyles.caption,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RightsSheet extends StatefulWidget {
  final CloudMediaAdminRecord record;

  const _RightsSheet({required this.record});

  @override
  State<_RightsSheet> createState() => _RightsSheetState();
}

class _RightsSheetState extends State<_RightsSheet> {
  late String _status;
  late bool _download;
  late bool _hosting;
  late bool _distribution;
  late bool _commercial;
  late bool _commercialRequired;
  late bool _offline;
  late TextEditingController _evidence;
  late TextEditingController _verifiedAt;
  late TextEditingController _expiration;
  late TextEditingController _contactSummary;
  String _contactChannel = 'email';
  String _contactOutcome = 'pending';
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final r = widget.record;
    _status = _rightsStatuses.contains(r.rightsStatus)
        ? r.rightsStatus
        : 'pending_verification';
    final uses = r.authorizedUses.toSet();
    _download = uses.contains('download');
    _hosting = uses.contains('hosting');
    _distribution = uses.contains('distribution');
    _commercial = uses.contains('commercial');
    _commercialRequired = !uses.contains('commercial');
    _offline = false;
    _evidence = TextEditingController(text: r.evidenceReference ?? '');
    _verifiedAt = TextEditingController(
      text: r.verifiedAt == null
          ? ''
          : r.verifiedAt!.toUtc().toIso8601String().split('T').first,
    );
    _expiration = TextEditingController();
    _contactSummary = TextEditingController();
  }

  @override
  void dispose() {
    _evidence.dispose();
    _verifiedAt.dispose();
    _expiration.dispose();
    _contactSummary.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    final uses = <String>{
      if (_download) 'download',
      if (_hosting) ...['hosting', 'streaming'],
      if (_distribution) 'distribution',
      if (_commercial) 'commercial',
      if (_download && _hosting) 'reuse',
    }.toList();
    final payload = <String, dynamic>{
      'rightsStatus': _status,
      'downloadPermission': _download,
      'hostingPermission': _hosting,
      'distributionPermission': _distribution,
      'commercialPermission': _commercial,
      'commercialRequired': _commercialRequired,
      'offlineDownloadPermission': _offline,
      'authorizedUses': uses,
      'evidenceReference':
          _evidence.text.trim().isEmpty ? null : _evidence.text.trim(),
      'verifiedAt':
          _verifiedAt.text.trim().isEmpty ? null : _verifiedAt.text.trim(),
      'expirationDate':
          _expiration.text.trim().isEmpty ? null : _expiration.text.trim(),
      if (_contactSummary.text.trim().isNotEmpty)
        'contactAttempt': {
          'channel': _contactChannel,
          'summary': _contactSummary.text.trim(),
          'outcome': _contactOutcome,
        },
    };
    try {
      await MediaPlaybackService.adminRecordRights(
        widget.record.mediaId,
        payload,
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } on MediaApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Enregistrement des droits impossible.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final record = widget.record;
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Droits — ${record.title.isEmpty ? record.mediaId : record.title}',
              style: SportEnergyTextStyles.sectionTitle,
            ),
            const SizedBox(height: 4),
            if (record.sourceUrl.isNotEmpty)
              SelectableText(
                'Source : ${record.sourceUrl}',
                style: SportEnergyTextStyles.caption,
              ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _status,
              decoration: const InputDecoration(labelText: 'Statut des droits'),
              items: [
                for (final status in _rightsStatuses)
                  DropdownMenuItem(
                    value: status,
                    child: Text(_rightsLabel(status)),
                  ),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _status = value);
              },
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _evidence,
              decoration: const InputDecoration(
                labelText: 'Référence de preuve (contrat, email, licence)',
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _verifiedAt,
                    decoration: const InputDecoration(
                      labelText: 'Vérifié le (AAAA-MM-JJ)',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _expiration,
                    decoration: const InputDecoration(
                      labelText: 'Expiration (optionnel)',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            _check('Téléchargement autorisé', _download,
                (v) => setState(() => _download = v)),
            _check('Hébergement autorisé', _hosting,
                (v) => setState(() => _hosting = v)),
            _check('Distribution autorisée', _distribution,
                (v) => setState(() => _distribution = v)),
            _check('Usage commercial autorisé', _commercial,
                (v) => setState(() => _commercial = v)),
            _check(
              'Usage commercial requis pour la publication',
              _commercialRequired,
              (v) => setState(() => _commercialRequired = v),
            ),
            _check('Téléchargement hors ligne autorisé', _offline,
                (v) => setState(() => _offline = v)),
            const SizedBox(height: 10),
            const Text(
              'Tentative de contact (optionnel)',
              style: SportEnergyTextStyles.cardTitle,
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _contactChannel,
                    decoration: const InputDecoration(labelText: 'Canal'),
                    items: const [
                      DropdownMenuItem(value: 'email', child: Text('Email')),
                      DropdownMenuItem(
                        value: 'instagram',
                        child: Text('Instagram'),
                      ),
                      DropdownMenuItem(
                        value: 'pinterest',
                        child: Text('Pinterest'),
                      ),
                      DropdownMenuItem(value: 'phone', child: Text('Téléphone')),
                      DropdownMenuItem(value: 'other', child: Text('Autre')),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _contactChannel = value);
                      }
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _contactOutcome,
                    decoration: const InputDecoration(labelText: 'Résultat'),
                    items: const [
                      DropdownMenuItem(
                        value: 'pending',
                        child: Text('En attente'),
                      ),
                      DropdownMenuItem(
                        value: 'granted',
                        child: Text('Accordé'),
                      ),
                      DropdownMenuItem(
                        value: 'denied',
                        child: Text('Refusé'),
                      ),
                      DropdownMenuItem(
                        value: 'no_response',
                        child: Text('Sans réponse'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _contactOutcome = value);
                      }
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _contactSummary,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Résumé de la tentative de contact',
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Un statut « autorisé » ne suffit pas : preuve, date de '
              'vérification et permissions complètes sont contrôlées par le '
              'serveur avant toute lecture.',
              style: SportEnergyTextStyles.caption,
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: const TextStyle(color: SportEnergyColors.error),
              ),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _saving ? null : () => Navigator.pop(context),
                    child: const Text('Annuler'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GradientActionButton(
                    label: _saving ? 'Enregistrement...' : 'Enregistrer',
                    icon: Icons.save_outlined,
                    onPressed: _saving ? null : _save,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (record.verificationHistory.isNotEmpty)
              Text(
                '${record.verificationHistory.length} entrée(s) d’historique de vérification',
                style: SportEnergyTextStyles.caption,
              ),
          ],
        ),
      ),
    );
  }

  Widget _check(String label, bool value, ValueChanged<bool> onChanged) {
    return CheckboxListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      value: value,
      onChanged: (v) => onChanged(v ?? false),
      title: Text(label, style: SportEnergyTextStyles.body),
      activeColor: SportEnergyColors.lime,
      checkColor: SportEnergyColors.onLime,
      controlAffinity: ListTileControlAffinity.leading,
    );
  }
}

class _UploadDialog extends StatefulWidget {
  final CloudMediaAdminRecord record;

  const _UploadDialog({required this.record});

  @override
  State<_UploadDialog> createState() => _UploadDialogState();
}

class _UploadDialogState extends State<_UploadDialog> {
  final _pathController = TextEditingController();
  final _thumbController = TextEditingController();
  String _quality = '720p';
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _pathController.dispose();
    _thumbController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final path = _pathController.text.trim();
    if (path.isEmpty) {
      setState(() => _error = 'Indiquez le chemin du fichier MP4.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final file = File(path);
      if (!await file.exists()) {
        setState(() {
          _busy = false;
          _error = 'Fichier introuvable.';
        });
        return;
      }
      final bytes = await file.readAsBytes();
      List<int>? thumbBytes;
      String? thumbName;
      final thumbPath = _thumbController.text.trim();
      if (thumbPath.isNotEmpty) {
        final thumbFile = File(thumbPath);
        if (await thumbFile.exists()) {
          thumbBytes = await thumbFile.readAsBytes();
          thumbName = thumbFile.uri.pathSegments.last;
        }
      }
      await MediaPlaybackService.adminUpload(
        widget.record.mediaId,
        fileBytes: bytes,
        fileName: file.uri.pathSegments.last,
        thumbnailBytes: thumbBytes,
        thumbnailName: thumbName,
        quality: _quality,
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } on MediaApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Téléversement impossible.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: SportEnergyColors.surface,
      title: const Text('Téléverser un média autorisé'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.record.mediaId,
              style: SportEnergyTextStyles.caption,
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _pathController,
              decoration: const InputDecoration(
                labelText: 'Chemin local du fichier MP4',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _thumbController,
              decoration: const InputDecoration(
                labelText: 'Miniature (chemin optionnel)',
              ),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: _quality,
              decoration: const InputDecoration(labelText: 'Qualité'),
              items: const [
                DropdownMenuItem(value: '480p', child: Text('480p')),
                DropdownMenuItem(value: '720p', child: Text('720p')),
                DropdownMenuItem(value: '1080p', child: Text('1080p')),
                DropdownMenuItem(value: 'source', child: Text('Source')),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _quality = value);
              },
            ),
            const SizedBox(height: 8),
            const Text(
              'Le serveur vérifie les droits, le type MIME, la taille, le '
              'SHA-256 et l’objet B2 avant d’enregistrer le média.',
              style: SportEnergyTextStyles.caption,
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: const TextStyle(color: SportEnergyColors.error),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        TextButton(
          onPressed: _busy ? null : _submit,
          child: Text(_busy ? 'Téléversement...' : 'Téléverser'),
        ),
      ],
    );
  }
}
