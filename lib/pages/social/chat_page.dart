import 'package:material_ui/material_ui.dart';
import '../../theme/sport_energy_colors.dart';

class ChatPage extends StatefulWidget {
  const ChatPage({super.key});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final TextEditingController _messageController = TextEditingController();
  final List<ChatMessage> _messages = [];
  final ScrollController _scrollController = ScrollController();
  bool _isLoading = false;

  // Réponses prédéfinies du chatbot
  final Map<String, String> _botResponses = {
    'bonjour': 'Bonjour ! Comment puis-je vous aider avec votre fitness aujourd\'hui ? 💪',
    'salut': 'Salut ! Prêt pour une nouvelle séance ? 🏋️',
    'exercice': 'Je recommende des squats, pompes et planches pour commencer !',
    'régime': 'Une alimentation équilibrée avec protéines, légumes et glucides complexes est idéale.',
    'motivation': 'Vous faites du bon travail ! Continuez comme ça 🎯',
    'calories': 'Trackez vos calories dans l\'app pour mieux gérer votre alimentation.',
    'santé': 'N\'oubliez pas de boire de l\'eau et de bien vous reposer !',
    'merci': 'Avec plaisir ! N\'hésitez pas si vous avez d\'autres questions 😊',
  };

  @override
  void initState() {
    super.initState();
    // Message de bienvenue automatique
    _addBotMessage('Bonjour ! Je suis votre assistant fitness. Comment puis-je vous aider ? 💪');
  }

  void _addBotMessage(String text) {
    setState(() {
      _messages.add(ChatMessage(
        text: text,
        isUser: false,
        timestamp: DateTime.now(),
      ));
    });
    _scrollToBottom();
  }

  void _addUserMessage(String text) {
    if (text.trim().isEmpty) return;

    setState(() {
      _messages.add(ChatMessage(
        text: text,
        isUser: true,
        timestamp: DateTime.now(),
      ));
    });
    _scrollToBottom();
    _messageController.clear();

    // Simuler une réponse du bot
    _simulateBotResponse(text);
  }

  void _simulateBotResponse(String userMessage) {
    setState(() {
      _isLoading = true;
    });

    Future.delayed(const Duration(seconds: 1), () {
      setState(() {
        _isLoading = false;
      });

      String response = _generateResponse(userMessage.toLowerCase());
      _addBotMessage(response);
    });
  }

