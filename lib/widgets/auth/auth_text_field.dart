import 'package:material_ui/material_ui.dart';
import '../../theme/sport_energy_colors.dart';

class AuthTextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final bool isPassword;
  final String? Function(String?)? validator;

  const AuthTextField({
    super.key,
    required this.controller,
    required this.label,
    this.isPassword = false,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      obscureText: isPassword,
      style: const TextStyle(color: SportEnergyColors.textPrimary),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(
          isPassword ? Icons.lock_outline : Icons.email_outlined,
          color: SportEnergyColors.lime,
        ),
      ),
      keyboardType:
          isPassword ? TextInputType.visiblePassword : TextInputType.emailAddress,
      validator: validator,
    );
  }
}
