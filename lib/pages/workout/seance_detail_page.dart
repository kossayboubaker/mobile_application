import 'package:flutter/material.dart';

class SeanceDetailPage extends StatelessWidget {
  final String seanceId;

  const SeanceDetailPage({super.key, required this.seanceId});

  @override
  Widget build(BuildContext context) {
    // TODO: Fetch and display session details by seanceId
    return Scaffold(
      appBar: AppBar(
        title: const Text('Détails de la séance'),
        backgroundColor: const Color(0xFF2E7D32),
      ),
      body: Center(
        child: Text('Contenu de la séance: \$seanceId'),
      ),
    );
  }
}