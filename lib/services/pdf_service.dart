import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import '../models/utilisateur.dart';
import '../models/workout.dart';
import '../models/meal.dart';
import 'package:intl/intl.dart';

class PDFService {
  /// Generate a professional PDF report with athlete details, workouts, IMC, and meals
  static Future<File> generateAthletePDF({
    required Utilisateur user,
    required List<Workout> assignedWorkouts,
    required List<Meal> assignedMeals,
    required int workoutsThisWeek,
    required int caloriesBurned,
  }) async {
    final pdf = pw.Document();

    // Calculate IMC if height and weight are available
    double? imc;
    String imcStatus = 'N/A';
    if (user.height != null && user.weight != null && user.height! > 0) {
      imc = user.weight! / ((user.height! / 100) * (user.height! / 100));
      if (imc < 18.5) {
        imcStatus = 'Insuffisant';
      } else if (imc < 25) {
        imcStatus = 'Normal';
      } else if (imc < 30) {
        imcStatus = 'Surpoids';
      } else {
        imcStatus = 'Obésité';
      }
    }

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (context) => [
          // Header with title
          pw.Container(
            decoration: pw.BoxDecoration(
              border: pw.Border(
                bottom: pw.BorderSide(width: 2, color: PdfColors.blue900),
              ),
            ),
            padding: const pw.EdgeInsets.only(bottom: 20),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'RAPPORT DE SUIVI ATHLÈTE',
                  style: pw.TextStyle(
                    fontSize: 28,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.blue900,
                  ),
                ),
                pw.SizedBox(height: 8),
                pw.Text(
                  'Généré le ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())}',
                  style: pw.TextStyle(
                    fontSize: 12,
                    color: PdfColors.grey700,
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 30),

          // User Information Section
          pw.Container(
            decoration: pw.BoxDecoration(
              border: pw.Border.all(width: 1, color: PdfColors.grey400),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
            ),
            padding: const pw.EdgeInsets.all(20),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'INFORMATIONS PERSONNELLES',
                  style: pw.TextStyle(
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.blue900,
                  ),
                ),
                pw.SizedBox(height: 15),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    _buildInfoRow('Nom:', '${user.prenom} ${user.nom}'),
                    pw.SizedBox(height: 8),
                    _buildInfoRow('Email:', user.email),
                    pw.SizedBox(height: 8),
                    _buildInfoRow('Rôle:', user.role),
                    pw.SizedBox(height: 8),
                    _buildInfoRow('Âge:', '${user.age ?? 'N/A'} ans'),
                    pw.SizedBox(height: 8),
                    _buildInfoRow('Genre:', user.gender ?? 'N/A'),
                    pw.SizedBox(height: 8),
                    _buildInfoRow(
                      'Membre depuis:',
                      DateFormat('dd/MM/yyyy').format(user.createdAt),
                    ),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 25),

          // IMC and Physical Metrics Section
          if (imc != null)
            pw.Column(
              children: [
                pw.Container(
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(width: 1, color: PdfColors.grey400),
                    borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
                  ),
                  padding: const pw.EdgeInsets.all(20),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'MÉTRIQUES PHYSIQUES',
                        style: pw.TextStyle(
                          fontSize: 16,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.blue900,
                        ),
                      ),
                      pw.SizedBox(height: 15),
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          _buildInfoRow('Taille:', '${user.height} cm'),
                          pw.SizedBox(height: 8),
                          _buildInfoRow('Poids:', '${user.weight} kg'),
                          pw.SizedBox(height: 8),
                          _buildInfoRow(
                            'IMC:',
                            '${imc.toStringAsFixed(1)} kg/m²',
                          ),
                          pw.SizedBox(height: 8),
                          _buildInfoRow('Statut IMC:', imcStatus),
                        ],
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 25),
              ],
            ),

          // Weekly Stats Section
          pw.Container(
            decoration: pw.BoxDecoration(
              border: pw.Border.all(width: 1, color: PdfColors.grey400),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
            ),
            padding: const pw.EdgeInsets.all(20),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'STATISTIQUES HEBDOMADAIRES',
                  style: pw.TextStyle(
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.blue900,
                  ),
                ),
                pw.SizedBox(height: 15),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    _buildInfoRow(
                      'Séances cette semaine:',
                      '$workoutsThisWeek',
                    ),
                    pw.SizedBox(height: 8),
                    _buildInfoRow(
                      'Calories brûlées:',
                      '$caloriesBurned kcal',
                    ),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 25),

          // Assigned Workouts Section
          pw.Container(
            decoration: pw.BoxDecoration(
              border: pw.Border.all(width: 1, color: PdfColors.grey400),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
            ),
            padding: const pw.EdgeInsets.all(20),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'ENTRAÎNEMENTS ASSIGNÉS',
                  style: pw.TextStyle(
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.blue900,
                  ),
                ),
                pw.SizedBox(height: 15),
                if (assignedWorkouts.isEmpty)
                  pw.Text(
                    'Aucun entraînement assigné',
                    style: pw.TextStyle(color: PdfColors.grey600),
                  )
                else
                  pw.Column(
                    children: assignedWorkouts.map((workout) {
                      return pw.Container(
                        margin: const pw.EdgeInsets.only(bottom: 12),
                        padding: const pw.EdgeInsets.all(12),
                        decoration: pw.BoxDecoration(
                          border: pw.Border.all(
                            width: 1,
                            color: PdfColors.grey300,
                          ),
                          borderRadius:
                              const pw.BorderRadius.all(pw.Radius.circular(6)),
                        ),
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text(
                              workout.name,
                              style: pw.TextStyle(
                                fontSize: 13,
                                fontWeight: pw.FontWeight.bold,
                              ),
                            ),
                            pw.SizedBox(height: 6),
                            pw.Text(
                              workout.description,
                              style: pw.TextStyle(
                                fontSize: 11,
                                color: PdfColors.grey700,
                              ),
                            ),
                            pw.SizedBox(height: 8),
                            pw.Column(
                              crossAxisAlignment: pw.CrossAxisAlignment.start,
                              children: [
                                pw.Text(
                                  'Durée: ${workout.totalDuration} min',
                                  style: const pw.TextStyle(fontSize: 10),
                                ),
                                pw.SizedBox(height: 4),
                                pw.Text(
                                  'Difficultés: ${workout.difficulty}',
                                  style: const pw.TextStyle(fontSize: 10),
                                ),
                                pw.SizedBox(height: 4),
                                pw.Text(
                                  'Calories: ${workout.caloriesBurned}',
                                  style: const pw.TextStyle(fontSize: 10),
                                ),
                              ],
                            ),
                            if (workout.exercises.isNotEmpty) ...[
                              pw.SizedBox(height: 8),
                              pw.Text(
                                'Exercices (${workout.exercises.length}):',
                                style: pw.TextStyle(
                                  fontSize: 10,
                                  fontWeight: pw.FontWeight.bold,
                                ),
                              ),
                              pw.SizedBox(height: 4),
                              pw.Text(
                                workout.exercises
                                    .map((e) => '• ${e.name}')
                                    .join('\n'),
                                style: const pw.TextStyle(fontSize: 9),
                              ),
                            ],
                          ],
                        ),
                      );
                    }).toList(),
                  ),
              ],
            ),
          ),
          pw.SizedBox(height: 25),

          // Assigned Meals Section
          pw.Container(
            decoration: pw.BoxDecoration(
              border: pw.Border.all(width: 1, color: PdfColors.grey400),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
            ),
            padding: const pw.EdgeInsets.all(20),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'REPAS ASSIGNÉS PAR LE NUTRITIONNISTE',
                  style: pw.TextStyle(
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.blue900,
                  ),
                ),
                pw.SizedBox(height: 15),
                if (assignedMeals.isEmpty)
                  pw.Text(
                    'Aucun repas assigné',
                    style: pw.TextStyle(color: PdfColors.grey600),
                  )
                else
                  pw.Column(
                    children: assignedMeals.map((meal) {
                      return pw.Container(
                        margin: const pw.EdgeInsets.only(bottom: 12),
                        padding: const pw.EdgeInsets.all(12),
                        decoration: pw.BoxDecoration(
                          border: pw.Border.all(
                            width: 1,
                            color: PdfColors.grey300,
                          ),
                          borderRadius:
                              const pw.BorderRadius.all(pw.Radius.circular(6)),
                        ),
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text(
                              meal.name,
                              style: pw.TextStyle(
                                fontSize: 13,
                                fontWeight: pw.FontWeight.bold,
                              ),
                            ),
                            pw.SizedBox(height: 6),
                            pw.Text(
                              meal.description,
                              style: pw.TextStyle(
                                fontSize: 11,
                                color: PdfColors.grey700,
                              ),
                            ),
                            pw.SizedBox(height: 8),
                            pw.Column(
                              crossAxisAlignment: pw.CrossAxisAlignment.start,
                              children: [
                                pw.Text(
                                  'Calories: ${meal.calories} kcal',
                                  style: const pw.TextStyle(fontSize: 10),
                                ),
                                pw.SizedBox(height: 4),
                                pw.Text(
                                  'Protéines: ${meal.protein}g',
                                  style: const pw.TextStyle(fontSize: 10),
                                ),
                                pw.SizedBox(height: 4),
                                pw.Text(
                                  'Glucides: ${meal.carbs}g',
                                  style: const pw.TextStyle(fontSize: 10),
                                ),
                                pw.SizedBox(height: 4),
                                pw.Text(
                                  'Lipides: ${meal.fats}g',
                                  style: const pw.TextStyle(fontSize: 10),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
              ],
            ),
          ),
          pw.SizedBox(height: 40),

          // Footer
          pw.Container(
            decoration: pw.BoxDecoration(
              border: pw.Border(
                top: pw.BorderSide(width: 1, color: PdfColors.grey400),
              ),
            ),
            padding: const pw.EdgeInsets.only(top: 20),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'Sport Energy - Rapport Confidentiel',
                  style: pw.TextStyle(
                    fontSize: 10,
                    color: PdfColors.grey600,
                  ),
                ),
                pw.SizedBox(height: 8),
                pw.Text(
                  DateFormat('dd/MM/yyyy').format(DateTime.now()),
                  style: pw.TextStyle(
                    fontSize: 10,
                    color: PdfColors.grey600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    // Save the PDF
    final output = await getApplicationDocumentsDirectory();
    final fileName =
        'Rapport_Athlete_${user.prenom}_${user.nom}_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.pdf';
    final file = File('${output.path}/$fileName');
    await file.writeAsBytes(await pdf.save());

    return file;
  }

  static pw.Widget _buildInfoRow(String label, String value) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(
          width: 110,
          child: pw.Text(
            label,
            style: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 11,
            ),
          ),
        ),
        pw.Flexible(
          child: pw.Text(
            value,
            style: const pw.TextStyle(fontSize: 11),
          ),
        ),
      ],
    );
  }
}
