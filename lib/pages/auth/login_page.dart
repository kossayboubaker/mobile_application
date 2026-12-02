import 'package:material_ui/material_ui.dart' hide ErrorWidget;
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/auth/auth_text_field.dart';
import '../../widgets/common/loading_indicator.dart';
import '../../widgets/common/error_widget.dart';
import '../../routes/app_routes.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> with TickerProviderStateMixin {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _rememberMe = false;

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

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeIn),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _slideController, curve: Curves.easeOut));

    _fadeController.forward();
    _slideController.forward();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _fadeController.dispose();
    _slideController.dispose();
    _floatingController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final auth = context.read<AuthProvider>();
    await auth.login(
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );
    if (!mounted) return;
    if (auth.errorMessage == null) {
      Navigator.pushReplacementNamed(context, AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: SportEnergyColors.background,
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  SportEnergyColors.backgroundSecondary,
                  SportEnergyColors.background,
                ],
              ),
            ),
          ),

          // Subtle lime ambient orbs
          AnimatedBuilder(
            animation: _floatingController,
            builder: (context, child) {
              return Positioned(
                top: 40 + (_floatingController.value * 24),
                right: -60,
                child: Container(
                  width: 210,
                  height: 210,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: SportEnergyColors.lime.withValues(alpha: 0.06),
                  ),
                ),
              );
            },
          ),

          AnimatedBuilder(
            animation: _floatingController,
            builder: (context, child) {
              return Positioned(
                bottom: 90 - (_floatingController.value * 30),
                left: -40,
                child: Container(
                  width: 160,
                  height: 160,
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
                top: size.height * 0.3 + (_floatingController.value * 16),
                left: size.width * 0.72,
                child: Container(
                  width: 90,
                  height: 90,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: SportEnergyColors.limeMuted.withValues(alpha: 0.05),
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
                    padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
                    child: FadeTransition(
                      opacity: _fadeAnimation,
                      child: SlideTransition(
                        position: _slideAnimation,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // Brand Badge
                            Container(
                              width: 88,
                              height: 88,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: SportEnergyColors.surfaceElevated,
                                border: Border.all(
                                  color: SportEnergyColors.lime,
                                  width: 2,
                                ),
                              ),
                              child: const Icon(
                                Icons.bolt_rounded,
                                size: 46,
                                color: SportEnergyColors.lime,
                              ),
                            ),
                            const SizedBox(height: 14),
                            const Text(
                              'SPORT ENERGY',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 2.4,
                                color: SportEnergyColors.lime,
                              ),
                            ),

                            const SizedBox(height: 24),

                            // Card Container
                            Container(
                              constraints: const BoxConstraints(maxWidth: 450),
                              decoration: BoxDecoration(
                                color: SportEnergyColors.surface,
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(color: SportEnergyColors.outline),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(28.0),
                                child: Form(
                                  key: _formKey,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      const Text(
                                        'Bienvenue !',
                                        textAlign: TextAlign.center,
                                        style: SportEnergyTextStyles.displayLarge,
                                      ),
                                      const SizedBox(height: 8),
                                      const Text(
                                        'Connectez-vous à votre compte',
                                        textAlign: TextAlign.center,
                                        style: SportEnergyTextStyles.bodyMuted,
                                      ),
                                      const SizedBox(height: 28),

                                      if (auth.errorMessage != null) ...[
                                        AppErrorWidget(message: auth.errorMessage!),
                                        const SizedBox(height: 16),
                                      ],

                                      AuthTextField(
                                        controller: _emailController,
                                        label: 'Email',
                                      ),
                                      const SizedBox(height: 18),

                                      AuthTextField(
                                        controller: _passwordController,
                                        label: 'Mot de passe',
                                        isPassword: true,
                                      ),
                                      const SizedBox(height: 12),

                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Row(
                                              children: [
                                                SizedBox(
                                                  width: 24,
                                                  height: 24,
                                                  child: Checkbox(
                                                    value: _rememberMe,
                                                    onChanged: (val) => setState(() => _rememberMe = val!),
                                                    shape: RoundedRectangleBorder(
                                                      borderRadius: BorderRadius.circular(4),
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                const Expanded(
                                                  child: Text(
                                                    'Se souvenir',
                                                    style: SportEnergyTextStyles.bodyMuted,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          TextButton(
                                            onPressed: () => Navigator.pushNamed(context, AppRoutes.forgotPassword),
                                            style: TextButton.styleFrom(
                                              padding: EdgeInsets.zero,
                                              minimumSize: const Size(0, 0),
                                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                            ),
                                            child: const Text(
                                              'Mot de passe oublié ?',
                                              style: TextStyle(
                                                fontSize: 13,
                                                color: SportEnergyColors.lime,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),

                                      const SizedBox(height: 26),

                                      if (auth.isLoading)
                                        const Center(child: LoadingIndicator())
                                      else
                                        SizedBox(
                                          width: double.infinity,
                                          height: 54,
                                          child: ElevatedButton(
                                            onPressed: _submit,
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: SportEnergyColors.lime,
                                              foregroundColor: SportEnergyColors.onLime,
                                              elevation: 0,
                                              shape: RoundedRectangleBorder(
                                                borderRadius: BorderRadius.circular(16),
                                              ),
                                            ),
                                            child: const Row(
                                              mainAxisAlignment: MainAxisAlignment.center,
                                              children: [
                                                Icon(Icons.login, size: 22),
                                                SizedBox(width: 10),
                                                Text(
                                                  'Se connecter',
                                                  style: TextStyle(
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),

                                      const SizedBox(height: 22),

                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          const Text(
                                            'Pas de compte ? ',
                                            style: SportEnergyTextStyles.bodyMuted,
                                          ),
                                          TextButton(
                                            onPressed: () =>
                                                Navigator.pushReplacementNamed(context, AppRoutes.register),
                                            style: TextButton.styleFrom(
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                              minimumSize: const Size(0, 0),
                                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                            ),
                                            child: const Text(
                                              "S'inscrire",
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
    );
  }
}