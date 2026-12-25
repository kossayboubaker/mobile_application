import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:projetmobile/services/cv_anatomy_data.dart';

void main() {
  group('CvAnatomyData', () {
    test('exposes the ten required muscle groups with unique ids', () {
      expect(CvAnatomyData.groups, hasLength(10));
      final ids = CvAnatomyData.groups.map((group) => group.id).toSet();
      expect(ids, hasLength(10));
      for (final group in CvAnatomyData.groups) {
        expect(group.nameFr.trim(), isNotEmpty);
        expect(group.explanation.trim(), isNotEmpty);
        expect(group.gltfNodes, isNotEmpty);
      }
    });

    test('every CV exercise role references a known group', () {
      final knownIds = CvAnatomyData.groups.map((group) => group.id).toSet();
      final ids = CvAnatomyData.cvExercises.map((spec) => spec.id).toList();
      expect(ids, hasLength(6));
      for (final exerciseId in ids) {
        final roles = CvAnatomyData.rolesFor(exerciseId);
        expect(roles, isNotEmpty, reason: exerciseId);
        for (final entry in roles.entries) {
          expect(knownIds, contains(entry.key));
          expect(CvAnatomyData.roleColors, contains(entry.value));
        }
      }
    });

    test('maps legacy French muscle names to group ids', () {
      expect(CvAnatomyData.groupIdForLegacyName('Pectoraux'), 'chest');
      expect(CvAnatomyData.groupIdForLegacyName('Dorsaux'), 'back');
      expect(CvAnatomyData.groupIdForLegacyName('Quadriceps'), 'quadriceps');
      expect(CvAnatomyData.legacyNameForGroupId('chest'), 'Pectoraux');
      expect(CvAnatomyData.groupIdForLegacyName('Inconnu'), 'chest');
    });

    test('declared GLB anatomy asset exists and is a valid glTF binary', () {
      final file = File(CvAnatomyData.modelAsset);
      expect(file.existsSync(), isTrue);
      final bytes = file.readAsBytesSync();
      expect(bytes.length, greaterThan(1000));
      expect(String.fromCharCodes(bytes.sublist(0, 4)), 'glTF');
    });
  });
}
