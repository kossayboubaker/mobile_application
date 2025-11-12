// lib/models/training_program.dart

import 'dart:convert';

class TrainingProgram {
  final String id;
  final String name;
  final String goal;
  final int duration; // in weeks
  final List<String> exerciseIds;
  final Map<String, List<String>> schedule;

  TrainingProgram({
    required this.id,
    required this.name,
    required this.goal,
    required this.duration,
    required this.exerciseIds,
    this.schedule = const {},
  });

  factory TrainingProgram.fromJson(Map<String, dynamic> json) {
    return TrainingProgram(
      id: json['id'] as String,
      name: json['name'] as String,
      goal: json['goal'] as String? ?? '',
      duration: json['duration'] as int,
      exerciseIds: List<String>.from(jsonDecode(json['exerciseIds'] as String) as List),
      schedule: Map<String, List<String>>.from(
        (json['schedule'] != null)
            ? Map<String, dynamic>.from(jsonDecode(json['schedule'] as String))
                .map((k, v) => MapEntry(k, List<String>.from(v as List)))
            : {},
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'goal': goal,
      'duration': duration,
      'exerciseIds': jsonEncode(exerciseIds),
      'schedule': jsonEncode(schedule),
    };
  }
}