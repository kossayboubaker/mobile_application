import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../routes/app_routes.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';
import '../../widgets/auth/auth_text_field.dart';

class PasswordResetPage extends StatefulWidget {
  const PasswordResetPage({super.key});

  @override
  State<PasswordResetPage> createState() => _PasswordResetPageState();
}

class _PasswordResetPageState extends State<PasswordResetPage> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmationController = TextEditingController();

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmationController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final auth = context.read<AuthProvider>();
    await auth.updatePassword(password: _passwordController.text);
    if (!mounted || auth.errorMessage != null) return;

    await auth.refreshUser();
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(
      context,
      auth.isAuthenticated ? AppRoutes.home : AppRoutes.login,
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      backgroundColor: SportEnergyColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 450),
              child: Card(
                color: SportEnergyColors.surface,
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Icon(
                          Icons.lock_reset,
                          size: 48,
                          color: SportEnergyColors.lime,
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Choisir un nouveau mot de passe',
                          textAlign: TextAlign.center,
                          style: SportEnergyTextStyles.headline,
                        ),
                        const SizedBox(height: 20),
                        if (auth.errorMessage != null) ...[
                          Text(
                            auth.errorMessage!,
                            style: const TextStyle(color: Colors.redAccent),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                        ],
                        AuthTextField(
                          controller: _passwordController,
                          label: 'Nouveau mot de passe',
                          isPassword: true,
                          validator: (value) => value == null || value.isEmpty
                              ? 'Entrez un nouveau mot de passe'
                              : null,
                        ),
                        const SizedBox(height: 14),
                        AuthTextField(
                          controller: _confirmationController,
                          label: 'Confirmer le mot de passe',
                          isPassword: true,
                          validator: (value) =>
                              value != _passwordController.text
                              ? 'Les mots de passe ne correspondent pas'
                              : null,
                        ),
                        const SizedBox(height: 20),
                        ElevatedButton(
                          onPressed: auth.isLoading ? null : _submit,
                          child: auth.isLoading
                              ? const CircularProgressIndicator()
                              : const Text('Enregistrer le mot de passe'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
