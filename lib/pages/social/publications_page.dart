import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/publication.dart';
import '../../providers/auth_provider.dart';
import '../../services/publication_service.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';
import '../../widgets/common/sport_energy_ui.dart';
import '../../widgets/common/sport_image.dart';

class PublicationsPage extends StatefulWidget {
  const PublicationsPage({super.key});

  @override
  State<PublicationsPage> createState() => _PublicationsPageState();
}

class _PublicationsPageState extends State<PublicationsPage> {
  final PublicationService _service = PublicationService();
  final TextEditingController _contentController = TextEditingController();
  final TextEditingController _tagsController = TextEditingController();
  final Map<String, List<PublicationComment>> _comments = {};
  final Map<String, TextEditingController> _commentControllers = {};
  final Set<String> _commentsLoading = {};
  final Set<String> _expandedComments = {};

  List<Publication> _publications = const [];
  bool _loading = true;
  bool _publishing = false;
  String? _error;
  String? _composerError;

  @override
  void initState() {
    super.initState();
    _loadFeed();
  }

  @override
  void dispose() {
    _contentController.dispose();
    _tagsController.dispose();
    for (final controller in _commentControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _loadFeed() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await _service.fetchFeed(limit: 50);
      if (!mounted) return;
      setState(() {
        _publications = items;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'Impossible de charger les publications.';
        _loading = false;
      });
    }
  }

