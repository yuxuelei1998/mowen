import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  static const Color primary = Color(0xFF2C3E8C);
  static const Color primaryLight = Color(0xFF5B6EC7);
  static const Color primaryDark = Color(0xFF1A2668);

  static const List<Color> primaryGradient = [
    Color(0xFF2C3E8C),
    Color(0xFF4A6FD4),
  ];

  static const Color accent = Color(0xFFE63946);
  static const Color accentLight = Color(0xFFFF6B6B);

  static const Color markdownColor = Color(0xFF2E86AB);
  static const Color wordColor = Color(0xFF2563EB);
  static const Color pptColor = Color(0xFFDC6B19);

  static const Color background = Color(0xFFF4F6FB);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFEEF1F8);

  static const Color textPrimary = Color(0xFF1A1D2E);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textTertiary = Color(0xFF9CA3AF);

  static const Color divider = Color(0xFFE5E9F2);
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
}

class AppTheme {
  static ThemeData get lightTheme {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        brightness: Brightness.light,
        primary: AppColors.primary,
        secondary: AppColors.primaryLight,
        surface: AppColors.surface,
      ),
    );

    return base.copyWith(
      scaffoldBackgroundColor: AppColors.background,
      textTheme: _buildTextTheme(base.textTheme),
      appBarTheme: const AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 1,
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        centerTitle: false,
        titleSpacing: 20,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        margin: EdgeInsets.zero,
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 4,
        extendedPadding: EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: Colors.white,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.textTertiary,
        showSelectedLabels: true,
        showUnselectedLabels: true,
        elevation: 0,
        type: BottomNavigationBarType.fixed,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceVariant,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        hintStyle: const TextStyle(color: AppColors.textTertiary),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.divider,
        thickness: 1,
        space: 1,
      ),
    );
  }

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        brightness: Brightness.dark,
        primary: AppColors.primaryLight,
        secondary: AppColors.primaryLight,
        surface: const Color(0xFF1E2030),
      ),
    );
  }

  static TextTheme _buildTextTheme(TextTheme base) {
    final notoSans = GoogleFonts.notoSansSc();
    return base.copyWith(
      displayLarge: notoSans.copyWith(fontSize: 32, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
      headlineLarge: notoSans.copyWith(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
      headlineMedium: notoSans.copyWith(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
      titleLarge: notoSans.copyWith(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
      titleMedium: notoSans.copyWith(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.textPrimary),
      bodyLarge: notoSans.copyWith(fontSize: 15, color: AppColors.textPrimary, height: 1.6),
      bodyMedium: notoSans.copyWith(fontSize: 14, color: AppColors.textSecondary, height: 1.5),
      bodySmall: notoSans.copyWith(fontSize: 12, color: AppColors.textTertiary),
      labelLarge: notoSans.copyWith(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
      labelSmall: notoSans.copyWith(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.textSecondary),
    );
  }
}

// ─── 文件类型枚举（命名为 DocFileType 避免与 file_picker 的 FileType 冲突）──────
enum DocFileType { markdown, word, ppt, unknown }

extension DocFileTypeExtension on DocFileType {
  String get label {
    switch (this) {
      case DocFileType.markdown: return 'MD';
      case DocFileType.word:     return 'DOC';
      case DocFileType.ppt:      return 'PPT';
      case DocFileType.unknown:  return '?';
    }
  }

  Color get color {
    switch (this) {
      case DocFileType.markdown: return AppColors.markdownColor;
      case DocFileType.word:     return AppColors.wordColor;
      case DocFileType.ppt:      return AppColors.pptColor;
      case DocFileType.unknown:  return AppColors.textTertiary;
    }
  }

  IconData get icon {
    switch (this) {
      case DocFileType.markdown: return Icons.code_rounded;
      case DocFileType.word:     return Icons.description_rounded;
      case DocFileType.ppt:      return Icons.slideshow_rounded;
      case DocFileType.unknown:  return Icons.insert_drive_file_rounded;
    }
  }

  String get typeName {
    switch (this) {
      case DocFileType.markdown: return 'Markdown 文档';
      case DocFileType.word:     return 'Word 文档';
      case DocFileType.ppt:      return 'PPT 演示文稿';
      case DocFileType.unknown:  return '未知文件';
    }
  }

  static DocFileType fromExtension(String ext) {
    switch (ext.toLowerCase()) {
      case 'md':
      case 'markdown': return DocFileType.markdown;
      case 'doc':
      case 'docx':     return DocFileType.word;
      case 'ppt':
      case 'pptx':     return DocFileType.ppt;
      default:         return DocFileType.unknown;
    }
  }
}
