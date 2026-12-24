import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Tokens de cor da Identidade Visual SenpAI v2.0 / Developer Handoff v2.1.
///
/// Regras de contraste WCAG AA:
/// - Sobre Washi Claro (#F4F0E8) ou branco (#FFFFFF): usar Índigo Aizome
///   (#1B2A4A), Carvão Sumi-ê (#1E1E1E), Texto Secundário (#4A4A4A) ou Bambu
///   Escuro (#806039). Bambu Shinai (#C8A97E) é apenas decorativo no modo claro.
/// - Sobre Índigo Aizome (#1B2A4A) ou fundo escuro (#101827): usar Washi Claro
///   (#F4F0E8), Texto Secundário Escuro (#B6C2D5) ou Bambu Shinai (#C8A97E).
abstract final class SenpAiColors {
  // ===== Paleta de Marca =====
  static const indigoAizome = Color(0xFF1B2A4A);
  static const sumie = Color(0xFF1E1E1E);
  static const washi = Color(0xFFF4F0E8);
  static const bambuShinai = Color(0xFFC8A97E);
  static const bambuEscuro = Color(0xFF806039);
  static const madeiraDojo = Color(0xFF6E4C34);
  static const hanko = Color(0xFFB83B2E);
  static const hankoClaro = Color(0xFFE36B5E);

  // ===== Cores Semânticas (combinar sempre cor + rótulo + ícone) =====
  static const sucesso = Color(0xFF39735A);
  static const atencao = Color(0xFF916000);
  static const erro = hanko;
  static const erroEscuro = hankoClaro;
  static const informacao = Color(0xFF286D89);
  static const processamento = Color(0xFF38568A);
  static const neutro = Color(0xFF69717D);

  // ===== Superfícies & Bordas (Modo Claro) =====
  static const fundoClaro = washi;
  static const superficieClara = Color(0xFFFFFFFF);
  static const superficieSuave = Color(0xFFFAF8F4);
  static const bordaHairline = Color(0xFFD6CFC2);
  static const textoPrincipal = sumie;
  static const textoSecundario = Color(0xFF4A4A4A);
  static const acentoClaro = bambuEscuro;

  // ===== Superfícies & Bordas (Modo Escuro — Vídeo / Câmera / Timer) =====
  static const fundoEscuro = Color(0xFF101827);
  static const menuEscuro = Color(0xFF131F34);
  static const cartaoEscuro = indigoAizome;
  static const elevadoEscuro = Color(0xFF243656);
  static const bordaEscura = Color(0x24F4F0E8); // rgba(244, 240, 232, 0.14)
  static const textoPrincipalEscuro = washi;
  static const textoSecundarioEscuro = Color(0xFFB6C2D5);
  static const acentoEscuro = bambuShinai;
}

/// Raios e formas padrão da especificação v2.1.
abstract final class SenpAiRadius {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 20;
  static const double pill = 9999;

  static const borderSm = BorderRadius.all(Radius.circular(sm));
  static const borderMd = BorderRadius.all(Radius.circular(md));
  static const borderLg = BorderRadius.all(Radius.circular(lg));
  static const borderPill = BorderRadius.all(Radius.circular(pill));

  static const cardShape = RoundedRectangleBorder(
    borderRadius: borderMd,
    side: BorderSide(color: SenpAiColors.bordaHairline),
  );

  static const buttonShape = RoundedRectangleBorder(borderRadius: borderMd);
  static const pillShape = StadiumBorder();
  static const chipShape = RoundedRectangleBorder(borderRadius: borderSm);
  static const dialogShape = RoundedRectangleBorder(borderRadius: borderLg);
  static const sheetShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(lg)),
  );
}

/// Recursos tipográficos auxiliares (números tabulares para cronômetros e métricas).
const senpAiTabularFigures = [FontFeature.tabularFigures()];

