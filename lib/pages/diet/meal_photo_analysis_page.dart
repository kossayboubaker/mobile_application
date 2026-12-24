import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/meal_analysis.dart';
import '../../services/database_helper.dart';
import '../../services/feature_content_repository.dart';
import '../../services/meal_analysis_service.dart';
import '../../theme/sport_energy_colors.dart';

class MealPhotoAnalysisPage extends StatefulWidget {
  final String userId;

  const MealPhotoAnalysisPage({super.key, required this.userId});

  @override
  State<MealPhotoAnalysisPage> createState() => _MealPhotoAnalysisPageState();
}

class _MealPhotoAnalysisPageState extends State<MealPhotoAnalysisPage>
    with WidgetsBindingObserver {
  static const _photoConsentRef = 'external-meal-photo-opt-in-v1';
  static const _manualConsentRef = 'manual-entry-v1';
  static const _manualModelVersion = 'manual-entry-v1';

  final _service = MealAnalysisService();
  final _manualNameController = TextEditingController();
  final _manualBarcodeController = TextEditingController();
  final _manualMinController = TextEditingController();
  final _manualMaxController = TextEditingController();
  final List<_FoodDraft> _drafts = [];

  CameraController? _cameraController;
  XFile? _pendingPhoto;
  Uint8List? _photoPreview;
  List<ConfirmedMealFood> _confirmedFoods = const [];
  MealNutritionRange? _nutritionRange;
  DateTime? _analysisTime;
  String _modelVersion = _manualModelVersion;
  String? _selectedLocalDish;
  List<String> _localDishNames = const [];
  bool _loadingLocalDishes = true;
  String? _errorMessage;
  bool _externalConsent = false;
  bool _cameraStarting = false;
  bool _cameraActive = false;
  bool _photoSending = false;
  bool _manualMode = false;
  bool _showManualEntry = false;
  bool _searchingNutrition = false;
  bool _saving = false;
  bool _confirmed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_loadLocalDishNames());
  }

  Future<void> _loadLocalDishNames() async {
    try {
      final records = await const FeatureContentRepository().loadPublished(
        feature: 'tunisian_dishes',
      );
      final names = records
          .map((record) => record.payload['name'])
          .whereType<String>()
          .map((name) => name.trim())
          .where((name) => name.isNotEmpty)
          .toSet()
          .toList(growable: false);
      if (mounted) {
        setState(() {
          _localDishNames = names;
          _loadingLocalDishes = false;
        });
      }
    } on Exception catch (error) {
      debugPrint('Tunisian dish content load failed: $error');
      if (mounted) setState(() => _loadingLocalDishes = false);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      if (_cameraController != null) {
        unawaited(_releaseCamera());
        if (mounted) {
          setState(() {
            _cameraActive = false;
            _errorMessage =
                'Caméra arrêtée lorsque l’application passe en arrière-plan.';
          });
        }
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_releaseCamera());
    unawaited(_deletePendingPhoto());
    _manualNameController.dispose();
    _manualBarcodeController.dispose();
    _manualMinController.dispose();
    _manualMaxController.dispose();
    for (final draft in _drafts) {
      draft.dispose();
    }
    super.dispose();
  }

  Future<void> _acceptPhotoConsent() async {
    setState(() {
      _externalConsent = true;
      _errorMessage = null;
    });
    await _openCamera();
  }

  Future<void> _openCamera() async {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      setState(() {
        _errorMessage =
            'La capture photo est disponible sur Android et iOS. Le mode manuel reste accessible.';
      });
      return;
    }
    if (_cameraStarting || _cameraController != null) return;

    setState(() {
      _cameraStarting = true;
      _errorMessage = null;
    });
    CameraController? candidate;
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        throw const MealAnalysisException(
          'Aucune caméra disponible. Tu peux saisir le repas sans photo.',
        );
      }
      final camera = cameras.firstWhere(
        (description) => description.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      candidate = CameraController(
        camera,
        ResolutionPreset.low,
        enableAudio: false,
      );
      await candidate.initialize();
      if (!mounted || !_externalConsent) {
        await candidate.dispose();
        return;
      }
      _cameraController = candidate;
      candidate = null;
      setState(() => _cameraActive = true);
    } on CameraException catch (error) {
      if (candidate != null) await candidate.dispose();
      debugPrint('Meal photo camera failed: ${error.code}');
      if (mounted) {
        setState(() {
          _cameraActive = false;
          _errorMessage =
              'Impossible d’ouvrir la caméra. Tu peux réessayer ou saisir le repas sans photo.';
        });
      }
    } on Exception catch (error) {
      if (candidate != null) await candidate.dispose();
      debugPrint('Meal photo setup failed: $error');
      if (mounted) {
        setState(() {
          _cameraActive = false;
          _errorMessage =
              'Capture indisponible sur cet appareil. Le mode manuel reste accessible.';
        });
      }
    } finally {
      if (mounted) setState(() => _cameraStarting = false);
    }
  }

  Future<void> _capturePhoto() async {
    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized) return;
    XFile? capturedPhoto;
    try {
      capturedPhoto = await controller.takePicture();
      final preview = await capturedPhoto.readAsBytes();
      await _releaseCamera();
      if (!mounted) return;
      setState(() {
        _pendingPhoto = capturedPhoto;
        _photoPreview = preview;
        _cameraActive = false;
        _errorMessage = null;
      });
    } on CameraException catch (error) {
      debugPrint('Meal photo capture failed: ${error.code}');
      if (mounted) {
        setState(() {
          _errorMessage =
              'La capture a échoué. Réessaie ou passe en mode manuel.';
        });
      }
    } on Exception catch (error) {
      debugPrint('Meal photo read failed: $error');
      if (mounted) {
        setState(() => _errorMessage = 'La photo n’a pas pu être lue.');
      }
    } finally {
      if (capturedPhoto != null && !identical(_pendingPhoto, capturedPhoto)) {
        await _deleteFile(capturedPhoto);
      }
    }
  }

  Future<void> _sendPhotoForAnalysis() async {
    final photo = _pendingPhoto;
    if (photo == null || !_externalConsent || _photoSending) return;
    setState(() {
      _photoSending = true;
      _errorMessage = null;
    });

    try {
      final result = await _service.analyzePhoto(photo);
      if (mounted) {
        _replaceDrafts(result.items);
        setState(() {
          _modelVersion = result.modelVersion;
          _analysisTime = DateTime.now();
          _manualMode = false;
          _confirmed = false;
          _nutritionRange = null;
          if (result.items.isEmpty) {
            _errorMessage =
                'Aucun aliment identifiable avec assez de confiance. Ajoute les aliments manuellement.';
          }
        });
      }
    } on MealAnalysisException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } on FormatException catch (error) {
      debugPrint('Meal vision response invalid: $error');
      if (mounted) {
        setState(() {
          _errorMessage =
              'La réponse de vision est inutilisable. Aucune valeur nutritionnelle n’a été créée.';
        });
      }
    } on Exception catch (error) {
      debugPrint('Meal photo analysis failed: $error');
      if (mounted) {
        setState(() {
          _errorMessage =
              'L’analyse photo a échoué. Réessaie ou continue sans photo.';
        });
      }
    } finally {
      await _deletePendingPhoto();
      if (mounted) {
        setState(() {
          _photoPreview = null;
          _pendingPhoto = null;
          _photoSending = false;
        });
      }
    }
  }

  Future<void> _discardPhoto() async {
    await _deletePendingPhoto();
    if (mounted) {
      setState(() {
        _photoPreview = null;
        _pendingPhoto = null;
        _errorMessage = null;
      });
    }
  }

  Future<void> _deletePendingPhoto() async {
    final photo = _pendingPhoto;
    _pendingPhoto = null;
    if (photo != null) await _deleteFile(photo);
  }

  Future<void> _deleteFile(XFile photo) async {
    try {
      await File(photo.path).delete();
    } on Exception catch (error) {
      debugPrint('Temporary meal photo cleanup failed: $error');
      if (mounted) {
        setState(() {
          _errorMessage =
              'La photo temporaire n’a pas pu être supprimée automatiquement.';
        });
      }
    }
  }

  Future<void> _releaseCamera() async {
    final controller = _cameraController;
    _cameraController = null;
    if (controller == null) return;
    try {
      await controller.dispose();
    } on CameraException catch (error) {
      debugPrint('Meal camera dispose failed: ${error.code}');
    }
  }

  Future<void> _startManualMode() async {
    await _discardPhoto();
    await _releaseCamera();
    if (!mounted) return;
    setState(() {
      _externalConsent = false;
      _cameraActive = false;
      _manualMode = true;
      _showManualEntry = true;
      _analysisTime = DateTime.now();
      _modelVersion = _manualModelVersion;
      _errorMessage = null;
      _confirmed = false;
      _nutritionRange = null;
    });
  }

  void _replaceDrafts(List<MealFoodSuggestion> suggestions) {
    for (final draft in _drafts) {
      draft.dispose();
    }
    _drafts
      ..clear()
      ..addAll(suggestions.map(_FoodDraft.fromSuggestion));
  }

  void _invalidateConfirmation() {
    if (!_confirmed) return;
    setState(() {
      _confirmed = false;
      _nutritionRange = null;
      _confirmedFoods = const [];
    });
  }

  void _addManualFood() {
    final name = _manualNameController.text.trim();
    final min = double.tryParse(_manualMinController.text.trim());
    final max = double.tryParse(_manualMaxController.text.trim());
    if (name.isEmpty || min == null || max == null || min < 1 || max < min) {
      setState(() {
        _errorMessage =
            'Saisis un aliment et une fourchette de portions valide en grammes.';
      });
      return;
    }
    if (max > 3000 || _drafts.length >= 10) {
      setState(() {
        _errorMessage = max > 3000
            ? 'La portion maximale ne peut pas dépasser 3 000 g.'
            : 'Dix aliments maximum par analyse.';
      });
      return;
    }
    setState(() {
      _drafts.add(_FoodDraft.manual(name, min, max));
      _manualNameController.clear();
      _manualMinController.clear();
      _manualMaxController.clear();
      _errorMessage = null;
      _analysisTime ??= DateTime.now();
    });
  }

  Future<void> _addPackagedProduct() async {
    final barcode = _manualBarcodeController.text.trim();
    if (barcode.isEmpty) {
      setState(() => _errorMessage = 'Saisis d’abord un code-barres.');
      return;
    }
    setState(() {
      _searchingNutrition = true;
      _errorMessage = null;
    });
    try {
      final record = await _service.lookupOpenFoodFacts(barcode);
      if (record == null) {
        if (mounted) {
          setState(() {
            _errorMessage = 'Produit absent d’Open Food Facts.';
            _searchingNutrition = false;
          });
        }
        return;
      }
      if (mounted) {
        setState(() {
          _drafts.add(
            _FoodDraft.manual(record.name, null, null, source: record),
          );
          _manualBarcodeController.clear();
          _analysisTime ??= DateTime.now();
          _searchingNutrition = false;
        });
      }
    } on MealAnalysisException catch (error) {
      if (mounted) {
        setState(() {
          _searchingNutrition = false;
          _errorMessage = error.message;
        });
      }
    } on ArgumentError catch (error) {
      if (mounted) {
        setState(() {
          _searchingNutrition = false;
          _errorMessage = error.message?.toString() ?? 'Code-barres invalide.';
        });
      }
    } on Exception catch (error) {
      debugPrint('Open Food Facts lookup failed: $error');
      if (mounted) {
        setState(() {
          _searchingNutrition = false;
          _errorMessage =
              'Open Food Facts est indisponible. Réessaie plus tard.';
        });
      }
    }
  }

  Future<void> _chooseFdcSource(int index) async {
    final query = _drafts[index].nameController.text.trim();
    if (query.length < 2) {
      setState(
        () => _errorMessage = 'Saisis un nom plus précis avant la recherche.',
      );
      return;
    }
    setState(() {
      _searchingNutrition = true;
      _errorMessage = null;
    });
    try {
      final foods = await _service.searchFdc(query);
      if (!mounted) return;
      setState(() => _searchingNutrition = false);
      if (foods.isEmpty) {
        setState(
          () => _errorMessage = 'Aucune entrée CIQUAL 2025 trouvée pour « $query ».',
        );
        return;
      }
      final selected = await showModalBottomSheet<FoodNutritionRecord>(
        context: context,
        isScrollControlled: true,
        builder: (context) => _FdcResultsSheet(records: foods),
      );
      if (selected != null && mounted) {
        setState(() {
          _drafts[index].source = selected;
          _errorMessage = null;
        });
        _invalidateConfirmation();
      }
    } on MealAnalysisException catch (error) {
      if (mounted) {
        setState(() {
          _searchingNutrition = false;
          _errorMessage = error.message;
        });
      }
    } on ArgumentError catch (error) {
      if (mounted) {
        setState(() {
          _searchingNutrition = false;
          _errorMessage = error.message?.toString() ?? 'Recherche invalide.';
        });
      }
    } on Exception catch (error) {
      debugPrint('FoodData Central search failed: $error');
      if (mounted) {
        setState(() {
          _searchingNutrition = false;
          _errorMessage =
              'FoodData Central est indisponible. Réessaie plus tard.';
        });
      }
    }
  }

  void _confirmFoods() {
    try {
      final foods = _drafts
          .map((draft) {
            final min = double.tryParse(draft.minController.text.trim());
            final max = double.tryParse(draft.maxController.text.trim());
            final source = draft.source;
            if (min == null || max == null || source == null) {
              throw ArgumentError(
                'Chaque aliment doit avoir une portion et une source nutritionnelle choisies.',
              );
            }
            return ConfirmedMealFood(
              name: draft.nameController.text.trim(),
              portionMinG: min,
              portionMaxG: max,
              visualConfidence: draft.visualConfidence,
              nutritionSource: source,
            );
          })
          .toList(growable: false);
      final range = MealNutritionRange.calculate(foods);
      setState(() {
        _confirmedFoods = foods;
        _nutritionRange = range;
        _confirmed = true;
        _errorMessage = null;
      });
    } on ArgumentError catch (error) {
      setState(() {
        _errorMessage =
            error.message?.toString() ?? 'Données alimentaires invalides.';
      });
    }
  }

  Future<void> _saveAnalysis() async {
    final range = _nutritionRange;
    if (!_confirmed || range == null || _confirmedFoods.isEmpty || _saving) {
      return;
    }
    setState(() {
      _saving = true;
      _errorMessage = null;
    });
    try {
      await DatabaseHelper().saveMealAnalysis(
        userId: widget.userId,
        analyzedAt: _analysisTime ?? DateTime.now(),
        source: _manualMode ? 'manual' : 'photo_ai',
        confirmedFoods: _confirmedFoods,
        nutritionRange: range,
        modelVersion: _modelVersion,
        consentRef: _manualMode ? _manualConsentRef : _photoConsentRef,
      );
      if (!mounted) return;
      _clearDrafts();
      setState(() {
        _saving = false;
        _confirmed = false;
        _nutritionRange = null;
        _confirmedFoods = const [];
        _manualMode = false;
        _showManualEntry = false;
        _externalConsent = false;
        _analysisTime = null;
        _errorMessage = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Résumé nutritionnel enregistré localement.'),
        ),
      );
    } on ArgumentError catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _errorMessage = error.message?.toString() ?? 'Résumé invalide.';
        });
      }
    } on Exception catch (error) {
      debugPrint('Saving meal analysis failed: $error');
      if (mounted) {
        setState(() {
          _saving = false;
          _errorMessage =
              'Impossible d’enregistrer le résumé sur cet appareil.';
        });
      }
    }
  }

  void _removeDraft(int index) {
    setState(() {
      _drafts.removeAt(index).dispose();
      _errorMessage = null;
    });
    _invalidateConfirmation();
  }

  void _clearDrafts() {
    for (final draft in _drafts) {
      draft.dispose();
    }
    _drafts.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SportEnergyColors.background,
      appBar: AppBar(title: const Text('Analyse d’un repas')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildPrivacyNotice(),
          const SizedBox(height: 14),
          if (_cameraActive)
            _buildCamera()
          else if (_pendingPhoto != null)
            _buildPhotoReview()
          else if (_drafts.isNotEmpty || _manualMode)
            _buildFoodReview()
          else
            _buildStartOptions(),
          if (_errorMessage != null) ...[
            const SizedBox(height: 12),
            _message(_errorMessage!, error: true),
          ],
        ],
      ),
    );
  }

  Widget _buildPrivacyNotice() {
    return _card(
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.privacy_tip_outlined, color: SportEnergyColors.lime),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'L’image n’est jamais enregistrée dans le journal. '
              'Les calories ne sont calculées qu’à partir d’aliments, de portions '
              'et de sources que tu confirmes.',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStartOptions() {
    final cameraSupported =
        !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS);
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Photo → suggestions → confirmation', style: _titleStyle),
          const SizedBox(height: 10),
          const Text(
            'Une seule photo sera transmise à OpenRouter via le serveur Sport Energy uniquement '
            'après ton accord et une action séparée. Le fournisseur externe peut '
            'la traiter selon ses conditions; ne photographie pas de personne, '
            'document médical ou donnée sensible. La photo est supprimée de '
            'l’application après la réponse.',
          ),
          const SizedBox(height: 12),
          const Text(
            'Les suggestions visuelles et portions sont approximatives et non '
            'calibrées. Aucun nutriment n’est généré par le modèle : les valeurs '
            'proviennent d’une entrée CIQUAL 2025 ou Open Food Facts choisie par toi.',
          ),
          const SizedBox(height: 18),
          if (cameraSupported)
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _cameraStarting
                    ? null
                    : _externalConsent
                    ? _openCamera
                    : _acceptPhotoConsent,
                icon: _cameraStarting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.camera_alt_outlined),
                label: Text(
                  _cameraStarting
                      ? 'Ouverture…'
                      : _externalConsent
                      ? 'Ouvrir la caméra'
                      : 'J’accepte l’analyse cloud pour cette photo',
                ),
              ),
            ),
          if (!cameraSupported)
            _message(
              'La photo est disponible sur Android et iOS; utilise la saisie manuelle ici.',
            ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _startManualMode,
              icon: const Icon(Icons.edit_note_outlined),
              label: const Text('Continuer sans photo'),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Sources : ANSES CIQUAL 2025 (Etalab 2.0) pour les aliments génériques; '
            'Open Food Facts (ODbL) pour les produits emballés. Les recettes locales '
            'ne possèdent pas encore de composition nutritionnelle validée.',
            style: TextStyle(
              color: SportEnergyColors.textSecondary,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCamera() {
    final controller = _cameraController;
    return _card(
      child: Column(
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.circle, size: 10, color: SportEnergyColors.error),
              SizedBox(width: 8),
              Text('Caméra active — aucune vidéo n’est enregistrée'),
            ],
          ),
          const SizedBox(height: 12),
          if (controller != null && controller.value.isInitialized)
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(height: 300, child: CameraPreview(controller)),
            )
          else
            const SizedBox(
              height: 200,
              child: Center(child: CircularProgressIndicator()),
            ),
          const SizedBox(height: 12),
          const Text(
            'Cadre uniquement l’assiette et évite les personnes ou documents.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: controller == null ? null : _capturePhoto,
            icon: const Icon(Icons.photo_camera_outlined),
            label: const Text('Prendre une photo'),
          ),
          TextButton(
            onPressed: () async {
              await _releaseCamera();
              if (mounted) setState(() => _cameraActive = false);
            },
            child: const Text('Fermer la caméra'),
          ),
        ],
      ),
    );
  }

  Widget _buildPhotoReview() {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Photo temporaire', style: _titleStyle),
          const SizedBox(height: 10),
          if (_photoPreview != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.memory(
                _photoPreview!,
                height: 260,
                fit: BoxFit.contain,
              ),
            ),
          const SizedBox(height: 12),
          const Text(
            'Elle sera transmise une seule fois à OpenRouter après ton action '
            'ci-dessous, puis supprimée de l’app. N’envoie pas la photo si un '
            'élément privé est visible.',
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _photoSending ? null : _sendPhotoForAnalysis,
            icon: _photoSending
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.cloud_upload_outlined),
            label: Text(
              _photoSending
                  ? 'Analyse en cours…'
                  : 'Envoyer cette photo pour obtenir des suggestions',
            ),
          ),
          TextButton(
            onPressed: _photoSending ? null : _discardPhoto,
            child: const Text('Supprimer la photo'),
          ),
        ],
      ),
    );
  }

  Widget _buildFoodReview() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _manualMode ? 'Saisie manuelle' : 'Vérifie les suggestions',
                style: _titleStyle,
              ),
              const SizedBox(height: 8),
              const Text(
                'Choisis l’aliment exact dans la source et ajuste la fourchette '
                'de portions. La confiance visuelle de l’IA n’est pas une '
                'probabilité validée.',
              ),
              if (!_manualMode) ...[
                const SizedBox(height: 8),
                Text(
                  'Modèle de vision : $_modelVersion',
                  style: const TextStyle(
                    color: SportEnergyColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (_drafts.isEmpty)
          _card(
            child: const Text(
              'Aucune suggestion à confirmer. Ajoute les aliments manuellement.',
            ),
          ),
        for (var index = 0; index < _drafts.length; index++)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _buildDraftCard(index),
          ),
        if (_showManualEntry || _drafts.isEmpty || _manualMode) ...[
          _buildManualEntry(),
          const SizedBox(height: 12),
        ] else
          TextButton.icon(
            onPressed: () => setState(() => _showManualEntry = true),
            icon: const Icon(Icons.add),
            label: const Text('Ajouter un aliment manuellement'),
          ),
        if (_searchingNutrition) const LinearProgressIndicator(),
        if (_confirmed && _nutritionRange != null)
          _buildNutritionResult(_nutritionRange!),
        if (!_confirmed)
          FilledButton.icon(
            onPressed: _drafts.isEmpty ? null : _confirmFoods,
            icon: const Icon(Icons.fact_check_outlined),
            label: const Text('Confirmer les aliments et calculer'),
          ),
        if (_confirmed)
          FilledButton.icon(
            onPressed: _saving ? null : _saveAnalysis,
            icon: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save_outlined),
            label: Text(
              _saving ? 'Enregistrement…' : 'Enregistrer le résumé local',
            ),
          ),
        TextButton(
          onPressed: _resetAnalysis,
          child: const Text('Annuler sans enregistrer'),
        ),
      ],
    );
  }

  Widget _buildDraftCard(int index) {
    final draft = _drafts[index];
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('Aliment ${index + 1}', style: _titleStyle)),
              IconButton(
                tooltip: 'Retirer cet aliment',
                onPressed: () => _removeDraft(index),
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
          TextField(
            controller: draft.nameController,
            onChanged: (_) {
              draft.source = null;
              _invalidateConfirmation();
            },
            decoration: const InputDecoration(
              labelText: 'Nom à confirmer',
              border: OutlineInputBorder(),
            ),
          ),
          if (draft.visualConfidence != null) ...[
            const SizedBox(height: 6),
            Text(
              'Indice visuel IA : ${(draft.visualConfidence! * 100).round()} % '
              '(non calibré)',
              style: const TextStyle(
                color: SportEnergyColors.warning,
                fontSize: 12,
              ),
            ),
            if (draft.alternatives.isNotEmpty)
              Wrap(
                spacing: 6,
                children: [
                  for (final alternative in draft.alternatives)
                    ActionChip(
                      label: Text(alternative),
                      onPressed: () {
                        setState(() {
                          draft.nameController.text = alternative;
                          draft.source = null;
                        });
                        _invalidateConfirmation();
                      },
                    ),
                ],
              ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _portionField(
                  controller: draft.minController,
                  label: 'Minimum (g)',
                  onChanged: (_) => _invalidateConfirmation(),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _portionField(
                  controller: draft.maxController,
                  label: 'Maximum (g)',
                  onChanged: (_) => _invalidateConfirmation(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (draft.source == null)
            OutlinedButton.icon(
              onPressed: _searchingNutrition
                  ? null
                  : () => _chooseFdcSource(index),
              icon: const Icon(Icons.search),
              label: const Text('Choisir une entrée CIQUAL 2025'),
            )
          else ...[
            _sourceSummary(draft.source!),
            TextButton.icon(
              onPressed: () => _chooseFdcSource(index),
              icon: const Icon(Icons.swap_horiz),
              label: const Text('Changer la source CIQUAL'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildManualEntry() {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Ajouter un aliment ou une recette locale', style: _titleStyle),
          const SizedBox(height: 8),
          const Text(
            'Les noms et portions de la liste tunisienne sont des suggestions '
            'éditables; ils ne contiennent pas de valeurs nutritionnelles vérifiées.',
          ),
          const SizedBox(height: 10),
          if (_loadingLocalDishes)
            const LinearProgressIndicator()
          else if (_localDishNames.isNotEmpty)
            DropdownButtonFormField<String>(
              initialValue: _selectedLocalDish,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Plat tunisien publié (facultatif)',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final name in _localDishNames)
                  DropdownMenuItem(value: name, child: Text(name)),
              ],
              onChanged: (value) {
                setState(() {
                  _selectedLocalDish = value;
                  if (value != null) _manualNameController.text = value;
                });
              },
            )
          else
            const Text(
              'Aucun plat tunisien publié. Saisis le nom et ses ingrédients '
              'manuellement; les valeurs nutritionnelles exigent une source '
              'vérifiée pour chaque ingrédient.',
              style: TextStyle(color: SportEnergyColors.textSecondary),
            ),
          const SizedBox(height: 10),
          TextField(
            controller: _manualNameController,
            decoration: const InputDecoration(
              labelText: 'Aliment, ingrédient ou plat',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _portionField(
                  controller: _manualMinController,
                  label: 'Minimum (g)',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _portionField(
                  controller: _manualMaxController,
                  label: 'Maximum (g)',
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _addManualFood,
            icon: const Icon(Icons.add),
            label: const Text('Ajouter à la confirmation'),
          ),
          const Divider(height: 24),
          TextField(
            controller: _manualBarcodeController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Code-barres d’un produit emballé (facultatif)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _searchingNutrition ? null : _addPackagedProduct,
            icon: const Icon(Icons.qr_code_scanner_outlined),
            label: const Text('Rechercher dans Open Food Facts'),
          ),
        ],
      ),
    );
  }

  Widget _buildNutritionResult(MealNutritionRange range) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: _card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Estimation sourcée — fourchette', style: _titleStyle),
            const SizedBox(height: 10),
            Text(
              '${_number(range.energyMinKcal)}–${_number(range.energyMaxKcal)} kcal',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: SportEnergyColors.lime,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Protéines ${_number(range.proteinMinG)}–${_number(range.proteinMaxG)} g'
              ' • Glucides ${_number(range.carbohydrateMinG)}–${_number(range.carbohydrateMaxG)} g'
              ' • Lipides ${_number(range.fatMinG)}–${_number(range.fatMaxG)} g',
            ),
            const SizedBox(height: 10),
            const Text(
              'La fourchette reflète uniquement les portions min/max saisies. '
              'Elle ne tient pas compte des variations de recette, cuisson ou marque.',
              style: TextStyle(
                color: SportEnergyColors.textSecondary,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sourceSummary(FoodNutritionRecord record) {
    final values = record.nutrientsPer100G;
    final complete = values.isComplete;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: SportEnergyColors.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: SportEnergyColors.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            record.name,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text('${record.source} • ${record.dataType} • ${record.sourceId}'),
          Text(record.sourceUrl, style: const TextStyle(fontSize: 11)),
          const SizedBox(height: 4),
          Text(
            complete
                ? 'Pour 100 g : ${_number(values.energyKcal!)} kcal, '
                      '${_number(values.proteinG!)} g protéines, '
                      '${_number(values.carbohydrateG!)} g glucides, '
                      '${_number(values.fatG!)} g lipides'
                : 'Valeurs incomplètes : cette entrée ne peut pas servir au calcul.',
            style: TextStyle(
              color: complete
                  ? SportEnergyColors.textPrimary
                  : SportEnergyColors.warning,
            ),
          ),
        ],
      ),
    );
  }

  Widget _portionField({
    required TextEditingController controller,
    required String label,
    ValueChanged<String>? onChanged,
  }) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: false),
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: label,
        suffixText: 'g',
        border: const OutlineInputBorder(),
      ),
    );
  }

  Widget _card({required Widget child}) {
    return Card(
      color: SportEnergyColors.surface,
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    );
  }

  Widget _message(String message, {bool error = false}) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: error
            ? SportEnergyColors.error.withValues(alpha: 0.12)
            : SportEnergyColors.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(message, textAlign: TextAlign.center),
    );
  }

  TextStyle? get _titleStyle => Theme.of(context).textTheme.titleMedium;

  String _number(double value) => value.toStringAsFixed(1);

  Future<void> _resetAnalysis() async {
    await _releaseCamera();
    await _discardPhoto();
    _clearDrafts();
    if (mounted) {
      setState(() {
        _externalConsent = false;
        _cameraActive = false;
        _manualMode = false;
        _showManualEntry = false;
        _confirmed = false;
        _nutritionRange = null;
        _confirmedFoods = const [];
        _analysisTime = null;
        _modelVersion = _manualModelVersion;
        _errorMessage = null;
        _selectedLocalDish = null;
      });
    }
  }
}

