import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'database_helper.dart';
import '../models/meal.dart';

class NutritionService {
  final DatabaseHelper _db = DatabaseHelper();

  // Initialize tables if needed
  Future<void> init() async {
    final db = await _db.database;
    await db.execute('''
      CREATE TABLE IF NOT EXISTS meals (
        id TEXT PRIMARY KEY,
        name TEXT,
        description TEXT,
        calories INTEGER,
        protein REAL,
        carbs REAL,
        fats REAL,
        imageUrl TEXT
      );
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS meal_assignments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        mealId TEXT,
        athleteId TEXT,
        assignedAt INTEGER
      );
    ''');
  }

  // CRUD - Meals
  Future<void> createMeal(Meal meal) async {
    final db = await _db.database;
    await db.insert('meals', meal.toJson(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Meal>> getAllMeals() async {
    final db = await _db.database;
    final rows = await db.query('meals', orderBy: 'name ASC');
    return rows.map((r) => Meal.fromJson(r)).toList();
  }

  Future<Meal?> getMealById(String id) async {
    final db = await _db.database;
    final rows = await db.query('meals', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return Meal.fromJson(rows.first);
  }

  Future<void> updateMeal(Meal meal) async {
    final db = await _db.database;
    await db.update('meals', meal.toJson(), where: 'id = ?', whereArgs: [meal.id]);
  }

  Future<void> deleteMeal(String id) async {
    final db = await _db.database;
    await db.delete('meals', where: 'id = ?', whereArgs: [id]);
    await db.delete('meal_assignments', where: 'mealId = ?', whereArgs: [id]);
  }

  // Assignments
  Future<void> assignMealToAthlete({required String mealId, required String athleteId}) async {
    final db = await _db.database;
    await db.insert('meal_assignments', {
      'mealId': mealId,
      'athleteId': athleteId,
      'assignedAt': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<void> unassignMealFromAthlete({required String mealId, required String athleteId}) async {
    final db = await _db.database;
    await db.delete('meal_assignments', where: 'mealId = ? AND athleteId = ?', whereArgs: [mealId, athleteId]);
  }

  Future<List<Map<String, dynamic>>> getMealsForAthlete(String athleteId) async {
    final db = await _db.database;
    final rows = await db.rawQuery('''
      SELECT m.*, ma.assignedAt FROM meals m
      JOIN meal_assignments ma ON ma.mealId = m.id
      WHERE ma.athleteId = ?
      ORDER BY ma.assignedAt DESC
    ''', [athleteId]);

    return rows;
  }
}
