import 'package:material_ui/material_ui.dart';
import '../../services/ai_proxy_service.dart';
import '../../widgets/common/connectivity_banner.dart';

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
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        title: const Text('Ask Me'),
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        controller: _scrollController,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ConnectivityBanner(),
              // Header Info
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      const Color(0xFF1565C0).withValues(alpha: 0.8),
                      const Color(0xFF0D47A1),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Icon(
                      Icons.psychology,
                      color: Colors.white,
                      size: 32,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Conseils Personnalisés',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Posez vos questions sur la gym, l\'entraînement et la santé',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.9),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Question Topics Suggestions
              Text(
                'Exemples de questions',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 8),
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
                ] ,
              ),
              const SizedBox(height: 24),

              // Question Input
              Text(
                'Votre question',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withValues(alpha: 0.1),
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: TextField(
                  controller: _questionController,
                  maxLines: 4,
                  minLines: 3,
                  enabled: !isLoading,
                  decoration: InputDecoration(
                    hintText:
                        'Posez votre question sur l\'entraînement, la santé, la nutrition...',
                    hintStyle: TextStyle(color: Colors.grey[400]),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.all(16),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Ask Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed:
                      (_questionController.text.isEmpty || isLoading)
                          ? null
                          : _askQuestion,
                  icon: isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : const Icon(Icons.send),
                  label: Text(
                    isLoading ? 'Recherche en cours...' : 'Obtenir une réponse',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1565C0),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Answer Display
              if (answer != null) ...[
                Container(
                  decoration: BoxDecoration(
                    color: Colors.blue.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFF1565C0),
                      width: 2,
                    ),
                  ),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.lightbulb,
                            color: Color(0xFF1565C0),
                            size: 24,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Réponse',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(
                                  color: const Color(0xFF1565C0),
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        answer!,
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.8,
                          color: Colors.black87,
                        ),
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
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: const Color(0xFF1565C0).withValues(alpha: 0.3),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withValues(alpha: 0.1),
                blurRadius: 4,
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(emoji, style: const TextStyle(fontSize: 16)),
              const SizedBox(width: 6),
              Text(
                text,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF1565C0),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
