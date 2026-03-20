import 'package:flutter/material.dart';

abstract class AppColors {
  // ── Brand ────────────────────────────────────────────────────────────────
  static const primary = Color(0xFF6366F1);       // Indigo-500
  static const primaryLight = Color(0xFF818CF8);  // Indigo-400
  static const primaryDark = Color(0xFF4F46E5);   // Indigo-600

  // ── Status ───────────────────────────────────────────────────────────────
  static const todo = Color(0xFF94A3B8);          // Slate-400
  static const inProgress = Color(0xFFF59E0B);    // Amber-500
  static const done = Color(0xFF22C55E);          // Green-500
  static const archived = Color(0xFF64748B);      // Slate-500

  // ── Priority ─────────────────────────────────────────────────────────────
  static const priorityLow = Color(0xFF22C55E);
  static const priorityMedium = Color(0xFFF59E0B);
  static const priorityHigh = Color(0xFFEF4444);
  static const priorityCritical = Color(0xFF7C3AED);

  // ── Semantic ─────────────────────────────────────────────────────────────
  static const error = Color(0xFFEF4444);
  static const success = Color(0xFF22C55E);
  static const warning = Color(0xFFF59E0B);
  static const info = Color(0xFF3B82F6);

  // ── Light Surface ────────────────────────────────────────────────────────
  static const lightBackground = Color(0xFFF8FAFC);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightDivider = Color(0xFFE2E8F0);

  // ── Dark Surface ─────────────────────────────────────────────────────────
  static const darkBackground = Color(0xFF0F172A);
  static const darkSurface = Color(0xFF1E293B);
  static const darkDivider = Color(0xFF334155);
}