/// Temas Material 3 do SenpAI (Claro Washi e Escuro Índigo/Dojo).
abstract final class SenpAiTheme {
  static TextTheme _buildTextTheme(TextTheme base, Color primaryText, Color secondaryText, Color headingColor) {
    final body = GoogleFonts.interTextTheme(base).apply(
      bodyColor: primaryText,
      displayColor: headingColor,
    );
    return body.copyWith(
      displayLarge: GoogleFonts.sora(
        textStyle: body.displayLarge,
        fontWeight: FontWeight.w700,
        color: headingColor,
        height: 1.1,
      ),
      displayMedium: GoogleFonts.sora(
        textStyle: body.displayMedium,
        fontWeight: FontWeight.w700,
        color: headingColor,
        height: 1.15,
      ),
      headlineLarge: GoogleFonts.sora(
        textStyle: body.headlineLarge,
        fontWeight: FontWeight.w700,
        color: headingColor,
        height: 1.2,
      ),
      headlineMedium: GoogleFonts.sora(
        textStyle: body.headlineMedium,
        fontWeight: FontWeight.w600,
        color: headingColor,
        height: 1.25,
      ),
      headlineSmall: GoogleFonts.sora(
        textStyle: body.headlineSmall,
        fontWeight: FontWeight.w600,
        color: headingColor,
      ),
      titleLarge: GoogleFonts.sora(
        textStyle: body.titleLarge,
        fontWeight: FontWeight.w600,
        color: headingColor,
      ),
      titleMedium: GoogleFonts.sora(
        textStyle: body.titleMedium,
        fontWeight: FontWeight.w600,
        color: primaryText,
      ),
      bodyLarge: body.bodyLarge?.copyWith(color: primaryText, height: 1.5),
      bodyMedium: body.bodyMedium?.copyWith(color: primaryText, height: 1.5),
      bodySmall: body.bodySmall?.copyWith(color: secondaryText, height: 1.4),
      labelLarge: body.labelLarge?.copyWith(fontWeight: FontWeight.w600, letterSpacing: 0.6),
      labelMedium: body.labelMedium?.copyWith(color: secondaryText, fontWeight: FontWeight.w600),
    );
  }