  Future<void> _publish() async {
    final content = _contentController.text.trim();
    if (content.isEmpty) {
      setState(() => _composerError = 'Écris un message avant de publier.');
      return;
    }
    if (content.length > 2000) {
      setState(() => _composerError = 'Maximum 2000 caractères.');
      return;
    }
    final tags = _tagsController.text
        .split(RegExp(r'[,\s]+'))
        .map((tag) => tag.replaceAll('#', '').trim())
        .where((tag) => tag.isNotEmpty)
        .take(5)
        .toList();
    setState(() {
      _publishing = true;
      _composerError = null;
    });
    try {
      final created = await _service.create(content: content, tags: tags);
      if (!mounted) return;
      setState(() {
        _publications = [created, ..._publications];
        _publishing = false;
        _contentController.clear();
        _tagsController.clear();
      });
      FocusScope.of(context).unfocus();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _publishing = false;
        _composerError = 'Publication impossible. Vérifie ta connexion.';
      });
    }
  }

  Future<void> _toggleLike(Publication publication) async {
    final auth = context.read<AuthProvider>();
    if (!auth.isAuthenticated) {
      _showSnack('Connecte-toi pour aimer une publication.');
      return;
    }
    try {
      final (likesCount, liked) = await _service.toggleLike(publication.id);
      if (!mounted) return;
      setState(() {
        _publications = _publications
            .map((item) => item.id == publication.id
                ? item.copyWith(likesCount: likesCount, likedByMe: liked)
                : item)
            .toList();
      });
    } catch (_) {
      if (mounted) _showSnack('Action impossible pour le moment.');
    }
  }

  Future<void> _toggleComments(Publication publication) async {
    final id = publication.id;
    if (_expandedComments.contains(id)) {
      setState(() => _expandedComments.remove(id));
      return;
    }
    setState(() => _expandedComments.add(id));
    if (_comments.containsKey(id) || _commentsLoading.contains(id)) return;
    setState(() => _commentsLoading.add(id));
    try {
      final comments = await _service.fetchComments(id);
      if (!mounted) return;
      setState(() {
        _comments[id] = comments;
        _commentsLoading.remove(id);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _commentsLoading.remove(id));
      _showSnack('Commentaires indisponibles.');
    }
  }

  Future<void> _addComment(Publication publication) async {
    final auth = context.read<AuthProvider>();
    if (!auth.isAuthenticated) {
      _showSnack('Connecte-toi pour commenter.');
      return;
    }
    final controller = _commentControllers.putIfAbsent(
      publication.id,
      TextEditingController.new,
    );
    final text = controller.text.trim();
    if (text.isEmpty) return;
    try {
      final comment = await _service.addComment(publication.id, text);
      if (!mounted) return;
      controller.clear();
      setState(() {
        _comments[publication.id] = [
          ...?_comments[publication.id],
          comment,
        ];
        _publications = _publications
            .map((item) => item.id == publication.id
                ? item.copyWith(commentsCount: item.commentsCount + 1)
                : item)
            .toList();
      });
    } catch (_) {
      if (mounted) _showSnack('Commentaire impossible pour le moment.');
    }
  }

  Future<void> _delete(Publication publication) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: SportEnergyColors.surface,
        title: const Text('Supprimer la publication ?'),
        content: const Text('Cette action est irréversible.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _service.delete(publication.id);
      if (!mounted) return;
      setState(() {
        _publications =
            _publications.where((item) => item.id != publication.id).toList();
      });
    } catch (_) {
      if (mounted) _showSnack('Suppression impossible.');
    }
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  String _timeAgo(DateTime date) {
    final difference = DateTime.now().difference(date);
    if (difference.inMinutes < 1) return "à l'instant";
    if (difference.inHours < 1) return 'il y a ${difference.inMinutes} min';
    if (difference.inDays < 1) return 'il y a ${difference.inHours} h';
    if (difference.inDays < 7) return 'il y a ${difference.inDays} j';
    final d = date.toLocal();
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    if (parts.isEmpty) return 'SE';
    final first = parts.first[0];
    final last = parts.length > 1 ? parts.last[0] : '';
    return (first + last).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      backgroundColor: SportEnergyColors.background,
      appBar: AppBar(
        title: const Text('Publications'),
        actions: [
          IconButton(
            tooltip: 'Rafraîchir',
            onPressed: _loading ? null : _loadFeed,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadFeed,
        color: SportEnergyColors.onLime,
        backgroundColor: SportEnergyColors.lime,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            if (auth.isAuthenticated) _buildComposer(auth),
            if (!auth.isAuthenticated)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  'Connecte-toi pour publier, aimer et commenter.',
                  style: SportEnergyTextStyles.bodyMuted,
                ),
              ),
            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(
                  child: CircularProgressIndicator(
                    color: SportEnergyColors.lime,
                  ),
                ),
              )
            else if (_error != null)
              _buildError()
            else if (_publications.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: EmptyState(
                  icon: Icons.dynamic_feed_outlined,
                  title: 'Aucune publication',
                  subtitle: 'Sois le premier à partager une séance.',
                ),
              )
            else
              ..._publications.map(_buildPublication),
          ],
        ),
      ),
    );
  }

  Widget _buildComposer(AuthProvider auth) {
    return SportEnergyCard(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: SportEnergyColors.lime.withValues(alpha: 0.18),
                child: Text(
                  _initials(
                    '${auth.user?.prenom ?? ''} ${auth.user?.nom ?? ''}',
                  ),
                  style: const TextStyle(
                    color: SportEnergyColors.lime,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Partage ta séance ou tes conseils',
                  style: SportEnergyTextStyles.cardTitle,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _contentController,
            maxLines: 3,
            maxLength: 2000,
            style: const TextStyle(color: SportEnergyColors.textPrimary),
            decoration: const InputDecoration(
              hintText: 'Écris quelque chose...',
              counterText: '',
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _tagsController,
            style: const TextStyle(color: SportEnergyColors.textPrimary),
            decoration: const InputDecoration(
              hintText: 'Tags (max 5, séparés par des virgules)',
              prefixIcon: Icon(Icons.tag, size: 18),
            ),
          ),
          if (_composerError != null) ...[
            const SizedBox(height: 8),
            Text(
              _composerError!,
              style: const TextStyle(color: SportEnergyColors.error),
            ),
          ],
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _publishing ? null : _publish,
              icon: _publishing
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send_rounded),
              label: const Text('Publier'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildError() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          const Icon(Icons.cloud_off, color: SportEnergyColors.error, size: 40),
          const SizedBox(height: 10),
          Text(
            _error!,
            textAlign: TextAlign.center,
            style: SportEnergyTextStyles.bodyMuted,
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: _loadFeed,
            child: const Text('Réessayer'),
          ),
        ],
      ),
    );
  }

  Widget _buildPublication(Publication publication) {
    final comments = _comments[publication.id] ?? const <PublicationComment>[];
    final expanded = _expandedComments.contains(publication.id);
    final commentController = _commentControllers.putIfAbsent(
      publication.id,
      TextEditingController.new,
    );

    return SportEnergyCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: SportEnergyColors.info.withValues(alpha: 0.2),
                child: Text(
                  _initials(publication.authorName),
                  style: const TextStyle(
                    color: SportEnergyColors.info,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      publication.authorName,
                      style: SportEnergyTextStyles.cardTitle.copyWith(
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      '${publication.authorRole} · ${_timeAgo(publication.createdAt)}',
                      style: SportEnergyTextStyles.bodyMuted.copyWith(
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              if (publication.canDelete)
                IconButton(
                  tooltip: 'Supprimer',
                  icon: const Icon(
                    Icons.delete_outline,
                    size: 20,
                    color: SportEnergyColors.error,
                  ),
                  onPressed: () => _delete(publication),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            publication.content,
            style: const TextStyle(color: SportEnergyColors.textPrimary),
          ),
          if (publication.imageUrl != null &&
              publication.imageUrl!.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SportImage(
                imageUrl: publication.imageUrl!,
                height: 200,
              ),
            ),
          ],
          if (publication.tags.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: publication.tags
                  .map(
                    (tag) => StatusBadge(
                      label: '#$tag',
                      color: SportEnergyColors.lime,
                    ),
                  )
                  .toList(),
            ),
          ],
          const Divider(height: 22),
          Row(
            children: [
              TextButton.icon(
                onPressed: () => _toggleLike(publication),
                icon: Icon(
                  publication.likedByMe
                      ? Icons.favorite
                      : Icons.favorite_border,
                  size: 18,
                  color: publication.likedByMe
                      ? SportEnergyColors.error
                      : SportEnergyColors.textSecondary,
                ),
                label: Text('${publication.likesCount}'),
              ),
              TextButton.icon(
                onPressed: () => _toggleComments(publication),
                icon: const Icon(
                  Icons.mode_comment_outlined,
                  size: 18,
                  color: SportEnergyColors.textSecondary,
                ),
                label: Text('${publication.commentsCount}'),
              ),
            ],
          ),
          if (expanded) ...[
            if (_commentsLoading.contains(publication.id))
              const Padding(
                padding: EdgeInsets.all(8),
                child: Center(
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              )
            else ...[
              if (comments.isEmpty)
                Text(
                  'Aucun commentaire pour le moment.',
                  style: SportEnergyTextStyles.bodyMuted.copyWith(fontSize: 12),
                ),
              ...comments.map(
                (comment) => Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: RichText(
                    text: TextSpan(
                      style: const TextStyle(
                        color: SportEnergyColors.textPrimary,
                        fontSize: 13,
                      ),
                      children: [
                        TextSpan(
                          text: '${comment.authorName} : ',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        TextSpan(
                          text: comment.text,
                          style: const TextStyle(
                            color: SportEnergyColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: commentController,
                      style: const TextStyle(
                        color: SportEnergyColors.textPrimary,
                        fontSize: 13,
                      ),
                      decoration: const InputDecoration(
                        hintText: 'Ajouter un commentaire...',
                        isDense: true,
                      ),
                      onSubmitted: (_) => _addComment(publication),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.send_rounded,
                      size: 20,
                      color: SportEnergyColors.lime,
                    ),
                    onPressed: () => _addComment(publication),
                  ),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }
}
