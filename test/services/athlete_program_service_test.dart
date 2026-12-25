import 'package:flutter_test/flutter_test.dart';
import 'package:projetmobile/services/athlete_program_service.dart';
import 'package:projetmobile/services/mongo_api_service.dart';

void main() {
  group('AthleteProgramService', () {
    test('n\'est disponible que lorsqu\'une session existe', () {
      // Aucun jeton défini dans ce test : la session est absente.
      expect(MongoApiService.hasSession, isFalse);
      expect(AthleteProgramService.isAvailable, isFalse);
    });

    test('expose un client constant sans état partagé', () {
      const service = AthleteProgramService();
      expect(service, isNotNull);
    });
  });

  group('ProgramLabels', () {
    test('traduit les matériels connus', () {
      expect(ProgramLabels.equipmentLabel('bodyweight'), 'Poids du corps');
      expect(ProgramLabels.equipmentLabel('barbell'), 'Barre');
      expect(ProgramLabels.equipmentLabel('dumbbell'), 'Haltères');
    });

    test('conserve un matériel inconnu sans le masquer', () {
      expect(ProgramLabels.equipmentLabel('trap-bar'), 'trap-bar');
    });

    test('traduit les niveaux de difficulté et gère l\'absence', () {
      expect(ProgramLabels.difficultyLabel('debutant'), 'Débutant');
      expect(ProgramLabels.difficultyLabel('avance'), 'Avancé');
      expect(ProgramLabels.difficultyLabel(null), '—');
    });
  });
}