  String _generateResponse(String userMessage) {
    // Recherche de mots-clés dans le message
    for (String keyword in _botResponses.keys) {
      if (userMessage.contains(keyword)) {
        return _botResponses[keyword]!;
      }
    }

    // Réponses par défaut
    if (userMessage.contains('?')) {
      return 'Je suis spécialisé dans le fitness et la nutrition. Posez-moi des questions sur les exercices, l\'alimentation ou la motivation !';
    }

    return 'Je ne suis pas sûr de comprendre. Je peux vous aider avec le fitness, la nutrition et la motivation !';
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _showQuickReplies() {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Questions rapides',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: SportEnergyColors.lime,
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildQuickReply('💪 Exercices recommandés ?'),
                _buildQuickReply('🍎 Conseils nutrition'),
                _buildQuickReply('🔥 Calcul de calories'),
                _buildQuickReply('💧 Hydratation'),
                _buildQuickReply('🎯 Objectifs fitness'),
                _buildQuickReply('🛌 Récupération'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickReply(String text) {
    return ActionChip(
      label: Text(text),
      onPressed: () {
        Navigator.pop(context);
        _addUserMessage(text);
      },
      backgroundColor: SportEnergyColors.lime,
      labelStyle: const TextStyle(color: SportEnergyColors.onLime),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Assistant Fitness 🤖',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Text(
              'Réponses automatiques',
              style: TextStyle(fontSize: 12, color: SportEnergyColors.textSecondary),
            ),
          ],
        ),
        backgroundColor: SportEnergyColors.lime,
        foregroundColor: SportEnergyColors.onLime,
        actions: [
          IconButton(
            icon: const Icon(Icons.help_outline),
            onPressed: _showQuickReplies,
            tooltip: 'Questions rapides',
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () {
              _showClearChatDialog();
            },
            tooltip: 'Effacer la conversation',
          ),
        ],
      ),
      body: Column(
        children: [
          // En-tête du chat
          Container(
            padding: const EdgeInsets.all(12),
            color: SportEnergyColors.surface,
            child: const Row(
              children: [
                Icon(Icons.info_outline, size: 16, color: SportEnergyColors.textSecondary),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    "Cet assistant répond à des questions générales de fitness. Pour des conseils personnalisés par IA, utilisez 'Ask Me Gym' depuis votre dashboard.",
                    style: TextStyle(fontSize: 12, color: SportEnergyColors.textSecondary),
                  ),
                ),
              ],
            ),
          ),

          // Messages
          Expanded(
            child: _messages.isEmpty
                ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.chat, size: 64, color: SportEnergyColors.textSecondary),
                  SizedBox(height: 16),
                  Text(
                    'Commencez une conversation !',
                    style: TextStyle(fontSize: 16, color: SportEnergyColors.textSecondary),
                  ),
                ],
              ),
            )
                : ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length + (_isLoading ? 1 : 0),
              itemBuilder: (context, index) {
                if (index == _messages.length && _isLoading) {
                  return _buildTypingIndicator();
                }
                return _buildMessageBubble(_messages[index]);
              },
            ),
          ),

          // Zone de saisie
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: SportEnergyColors.backgroundSecondary,
              border: Border(top: BorderSide(color: SportEnergyColors.outline)),
            ),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.add, color: SportEnergyColors.lime),
                  onPressed: _showQuickReplies,
                ),
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    style: const TextStyle(color: SportEnergyColors.textPrimary),
                    decoration: InputDecoration(
                      hintText: 'Tapez votre message...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(25),
                        borderSide: const BorderSide(color: SportEnergyColors.outline),
                      ),
                      filled: true,
                      fillColor: SportEnergyColors.surface,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                    ),
                    onSubmitted: _addUserMessage,
                  ),
                ),
                const SizedBox(width: 8),
                CircleAvatar(
                  backgroundColor: SportEnergyColors.lime,
                  child: IconButton(
                    icon: const Icon(Icons.send, color: SportEnergyColors.onLime),
                    onPressed: () => _addUserMessage(_messageController.text),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessage message) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment:
            message.isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!message.isUser)
            const CircleAvatar(
              radius: 16,
              backgroundColor: SportEnergyColors.surfaceElevated,
              child: Icon(Icons.fitness_center, size: 16, color: SportEnergyColors.lime),
            ),
          if (!message.isUser) const SizedBox(width: 8),
          Flexible(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: message.isUser
                    ? SportEnergyColors.lime
                    : SportEnergyColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: message.isUser
                    ? null
                    : Border.all(color: SportEnergyColors.outline),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    message.text,
                    style: TextStyle(
                      color: message.isUser
                          ? SportEnergyColors.onLime
                          : SportEnergyColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatTime(message.timestamp),
                    style: TextStyle(
                      fontSize: 10,
                      color: message.isUser
                          ? SportEnergyColors.onLime.withValues(alpha: 0.7)
                          : SportEnergyColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (message.isUser) const SizedBox(width: 8),
          if (message.isUser)
            const CircleAvatar(
              radius: 16,
              backgroundImage: NetworkImage(
                'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?ixlib=rb-4.0.3&ixid=MnwxMjA3fDB8MHxwaG90by1wYWdlfHx8fGVufDB8fHx8&auto=format&fit=crop&w=500&q=80',
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 16,
            backgroundColor: SportEnergyColors.lime,
            child: Icon(Icons.fitness_center, size: 16, color: SportEnergyColors.onLime),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: SportEnergyColors.surfaceElevated,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  decoration: const BoxDecoration(
                    color: SportEnergyColors.textSecondary,
                    shape: BoxShape.circle,
                  ),
                ),
                Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  decoration: const BoxDecoration(
                    color: SportEnergyColors.textSecondary,
                    shape: BoxShape.circle,
                  ),
                ),
                Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  decoration: const BoxDecoration(
                    color: SportEnergyColors.textSecondary,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime timestamp) {
    return '${timestamp.hour.toString().padLeft(2, '0')}:${timestamp.minute.toString().padLeft(2, '0')}';
  }

  void _showClearChatDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Effacer la conversation'),
        content: const Text('Voulez-vous vraiment effacer toute la conversation ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () {
              setState(() {
                _messages.clear();
              });
              Navigator.pop(context);
              _addBotMessage('Bonjour ! Comment puis-je vous aider aujourd\'hui ? 💪');
            },
            style: TextButton.styleFrom(
              foregroundColor: Colors.red,
            ),
            child: const Text('Effacer'),
          ),
        ],
      ),
    );
  }
}

class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;

  ChatMessage({
    required this.text,
    required this.isUser,
    required this.timestamp,
  });
}