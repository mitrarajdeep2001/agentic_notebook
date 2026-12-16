import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  static const bg = Color(0xFFFFFFFF);
  static const surface = Color(0xFFFAFAFA);
  static const surfaceAlt = Color(0xFFF8FAFC);
  static const ink = Color(0xFF0F172A);
  static const inkDark = Color(0xFF111827);
  static const muted = Color(0xFF64748B);
  static const border = Color(0xFFE2E8F0);
  static const borderLight = Color(0xFFF1F5F9);
  static const ctaBlack = Color(0xFF111111);

  static const indigo = Color(0xFF6366F1);
  static const violet = Color(0xFF8B5CF6);
  static const magenta = Color(0xFFD946EF);
  static const emerald = Color(0xFF10B981);
  static const amber = Color(0xFFF59E0B);
  static const cyan = Color(0xFF06B6D4);
  static const rose = Color(0xFFF43F5E);

  static const brandGradient = LinearGradient(
    colors: [indigo, violet, magenta],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const darkBannerGradient = LinearGradient(
    colors: [Color(0xFF0F1035), Color(0xFF2E1065), Color(0xFF3B0764)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

class AppTheme {
  static ThemeData light() {
    final fontFamily = GoogleFonts.getFont('Plus Jakarta Sans').fontFamily;
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: AppColors.bg,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.violet,
        surface: AppColors.bg,
      ),
    );
    return base.copyWith(
      textTheme: base.textTheme.apply(
        bodyColor: AppColors.ink,
        displayColor: AppColors.ink,
        fontFamily: fontFamily,
      ),
      dividerColor: AppColors.border,
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.bg,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.violet, width: 1.6),
        ),
      ),
    );
  }

  static TextStyle handwritten({
    double size = 24,
    Color color = AppColors.ink,
    FontWeight weight = FontWeight.w700,
  }) {
    return GoogleFonts.getFont(
      'Caveat',
      fontSize: size,
      color: color,
      fontWeight: weight,
      height: 1.15,
    );
  }

  static TextStyle mono({
    double size = 12.5,
    Color color = const Color(0xFFE2E8F0),
  }) {
    return GoogleFonts.getFont(
      'JetBrains Mono',
      fontSize: size,
      color: color,
      height: 1.45,
    );
  }
}

class BrandLogo extends StatelessWidget {
  final double iconSize;
  final double fontSize;
  final bool darkText;
  final VoidCallback? onTap;

  const BrandLogo({
    super.key,
    this.iconSize = 32,
    this.fontSize = 17,
    this.darkText = true,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final content = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: iconSize,
          height: iconSize,
          decoration: BoxDecoration(
            gradient: AppColors.brandGradient,
            borderRadius: BorderRadius.circular(9),
            boxShadow: [
              BoxShadow(
                color: AppColors.violet.withValues(alpha: 0.25),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Icon(
            Icons.edit_note_rounded,
            color: Colors.white,
            size: iconSize * 0.64,
          ),
        ),
        const SizedBox(width: 10),
        Text(
          'Agentic Notebook',
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
            color: darkText ? AppColors.ink : Colors.white,
          ),
        ),
      ],
    );
    if (onTap == null) return content;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: content,
      ),
    );
  }
}

Color parseHexColor(String hex, [Color fallback = AppColors.ink]) {
  try {
    var clean = hex.replaceAll('#', '').trim();
    if (clean.length == 6) clean = 'FF$clean';
    if (clean.length == 8) {
      return Color(int.parse(clean, radix: 16));
    }
  } catch (_) {}
  return fallback;
}

String colorToHex(Color c) {
  final argb = c.toARGB32();
  return '#${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
}