  static ThemeData light() {
    final colorScheme = const ColorScheme.light(
      primary: SenpAiColors.indigoAizome,
      onPrimary: SenpAiColors.washi,
      primaryContainer: Color(0xFFE5EAF3),
      onPrimaryContainer: SenpAiColors.indigoAizome,
      secondary: SenpAiColors.bambuEscuro,
      onSecondary: SenpAiColors.superficieClara,
      secondaryContainer: Color(0xFFEDE4D4),
      onSecondaryContainer: SenpAiColors.madeiraDojo,
      tertiary: SenpAiColors.informacao,
      onTertiary: SenpAiColors.superficieClara,
      error: SenpAiColors.erro,
      onError: SenpAiColors.superficieClara,
      surface: SenpAiColors.superficieClara,
      onSurface: SenpAiColors.textoPrincipal,
      surfaceContainerHighest: SenpAiColors.washi,
      onSurfaceVariant: SenpAiColors.textoSecundario,
      outline: SenpAiColors.bordaHairline,
      outlineVariant: Color(0xFFE7E1D6),
    );

    final base = ThemeData.light(useMaterial3: true);
    final textTheme = _buildTextTheme(
      base.textTheme,
      SenpAiColors.textoPrincipal,
      SenpAiColors.textoSecundario,
      SenpAiColors.indigoAizome,
    );

    return base.copyWith(
      colorScheme: colorScheme,
      primaryColor: SenpAiColors.indigoAizome,
      scaffoldBackgroundColor: SenpAiColors.fundoClaro,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: SenpAiColors.indigoAizome,
        foregroundColor: SenpAiColors.washi,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: GoogleFonts.sora(
          color: SenpAiColors.washi,
          fontSize: 16,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.4,
        ),
        iconTheme: const IconThemeData(color: SenpAiColors.washi),
      ),
      tabBarTheme: TabBarThemeData(
        indicatorColor: SenpAiColors.bambuShinai,
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        labelColor: SenpAiColors.washi,
        unselectedLabelColor: SenpAiColors.textoSecundarioEscuro,
        labelStyle: GoogleFonts.sora(fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 0.9),
        unselectedLabelStyle: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w500, letterSpacing: 0.6),
      ),
      cardTheme: CardThemeData(
        color: SenpAiColors.superficieClara,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: SenpAiRadius.cardShape,
        margin: EdgeInsets.zero,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: SenpAiColors.indigoAizome,
          foregroundColor: SenpAiColors.washi,
          disabledBackgroundColor: SenpAiColors.bordaHairline,
          disabledForegroundColor: SenpAiColors.neutro,
          elevation: 0,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: SenpAiRadius.pillShape,
          textStyle: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, letterSpacing: 1),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: SenpAiColors.indigoAizome,
          backgroundColor: SenpAiColors.superficieClara,
          side: const BorderSide(color: SenpAiColors.bordaHairline, width: 1.2),
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: SenpAiRadius.buttonShape,
          textStyle: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, letterSpacing: 0.8),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: SenpAiColors.indigoAizome,
          textStyle: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, letterSpacing: 0.6),
          shape: SenpAiRadius.buttonShape,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: SenpAiColors.indigoAizome,
        foregroundColor: SenpAiColors.washi,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: SenpAiColors.superficieClara,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        labelStyle: const TextStyle(color: SenpAiColors.textoSecundario),
        hintStyle: const TextStyle(color: SenpAiColors.neutro),
        border: OutlineInputBorder(
          borderRadius: SenpAiRadius.borderSm,
          borderSide: const BorderSide(color: SenpAiColors.bordaHairline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: SenpAiRadius.borderSm,
          borderSide: const BorderSide(color: SenpAiColors.bordaHairline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: SenpAiRadius.borderSm,
          borderSide: const BorderSide(color: SenpAiColors.indigoAizome, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: SenpAiRadius.borderSm,
          borderSide: const BorderSide(color: SenpAiColors.erro),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: SenpAiColors.superficieClara,
        selectedColor: SenpAiColors.indigoAizome,
        side: const BorderSide(color: SenpAiColors.bordaHairline),
        shape: SenpAiRadius.chipShape,
        labelStyle: const TextStyle(color: SenpAiColors.textoPrincipal, fontWeight: FontWeight.w500),
        secondaryLabelStyle: const TextStyle(color: SenpAiColors.washi, fontWeight: FontWeight.w600),
        showCheckmark: false,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: SenpAiColors.superficieClara,
        surfaceTintColor: Colors.transparent,
        shape: SenpAiRadius.dialogShape,
        titleTextStyle: GoogleFonts.sora(
          color: SenpAiColors.indigoAizome,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
        contentTextStyle: GoogleFonts.inter(
          color: SenpAiColors.textoPrincipal,
          fontSize: 14,
          height: 1.5,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: SenpAiColors.superficieClara,
        surfaceTintColor: Colors.transparent,
        shape: SenpAiRadius.sheetShape,
        showDragHandle: true,
        dragHandleColor: SenpAiColors.bordaHairline,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: SenpAiColors.superficieClara,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: SenpAiRadius.borderMd,
          side: const BorderSide(color: SenpAiColors.bordaHairline),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: SenpAiColors.indigoAizome,
        contentTextStyle: const TextStyle(color: SenpAiColors.washi, fontSize: 14),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: SenpAiRadius.borderMd),
      ),
      dividerTheme: const DividerThemeData(
        color: SenpAiColors.bordaHairline,
        thickness: 1,
        space: 1,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: SenpAiColors.indigoAizome,
        linearTrackColor: Color(0xFFE7E1D6),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? SenpAiColors.indigoAizome : null,
        ),
        checkColor: WidgetStateProperty.all(SenpAiColors.washi),
        side: const BorderSide(color: SenpAiColors.bordaHairline, width: 1.6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? SenpAiColors.washi : SenpAiColors.neutro,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? SenpAiColors.indigoAizome
              : const Color(0xFFE7E1D6),
        ),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      sliderTheme: base.sliderTheme.copyWith(
        activeTrackColor: SenpAiColors.indigoAizome,
        inactiveTrackColor: SenpAiColors.bordaHairline,
        thumbColor: SenpAiColors.indigoAizome,
        overlayColor: SenpAiColors.indigoAizome.withValues(alpha: 0.12),
        valueIndicatorColor: SenpAiColors.indigoAizome,
        valueIndicatorTextStyle: const TextStyle(color: SenpAiColors.washi, fontWeight: FontWeight.w600),
      ),
      listTileTheme: const ListTileThemeData(
        iconColor: SenpAiColors.indigoAizome,
        textColor: SenpAiColors.textoPrincipal,
      ),
    );
  }
}
