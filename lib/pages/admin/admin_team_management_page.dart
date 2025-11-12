import 'package:flutter/material.dart';

class AdminTeamManagementPage extends StatelessWidget {
  const AdminTeamManagementPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestion des Équipes'),
        backgroundColor: const Color(0xFF2E7D32),
        foregroundColor: Colors.white,
      ),
      body: const Center(
        child: Text('Page de gestion des équipes - À implémenter'),
      ),
    );
  }
}