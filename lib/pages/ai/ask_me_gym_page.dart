import 'package:material_ui/material_ui.dart';
import '../../services/ai_proxy_service.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';
import '../../widgets/common/connectivity_banner.dart';
import '../../widgets/common/sport_energy_ui.dart';

class AskMeGymPage extends StatefulWidget {
  const AskMeGymPage({super.key});

  @override
  State<AskMeGymPage> createState() => _AskMeGymPageState();
}

class _AskMeGymPageState extends State<AskMeGymPage> {
  final TextEditingController _questionController = TextEditingController();
  final AiProxyService _aiService = AiProxyService();
  bool isLoading = false;
  String? answer;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    // Listen to controller changes so the button enabled state updates as the user types
    _questionController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _questionController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SportEnergyColors.background,
      appBar: AppBar(
        title: const Text('Ask Me Gym'),
      ),
      body: SingleChildScrollView(
        controller: _scrollController,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ConnectivityBanner(),
              SportEnergyCard(
                elevated: true,
                borderColor: SportEnergyColors.lime.withValues(alpha: 0.35),
                padding: const EdgeInsets.all(16),
                child: const Row(
                  children: [
                    Icon(
                      Icons.psychology_outlined,
                      color: SportEnergyColors.lime,
                      size: 32,
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Conseils Personnalisés',
                            style: SportEnergyTextStyles.cardTitle,
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Posez vos questions sur la gym, l\'entraînement et la santé',
                            style: SportEnergyTextStyles.bodyMuted,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              const SectionHeader(title: 'Exemples de questions'),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _SuggestionChip(
                    emoji: '💪',
                    text: 'Musculation',
                    onTap: () => _insertText('Comment bien débuter la musculation?'),
                  ),
                  _SuggestionChip(
                    emoji: '🏃',
                    text: 'Cardio',
                    onTap: () => _insertText('Quel est le meilleur programme de cardio?'),
                  ),
                  _SuggestionChip(
                    emoji: '🥗',
                    text: 'Nutrition',
                    onTap: () => _insertText('Quelle alimentation pour gagner du muscle?'),
                  ),
                  _SuggestionChip(
                    emoji: '😴',
                    text: 'Récupération',
                    onTap: () => _insertText('Comment améliorer ma récupération?'),
                  ),
                  _SuggestionChip(
                    emoji: '⚖️',
                    text: 'Poids',
                    onTap: () => _insertText('Comment perdre du poids efficacement?'),
                  ),
                  _SuggestionChip(
                    emoji: '🧘',
                    text: 'Flexibilité',
                    onTap: () => _insertText('Comment augmenter ma flexibilité?'),
                  ),
                ],
              ),
              const SizedBox(height: 22),

              const SectionHeader(title: 'Votre question'),
              const SizedBox(height: 10),
              TextField(
                controller: _questionController,
                maxLines: 4,
                minLines: 3,
                enabled: !isLoading,
                style: const TextStyle(color: SportEnergyColors.textPrimary),
                decoration: const InputDecoration(
                  hintText:
                      'Posez votre question sur l\'entraînement, la santé, la nutrition...',
                ),
              ),
              const SizedBox(height: 18),

              PrimaryActionButton(
                label: isLoading ? 'Recherche en cours...' : 'Obtenir une réponse',
                icon: Icons.send_rounded,
                isLoading: isLoading,
                onPressed:
                    (_questionController.text.isEmpty || isLoading)
                        ? null
                        : _askQuestion,
              ),
              const SizedBox(height: 22),

              if (answer != null) ...[
                SportEnergyCard(
                  elevated: true,
                  borderColor: SportEnergyColors.lime.withValues(alpha: 0.45),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.lightbulb_outline,
                            color: SportEnergyColors.lime,
                            size: 22,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Réponse',
                            style: SportEnergyTextStyles.cardTitle,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        answer!,
                        style: SportEnergyTextStyles.body.copyWith(height: 1.65),
                      ),
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.bottomRight,
                        child: TextButton.icon(
                          onPressed: _clearAnswer,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Nouvelle question'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  void _insertText(String text) {
    _questionController.text = text;
    // Move cursor to end after programmatic insert
    _questionController.selection = TextSelection.fromPosition(
      TextPosition(offset: _questionController.text.length),
    );
  }

  void _clearAnswer() {
    setState(() {
      answer = null;
      _questionController.clear();
    });
  }

  Future<void> _askQuestion() async {
    final question = _questionController.text.trim();
    if (question.isEmpty) return;

    setState(() => isLoading = true);
    try {
      final response = await _aiService.askGymQuestion(question);
      setState(() => answer = response);

      // Scroll to answer
      Future.delayed(const Duration(milliseconds: 300), () {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOut,
        );
      });
    } catch (e) {
      setState(() => answer = 'Erreur lors de la recherche: $e');
    } finally {
      setState(() => isLoading = false);
    }
  }
}

class _SuggestionChip extends StatelessWidget {
  final String emoji;
  final String text;
  final VoidCallback onTap;

  const _SuggestionChip({
    required this.emoji,
    required this.text,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: SportEnergyColors.surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: SportEnergyColors.outline),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(emoji, style: const TextStyle(fontSize: 15)),
              const SizedBox(width: 6),
              Text(
                text,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: SportEnergyColors.lime,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