class _FoodDraft {
  final TextEditingController nameController;
  final TextEditingController minController;
  final TextEditingController maxController;
  final List<String> alternatives;
  final double? visualConfidence;
  FoodNutritionRecord? source;

  _FoodDraft({
    required String name,
    required String min,
    required String max,
    this.alternatives = const [],
    this.visualConfidence,
    this.source,
  }) : nameController = TextEditingController(text: name),
       minController = TextEditingController(text: min),
       maxController = TextEditingController(text: max);

  factory _FoodDraft.fromSuggestion(MealFoodSuggestion suggestion) {
    return _FoodDraft(
      name: suggestion.name,
      min: suggestion.portionMinG.round().toString(),
      max: suggestion.portionMaxG.round().toString(),
      alternatives: suggestion.alternatives,
      visualConfidence: suggestion.visualConfidence,
    );
  }

  factory _FoodDraft.manual(
    String name,
    double? min,
    double? max, {
    FoodNutritionRecord? source,
  }) {
    return _FoodDraft(
      name: name,
      min: min?.round().toString() ?? '',
      max: max?.round().toString() ?? '',
      source: source,
    );
  }

  void dispose() {
    nameController.dispose();
    minController.dispose();
    maxController.dispose();
  }
}

class _FdcResultsSheet extends StatelessWidget {
  final List<FoodNutritionRecord> records;

  const _FdcResultsSheet({required this.records});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        builder: (context, scrollController) => ListView(
          controller: scrollController,
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Choisis la correspondance CIQUAL 2025',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 6),
            const Text(
              'Valeurs par 100 g. Vérifie l’état cru/cuit et la description.',
            ),
            for (final record in records)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(vertical: 4),
                title: Text(record.name),
                subtitle: Text(
                  '${record.dataType} • ${record.nutrientsPer100G.isComplete ? _summaryValues(record.nutrientsPer100G) : 'Nutriments incomplets'}',
                ),
                trailing: Icon(
                  record.nutrientsPer100G.isComplete
                      ? Icons.check_circle_outline
                      : Icons.block,
                ),
                enabled: record.nutrientsPer100G.isComplete,
                onTap: record.nutrientsPer100G.isComplete
                    ? () => Navigator.pop(context, record)
                    : null,
              ),
            const SizedBox(height: 12),
            const Text(
              '${MealAnalysisService.ciqualAttribution} • Licence Etalab 2.0',
              style: TextStyle(color: SportEnergyColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  static String _summaryValues(FoodNutritionValues value) {
    return '${value.energyKcal!.toStringAsFixed(0)} kcal / 100 g';
  }
}
