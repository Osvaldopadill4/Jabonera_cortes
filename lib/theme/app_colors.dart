import 'package:flutter/material.dart';

/// Paleta pastel amigable para modo claro y oscuro.
class AppColors {
  AppColors._();

  // Acentos principales
  static const Color primaryMint = Color(0xFF4FB394);
  static const Color primaryMintLight = Color(0xFFDFF4EC);
  static const Color secondaryLavender = Color(0xFF837AE0);
  static const Color secondaryLavenderLight = Color(0xFFEBE9FC);

  // Semánticos pastel (llamativos sin cansar la vista)
  static const Color ventas = Color(0xFF47B38E);
  static const Color ventasSoft = Color(0xFFE2F5EE);
  static const Color gastos = Color(0xFFE37870);
  static const Color gastosSoft = Color(0xFFFCE9E7);
  static const Color balance = Color(0xFF5B99E3);
  static const Color balanceSoft = Color(0xFFE5F0FC);
  static const Color monedas = Color(0xFFE2A84B);
  static const Color monedasSoft = Color(0xFFFCF3E1);

  // Turnos
  static const Color matutino = Color(0xFFE8A24A);
  static const Color matutinoSoft = Color(0xFFFEF2DF);
  static const Color vespertino = Color(0xFF7D74DC);
  static const Color vespertinoSoft = Color(0xFFECEAFE);

  // Superficies modo claro
  static const Color lightBg = Color(0xFFFAF8F5);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0xFFE9E4DC);
  static const Color lightText = Color(0xFF262A30);
  static const Color lightTextMuted = Color(0xFF6B7280);

  // Superficies modo oscuro
  static const Color darkBg = Color(0xFF15181C);
  static const Color darkSurface = Color(0xFF1F242B);
  static const Color darkSurfaceAlt = Color(0xFF272D36);
  static const Color darkBorder = Color(0xFF323944);
  static const Color darkText = Color(0xFFF1F3F5);
  static const Color darkTextMuted = Color(0xFF9CA3AF);
}
