import 'package:material_ui/material_ui.dart';
import '../../theme/sport_energy_colors.dart';

class BarcodeScanPage extends StatefulWidget {
  const BarcodeScanPage({super.key});

  @override
  State<BarcodeScanPage> createState() => _BarcodeScanPageState();
}

class _BarcodeScanPageState extends State<BarcodeScanPage> {
  final TextEditingController _controller = TextEditingController();
  String? _resultMessage;
  bool _found = false;

  static const String _nutellaBarcode = '3017624010701';

  void _search() {
    final code = _controller.text.trim();
    if (code == _nutellaBarcode) {
      setState(() {
        _found = true;
        _resultMessage = 'Nutella 200g — 539 kcal/100g (Ferrero)';
      });
    } else {
      setState(() {
        _found = false;
        _resultMessage =
            'Produit non trouvé dans la base locale. Essayez Open Food Facts.';
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SportEnergyColors.background,
      appBar: AppBar(
        title: const Text('Scan code-barres'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Icon(
              Icons.qr_code_scanner,
              size: 100,
              color: SportEnergyColors.lime,
            ),
            const SizedBox(height: 16),
            const Text(
              'Pointez votre caméra vers le code-barres d\'un produit alimentaire',
              style: TextStyle(fontSize: 14, color: SportEnergyColors.textSecondary),
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 32),

            TextField(
              controller: _controller,
              keyboardType: TextInputType.number,
              style: const TextStyle(color: SportEnergyColors.textPrimary),
              decoration: const InputDecoration(
                labelText:
                    'Entrer le code-barres manuellement (ex: 3017624010701)',
                prefixIcon: Icon(Icons.edit),
              ),
            ),

            const SizedBox(height: 16),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _search,
                child: const Text('Rechercher', style: TextStyle(fontSize: 16)),
              ),
            ),

            const SizedBox(height: 20),

            // Result card
            if (_resultMessage != null)
              Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                color: _found
                    ? const Color(0xFFE8F5E9)
                    : const Color(0xFFFFF3E0),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(
                        _found ? Icons.check_circle : Icons.info_outline,
                        color: _found
                            ? SportEnergyColors.success
                            : SportEnergyColors.warning,
                        size: 28,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _resultMessage!,
                          style: TextStyle(
                            fontSize: 14,
                            color: _found
                                ? SportEnergyColors.success
                                : SportEnergyColors.warning,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            const SizedBox(height: 32),

            // Info text
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: SportEnergyColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: SportEnergyColors.outline),
              ),
              child: const Text(
                'Fonctionnalité complète avec caméra disponible dans une prochaine version. Les données proviennent de Open Food Facts (licence ODbL).',
                style: TextStyle(fontSize: 12, color: SportEnergyColors.textSecondary),
                textAlign: TextAlign.center,
              ),
            ),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}
