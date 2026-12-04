import 'package:material_ui/material_ui.dart';
import '../theme/sport_energy_colors.dart';
import '../theme/sport_energy_text_styles.dart';

class IMCData {
  final double? height; // cm
  final double? weight; // kg
  final int? age;
  final String? gender;

  IMCData({
    required this.height,
    required this.weight,
    required this.age,
    required this.gender,
  });

  // Calculate IMC: weight(kg) / (height(m))^2
  double? calculateIMC() {
    if (height == null || weight == null) return null;
    double heightInMeters = height! / 100;
    return weight! / (heightInMeters * heightInMeters);
  }

  // Get IMC category and color
  (String category, Color color) getIMCStatus() {
    final imc = calculateIMC();
    if (imc == null) return ('Non calculé', SportEnergyColors.textSecondary);

    if (imc < 18.5) {
      return ('Sous-poids', Colors.blue);
    } else if (imc < 25) {
      return ('Normal', Colors.green);
    } else if (imc < 30) {
      return ('Surpoids', Colors.orange);
    } else {
      return ('Obésité', Colors.red);
    }
  }
}

class IMCCard extends StatefulWidget {
  final double? initialHeight; // cm
  final double? initialWeight; // kg
  final int? initialAge;
  final String? initialGender;
  final Function(IMCData) onSave;

  const IMCCard({
    super.key,
    required this.initialHeight,
    required this.initialWeight,
    required this.initialAge,
    required this.initialGender,
    required this.onSave,
  });

  @override
  State<IMCCard> createState() => _IMCCardState();
}

class _IMCCardState extends State<IMCCard> {
  late TextEditingController _heightController;
  late TextEditingController _weightController;
  late TextEditingController _ageController;
  late String _selectedGender;
  late IMCData _imcData;

  @override
  void initState() {
    super.initState();
    _heightController = TextEditingController(
      text: widget.initialHeight?.toStringAsFixed(1) ?? '',
    );
    _weightController = TextEditingController(
      text: widget.initialWeight?.toStringAsFixed(1) ?? '',
    );
    _ageController = TextEditingController(
      text: widget.initialAge?.toString() ?? '',
    );
    _selectedGender = widget.initialGender ?? 'Non spécifié';
    _updateIMC();
  }

  @override
  void dispose() {
    _heightController.dispose();
    _weightController.dispose();
    _ageController.dispose();
    super.dispose();
  }

  /// Returns a French error message if any field is out of medical bounds,
  /// or null when all entered values are valid.
  String? _validateInputs() {
    final heightText = _heightController.text.trim();
    final weightText = _weightController.text.trim();
    final ageText = _ageController.text.trim();

    if (heightText.isNotEmpty) {
      final height = double.tryParse(heightText);
      if (height == null || height < 50 || height > 280) {
        return 'La taille doit être comprise entre 50 et 280 cm.';
      }
    }

    if (weightText.isNotEmpty) {
      final weight = double.tryParse(weightText);
      if (weight == null || weight < 2 || weight > 650) {
        return 'Le poids doit être compris entre 2 et 650 kg.';
      }
    }

    if (ageText.isNotEmpty) {
      final age = int.tryParse(ageText);
      if (age == null || age < 5 || age > 120) {
        return 'L\'âge doit être compris entre 5 et 120 ans.';
      }
    }

    return null;
  }

  void _updateIMC() {
    final error = _validateInputs();

    // Use null for height/weight when out of bounds so IMC stays blank.
    final height = error == null
        ? double.tryParse(_heightController.text)
        : null;
    final weight = error == null
        ? double.tryParse(_weightController.text)
        : null;
    final age = int.tryParse(_ageController.text);

    _imcData = IMCData(
      height: height,
      weight: weight,
      age: age,
      gender: _selectedGender,
    );
    setState(() {});
  }

