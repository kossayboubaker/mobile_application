import 'package:material_ui/material_ui.dart' hide ErrorWidget;
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/password_hasher.dart';
import '../../widgets/auth/auth_text_field.dart';
import '../../widgets/common/loading_indicator.dart';
import '../../widgets/common/error_widget.dart';
import '../../constants/app_roles.dart';
import '../../routes/app_routes.dart';
import '../../theme/sport_energy_animations.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage>
    with TickerProviderStateMixin {
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _acceptedTerms = false;
  String? _selectedRole;

  late AnimationController _fadeController;
  late AnimationController _slideController;
  late AnimationController _floatingController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();

    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _slideController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );

    _floatingController = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    )..repeat(reverse: true);

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _fadeController, curve: Curves.easeIn));

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _slideController, curve: Curves.easeOut));

    _fadeController.forward();
    _slideController.forward();
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    _fadeController.dispose();
    _slideController.dispose();
    _floatingController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false) || !_acceptedTerms) {
      if (!_acceptedTerms) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Veuillez accepter les termes et conditions'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }
    final auth = context.read<AuthProvider>();
    final fullName = _fullNameController.text.trim();
    final parts = fullName.split(' ');
    final nom = parts.isNotEmpty ? parts.first : '';
    final prenom = parts.length > 1 ? parts.sublist(1).join(' ') : '';
    await auth.register(
      nom: nom,
      prenom: prenom,
      email: _emailController.text.trim(),
      password: _passwordController.text,
      role: _selectedRole!,
    );
    if (!mounted) return;
    if (auth.errorMessage == null && auth.isAuthenticated) {
      Navigator.pushReplacementNamed(context, AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: SportEnergyColors.background,
      body: SportAnimated3DBackground(
        intensity: 0.9,
        child: Stack(
          children: [
            // Ambient lime shapes
            AnimatedBuilder(
              animation: _floatingController,
              builder: (context, child) {
                return Positioned(
                  top: 60 + (_floatingController.value * 24),
                  left: -40,
                  child: Container(
                    width: 180,
                    height: 180,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: SportEnergyColors.lime.withValues(alpha: 0.05),
                    ),
                  ),
                );
              },
            ),

            AnimatedBuilder(
              animation: _floatingController,
              builder: (context, child) {
                return Positioned(
                  bottom: 110 - (_floatingController.value * 30),
                  right: -30,
                  child: Container(
                    width: 140,
                    height: 140,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: SportEnergyColors.lime.withValues(alpha: 0.04),
                    ),
                  ),
                );
              },
            ),

            AnimatedBuilder(
              animation: _floatingController,
              builder: (context, child) {
                return Positioned(
                  top: size.height * 0.4 + (_floatingController.value * 15),
                  right: size.width * 0.75,
                  child: Container(
                    width: 90,
                    height: 90,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: SportEnergyColors.limeMuted.withValues(
                        alpha: 0.05,
                      ),
                    ),
                  ),
                );
              },
            ),

            // Main Content
            Consumer<AuthProvider>(
              builder: (context, auth, child) {
                return SafeArea(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24.0,
                        vertical: 20.0,
                      ),
                      child: FadeTransition(
                        opacity: _fadeAnimation,
                        child: SlideTransition(
                          position: _slideAnimation,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const SizedBox(height: 12),

                              // Brand Badge
                              Container(
                                width: 78,
                                height: 78,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: SportEnergyColors.surfaceElevated,
                                  border: Border.all(
                                    color: SportEnergyColors.lime,
                                    width: 2,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.person_add_alt_1,
                                  size: 38,
                                  color: SportEnergyColors.lime,
                                ),
                              ),

                              const SizedBox(height: 20),

                              // Card Container
                              Container(
                                constraints: const BoxConstraints(
                                  maxWidth: 450,
                                ),
                                decoration: BoxDecoration(
                                  color: SportEnergyColors.surface,
                                  borderRadius: BorderRadius.circular(24),
                                  border: Border.all(
                                    color: SportEnergyColors.outline,
                                  ),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(24.0),
                                  child: Form(
                                    key: _formKey,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        const Text(
                                          'Rejoignez-nous !',
                                          textAlign: TextAlign.center,
                                          style: SportEnergyTextStyles
                                              .displayLarge,
                                        ),
                                        const SizedBox(height: 6),
                                        const Text(
                                          'Créez votre compte pour commencer',
                                          textAlign: TextAlign.center,
                                          style:
                                              SportEnergyTextStyles.bodyMuted,
                                        ),
                                        const SizedBox(height: 20),

                                        if (auth.errorMessage != null) ...[
                                          AppErrorWidget(
                                            message: auth.errorMessage!,
                                          ),
                                          const SizedBox(height: 16),
                                        ],
                                        if (auth.successMessage != null) ...[
                                          Text(
                                            auth.successMessage!,
                                            style: const TextStyle(
                                              color: SportEnergyColors.lime,
                                            ),
                                            textAlign: TextAlign.center,
                                          ),
                                          const SizedBox(height: 16),
                                        ],

                                        AuthTextField(
                                          controller: _fullNameController,
                                          label: 'Nom complet',
                                          validator: (v) =>
                                              (v == null || v.isEmpty)
                                              ? 'Entrez votre nom'
                                              : null,
                                        ),
                                        const SizedBox(height: 14),

                                        AuthTextField(
                                          controller: _emailController,
                                          label: 'Email',
                                          validator: (v) {
                                            if (v == null || v.isEmpty) {
                                              return 'Entrez votre email';
                                            }
                                            if (!RegExp(
                                              r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$',
                                            ).hasMatch(v)) {
                                              return 'Email invalide';
                                            }
                                            return null;
                                          },
                                        ),
                                        const SizedBox(height: 14),

                                        AuthTextField(
                                          controller: _passwordController,
                                          label: 'Mot de passe',
                                          isPassword: true,
                                          validator: (v) {
                                            if (v == null || v.isEmpty) {
                                              return 'Entrez un mot de passe';
                                            }
                                            if (v.length < 6) {
                                              return 'Au moins 6 caractères';
                                            }
                                            if (!PasswordHasher.supportsPasswordLength(
                                              v,
                                            )) {
                                              return 'Maximum 72 octets UTF-8';
                                            }
                                            return null;
                                          },
                                        ),
                                        const SizedBox(height: 14),

                                        AuthTextField(
                                          controller: _confirmController,
                                          label: 'Confirmer mot de passe',
                                          isPassword: true,
                                          validator: (v) {
                                            if (v == null || v.isEmpty) {
                                              return 'Confirmez le mot de passe';
                                            }
                                            if (v != _passwordController.text) {
                                              return 'Les mots de passe diffèrent';
                                            }
                                            return null;
                                          },
                                        ),
                                        const SizedBox(height: 14),

                                        DropdownButtonFormField<String>(
                                          decoration: const InputDecoration(
                                            labelText: 'Je suis un *',
                                          ),
                                          initialValue: _selectedRole,
                                          items: kPublicSignupRoles.map((role) {
                                            return DropdownMenuItem<String>(
                                              value: role,
                                              child: Text(
                                                kRoleDisplayLabels[role] ??
                                                    role,
                                              ),
                                            );
                                          }).toList(),
                                          onChanged: (String? newValue) {
                                            setState(
                                              () => _selectedRole = newValue,
                                            );
                                          },
                                          validator: (value) => value == null
                                              ? 'Veuillez sélectionner un rôle'
                                              : null,
                                          dropdownColor:
                                              SportEnergyColors.surfaceElevated,
                                          icon: const Icon(
                                            Icons.keyboard_arrow_down,
                                            color: SportEnergyColors.lime,
                                          ),
                                        ),

                                        const SizedBox(height: 14),

                                        Row(
                                          children: [
                                            SizedBox(
                                              width: 24,
                                              height: 24,
                                              child: Checkbox(
                                                value: _acceptedTerms,
                                                onChanged: (v) => setState(
                                                  () => _acceptedTerms = v!,
                                                ),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(4),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: RichText(
                                                text: const TextSpan(
                                                  style: SportEnergyTextStyles
                                                      .bodyMuted,
                                                  children: [
                                                    TextSpan(
                                                      text: "J'accepte les ",
                                                    ),
                                                    TextSpan(
                                                      text:
                                                          'termes et conditions',
                                                      style: TextStyle(
                                                        color: SportEnergyColors
                                                            .lime,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        decoration:
                                                            TextDecoration
                                                                .underline,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),

                                        const SizedBox(height: 20),

                                        if (auth.isLoading)
                                          const Center(
                                            child: LoadingIndicator(),
                                          )
                                        else
                                          SizedBox(
                                            width: double.infinity,
                                            height: 54,
                                            child: ElevatedButton(
                                              onPressed: _submit,
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor:
                                                    SportEnergyColors.lime,
                                                foregroundColor:
                                                    SportEnergyColors.onLime,
                                                elevation: 0,
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(16),
                                                ),
                                              ),
                                              child: const Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.center,
                                                children: [
                                                  Icon(
                                                    Icons.person_add,
                                                    size: 22,
                                                  ),
                                                  SizedBox(width: 10),
                                                  Text(
                                                    "S'inscrire",
                                                    style: TextStyle(
                                                      fontSize: 16,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),

                                        const SizedBox(height: 16),

                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            const Text(
                                              'Déjà un compte ? ',
                                              style: SportEnergyTextStyles
                                                  .bodyMuted,
                                            ),
                                            TextButton(
                                              onPressed: () =>
                                                  Navigator.pushReplacementNamed(
                                                    context,
                                                    AppRoutes.login,
                                                  ),
                                              style: TextButton.styleFrom(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 4,
                                                    ),
                                                minimumSize: const Size(0, 0),
                                                tapTargetSize:
                                                    MaterialTapTargetSize
                                                        .shrinkWrap,
                                              ),
                                              child: const Text(
                                                'Se connecter',
                                                style: TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 14,
                                                  color: SportEnergyColors.lime,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