  void _saveIMC() {
    final error = _validateInputs();
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error), backgroundColor: Colors.red),
      );
      return;
    }
    widget.onSave(_imcData);
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Données IMC mises à jour avec succès')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final imc = _imcData.calculateIMC();
    final (category, categoryColor) = _imcData.getIMCStatus();

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Text(
                    'Mon IMC (Indice de Masse Corporelle)',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Height Input
            TextField(
              controller: _heightController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              onChanged: (_) => _updateIMC(),
              decoration: InputDecoration(
                labelText: 'Taille (cm)',
                hintText: 'Ex: 175',
                prefixIcon: const Icon(Icons.straighten),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                suffixText: 'cm',
              ),
            ),
            const SizedBox(height: 16),

            // Weight Input
            TextField(
              controller: _weightController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              onChanged: (_) => _updateIMC(),
              decoration: InputDecoration(
                labelText: 'Poids (kg)',
                hintText: 'Ex: 70',
                prefixIcon: const Icon(Icons.scale),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                suffixText: 'kg',
              ),
            ),
            const SizedBox(height: 16),

            // Age Input
            TextField(
              controller: _ageController,
              keyboardType: TextInputType.number,
              onChanged: (_) => _updateIMC(),
              decoration: InputDecoration(
                labelText: 'Âge (optionnel)',
                hintText: 'Ex: 25',
                prefixIcon: const Icon(Icons.cake),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                suffixText: 'ans',
              ),
            ),
            const SizedBox(height: 16),

            // Gender Dropdown
            DropdownButtonFormField<String>(
              initialValue: _selectedGender,
              items: ['Homme', 'Femme', 'Non spécifié']
                  .map(
                    (gender) =>
                        DropdownMenuItem(value: gender, child: Text(gender)),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  _selectedGender = value;
                  _updateIMC();
                }
              },
              decoration: InputDecoration(
                labelText: 'Genre',
                prefixIcon: const Icon(Icons.person),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // IMC Display
            if (imc != null)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: categoryColor.withValues(alpha: 0.1),
                  border: Border.all(color: categoryColor, width: 2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Votre IMC',
                              style: TextStyle(
                                fontSize: 14,
                                color: SportEnergyColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              imc.toStringAsFixed(1),
                              style: TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.bold,
                                color: categoryColor,
                              ),
                            ),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              'Statut',
                              style: TextStyle(
                                fontSize: 14,
                                color: SportEnergyColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: categoryColor,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                category,
                                style: const TextStyle(
                                  color: SportEnergyColors.textPrimary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _buildIMCGuide(),
                  ],
                ),
              )
            else
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: SportEnergyColors.outline.withValues(alpha: 0.1),
                  border: Border.all(color: SportEnergyColors.outline),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    'Entrez votre taille et poids pour calculer votre IMC',
                    style: TextStyle(color: SportEnergyColors.textSecondary),
                  ),
                ),
              ),
            const SizedBox(height: 12),

            // Disclaimer
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: SportEnergyColors.warning.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: SportEnergyColors.warning.withValues(alpha: 0.4),
                ),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.warning_amber_outlined,
                    size: 16,
                    color: SportEnergyColors.warning,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '⚠️ L\'IMC est un indicateur indicatif et imparfait pour les sportifs (masse musculaire), et ne s\'applique pas aux mineurs de moins de 18 ans. Consultez un professionnel de santé.',
                      style: TextStyle(
                        fontSize: 11,
                        color: SportEnergyColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Save Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: imc != null ? _saveIMC : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: SportEnergyColors.lime,
                  foregroundColor: SportEnergyColors.onLime,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Enregistrer',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIMCGuide() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Guide IMC :', style: SportEnergyTextStyles.label),
        const SizedBox(height: 8),
        _guideRow(SportEnergyColors.info, '< 18.5 : Sous-poids'),
        const SizedBox(height: 4),
        _guideRow(SportEnergyColors.success, '18.5 - 25 : Normal'),
        const SizedBox(height: 4),
        _guideRow(SportEnergyColors.warning, '25 - 30 : Surpoids'),
        const SizedBox(height: 4),
        _guideRow(SportEnergyColors.error, '> 30 : Obésité'),
      ],
    );
  }

  Widget _guideRow(Color color, String text) {
    return Row(
      children: [
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          text,
          style: const TextStyle(
            fontSize: 12,
            color: SportEnergyColors.textPrimary,
          ),
        ),
      ],
    );
  }
}