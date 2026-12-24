import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'senpai_theme.dart';

/// Variante visual do emblema SenpAI, seguindo a simplificação progressiva
/// da Seção 04 do Manual de Identidade Visual v2.0.
enum SenpAiEmblemVariant {
  /// Fundo transparente, traço em Índigo Aizome (para superfícies claras).
  light,

  /// Fundo transparente, traço em Washi Claro (para cabeçalhos/fundos escuros).
  dark,

  /// Versão micro (sem eixos nem nós), para tamanhos <= 32 dp.
  microLight,

  /// Versão micro sobre fundo escuro.
  microDark,
}

/// Emblema vetorial SenpAI (pincelada sumi-ê circular + shinai diagonal +
/// eixos/nós de análise), fiel aos ativos SVG oficiais (viewBox 512x512).
class SenpAiEmblem extends StatelessWidget {
  final double size;
  final SenpAiEmblemVariant variant;
  final bool showContainer;

  const SenpAiEmblem({
    super.key,
    this.size = 48,
    this.variant = SenpAiEmblemVariant.light,
    this.showContainer = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = variant == SenpAiEmblemVariant.dark || variant == SenpAiEmblemVariant.microDark;
    final isMicro =
        variant == SenpAiEmblemVariant.microLight || variant == SenpAiEmblemVariant.microDark || size <= 32;

    final emblem = CustomPaint(
      size: Size.square(size),
      painter: _SenpAiEmblemPainter(isDark: isDark, isMicro: isMicro),
    );

    if (!showContainer) return emblem;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: isDark ? SenpAiColors.indigoAizome : SenpAiColors.washi,
        borderRadius: BorderRadius.circular(size * 0.22),
        border: Border.all(
          color: isDark ? SenpAiColors.bordaEscura : SenpAiColors.bordaHairline,
        ),
      ),
      padding: EdgeInsets.all(size * 0.08),
      child: emblem,
    );
  }
}

class _SenpAiEmblemPainter extends CustomPainter {
  final bool isDark;
  final bool isMicro;

  const _SenpAiEmblemPainter({required this.isDark, required this.isMicro});

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width, size.height) / 512.0;
    canvas.save();
    canvas.scale(scale, scale);

    final primaryStroke = isDark ? SenpAiColors.washi : SenpAiColors.indigoAizome;
    final shinaiStroke = isDark ? SenpAiColors.fundoEscuro : SenpAiColors.indigoAizome;
    const bamboo = SenpAiColors.bambuShinai;

    // 1. Pincelada circular sumi-ê (Ensō)
    final ensoPaint = Paint()
      ..color = primaryStroke
      ..style = PaintingStyle.fill;

    final mainArc = Path()
      ..moveTo(256, 76)
      ..cubicTo(156, 76, 76, 156, 76, 256)
      ..cubicTo(76, 356, 156, 436, 256, 436)
      ..cubicTo(320, 436, 376, 402, 408, 350)
      ..cubicTo(374, 390, 318, 412, 256, 412)
      ..cubicTo(170, 412, 102, 344, 102, 256)
      ..cubicTo(102, 168, 170, 100, 256, 100)
      ..cubicTo(295, 100, 330, 113, 358, 135)
      ..cubicTo(332, 100, 296, 76, 256, 76)
      ..close();
    canvas.drawPath(mainArc, ensoPaint);

    final innerBrush = Path()
      ..moveTo(248, 92)
      ..cubicTo(162, 96, 92, 168, 92, 256)
      ..cubicTo(92, 344, 162, 418, 250, 420)
      ..cubicTo(174, 410, 114, 342, 114, 256)
      ..cubicTo(114, 170, 174, 102, 248, 92)
      ..close();
    canvas.drawPath(innerBrush, ensoPaint..color = primaryStroke.withValues(alpha: 0.45));

    final rightBrush = Path()
      ..moveTo(412, 168)
      ..cubicTo(428, 194, 436, 224, 436, 256)
      ..cubicTo(436, 292, 425, 326, 406, 354)
      ..cubicTo(420, 326, 426, 292, 424, 256)
      ..cubicTo(422, 224, 418, 195, 412, 168)
      ..close();
    canvas.drawPath(rightBrush, ensoPaint..color = primaryStroke.withValues(alpha: 0.85));

    // 2. Eixos de alinhamento e nós de telemetria (omitidos na versão micro)
    if (!isMicro) {
      final axisPaint = Paint()
        ..color = primaryStroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;

      canvas.drawLine(const Offset(256, 42), const Offset(256, 112), axisPaint);
      canvas.drawLine(const Offset(256, 400), const Offset(256, 470), axisPaint);
      canvas.drawLine(const Offset(42, 256), const Offset(112, 256), axisPaint);
      canvas.drawLine(const Offset(400, 256), const Offset(470, 256), axisPaint);

      final bambooLine = Paint()
        ..color = bamboo
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;

      final upperPoly = Path()
        ..moveTo(154, 188)
        ..lineTo(186, 156)
        ..lineTo(218, 124);
      canvas.drawPath(upperPoly, bambooLine);

      canvas.drawLine(
        const Offset(186, 156),
        const Offset(226, 196),
        Paint()
          ..color = primaryStroke
          ..strokeWidth = 3.5
          ..strokeCap = StrokeCap.round,
      );

      final lowerPoly = Path()
        ..moveTo(318, 298)
        ..lineTo(352, 332)
        ..lineTo(390, 294)
        ..lineTo(416, 256);
      canvas.drawPath(lowerPoly, bambooLine);

      final bracketPaint = Paint()
        ..color = bamboo
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;

      canvas.drawPath(Path()..moveTo(206, 206)..lineTo(206, 234)..lineTo(234, 234), bracketPaint);
      canvas.drawPath(Path()..moveTo(306, 306)..lineTo(306, 278)..lineTo(278, 278), bracketPaint);

      final nodeFill = Paint()..color = bamboo;
      for (final pt in const [
        (256.0, 88.0, 9.0),
        (256.0, 424.0, 9.0),
        (88.0, 256.0, 9.0),
        (424.0, 256.0, 9.0),
        (154.0, 188.0, 7.0),
        (186.0, 156.0, 7.0),
        (218.0, 124.0, 7.0),
        (352.0, 332.0, 7.0),
        (390.0, 294.0, 7.0),
      ]) {
        canvas.drawCircle(Offset(pt.$1, pt.$2), pt.$3, nodeFill);
      }
      canvas.drawCircle(const Offset(318, 298), 7, Paint()..color = primaryStroke);
    }

    // 3. Shinai diagonal (-45° centrada em 256,256)
    canvas.save();
    canvas.translate(256, 256);
    canvas.rotate(-math.pi / 4);
    canvas.translate(-256, -256);

    final fillBamboo = Paint()
      ..color = bamboo
      ..style = PaintingStyle.fill;
    final outlineShinai = Paint()
      ..color = shinaiStroke
      ..strokeWidth = 6
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    // Tsuka (cabo)
    final tsuka = RRect.fromRectAndRadius(const Rect.fromLTWH(64, 242, 106, 28), const Radius.circular(8));
    canvas.drawRRect(tsuka, fillBamboo);
    canvas.drawRRect(tsuka, outlineShinai);

    // Tsuka-ito (amarração diagonal)
    final wrapPaint = Paint()
      ..color = shinaiStroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    for (final x in const [84.0, 104.0, 124.0, 144.0]) {
      canvas.drawLine(Offset(x, 242), Offset(x + 12, 270), wrapPaint);
    }

    // Tsuba (guarda)
    const tsubaRect = Rect.fromLTWH(166, 222, 20, 68);
    canvas.drawOval(tsubaRect, fillBamboo);
    canvas.drawOval(tsubaRect, outlineShinai);

    // Take (lâmina de bambu)
    final blade = Path()
      ..moveTo(186, 240)
      ..lineTo(420, 245)
      ..cubicTo(436, 245, 446, 249, 446, 256)
      ..cubicTo(446, 263, 436, 267, 420, 267)
      ..lineTo(186, 272)
      ..close();
    canvas.drawPath(blade, fillBamboo);
    canvas.drawPath(blade, outlineShinai);

    // Nakayui (tira de couro)
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(334, 243, 14, 26), const Radius.circular(3)),
      Paint()..color = shinaiStroke,
    );

    // Sakigawa e linha central do bambu
    canvas.drawLine(
      const Offset(418, 245),
      const Offset(418, 267),
      Paint()
        ..color = shinaiStroke
        ..strokeWidth = 5,
    );
    final splitPaint = Paint()
      ..color = shinaiStroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(188, 256), const Offset(334, 256), splitPaint);
    canvas.drawLine(const Offset(348, 256), const Offset(418, 256), splitPaint);

    canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SenpAiEmblemPainter oldDelegate) =>
      oldDelegate.isDark != isDark || oldDelegate.isMicro != isMicro;
}

/// Wordmark oficial SenpAI:
/// - Modo claro: 'Senp' em Índigo Aizome (#1B2A4A) e 'AI' em Bambu Escuro (#806039)
/// - Modo escuro: 'Senp' em Washi Claro (#F4F0E8) e 'AI' em Bambu Shinai (#C8A97E)
class SenpAiWordmark extends StatelessWidget {
  final double fontSize;
  final bool onDark;
  final bool showEmblem;
  final double? emblemSize;

  const SenpAiWordmark({
    super.key,
    this.fontSize = 22,
    this.onDark = false,
    this.showEmblem = false,
    this.emblemSize,
  });

  @override
  Widget build(BuildContext context) {
    final baseStyle = Theme.of(context).textTheme.titleLarge?.copyWith(
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.4,
          height: 1.0,
        ) ??
        TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.4,
          height: 1.0,
        );

    final text = Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: 'Senp',
            style: baseStyle.copyWith(
              color: onDark ? SenpAiColors.washi : SenpAiColors.indigoAizome,
            ),
          ),
          TextSpan(
            text: 'AI',
            style: baseStyle.copyWith(
              color: onDark ? SenpAiColors.bambuShinai : SenpAiColors.bambuEscuro,
            ),
          ),
        ],
      ),
    );

    if (!showEmblem) return text;
    final iconSize = emblemSize ?? (fontSize * 1.45);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SenpAiEmblem(
          size: iconSize,
          variant: onDark
              ? (iconSize <= 32 ? SenpAiEmblemVariant.microDark : SenpAiEmblemVariant.dark)
              : (iconSize <= 32 ? SenpAiEmblemVariant.microLight : SenpAiEmblemVariant.light),
        ),
        SizedBox(width: fontSize * 0.4),
        text,
      ],
    );
  }
}

/// Selo Vermelho (Hanko) — assinatura nas dicas do SenpAI e conclusão de sessões.
/// Conforme checklist v2.1: nunca renderizar abaixo de 24 dp e manter < 5% da tela.
class SenpAiHanko extends StatelessWidget {
  final double size;
  final bool onDark;

  const SenpAiHanko({super.key, this.size = 28, this.onDark = false});

  @override
  Widget build(BuildContext context) {
    final safeSize = size < 24 ? 24.0 : size;
    final color = onDark ? SenpAiColors.hankoClaro : SenpAiColors.hanko;
    return Container(
      width: safeSize,
      height: safeSize,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        border: Border.all(color: color, width: 1.5),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        '先輩',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: color,
          fontSize: safeSize * 0.36,
          fontWeight: FontWeight.w700,
          height: 1.05,
        ),
      ),
    );
  }
}

/// Cartão padrão SenpAI: superfície branca com borda hairline Washi (#D6CFC2)
/// e raio 12 dp.
class SenpAiCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final Color? color;
  final Color? borderColor;
  final double borderWidth;
  final VoidCallback? onTap;

  const SenpAiCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.color,
    this.borderColor,
    this.borderWidth = 1,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final content = padding == null ? child : Padding(padding: padding!, child: child);
    final shape = RoundedRectangleBorder(
      borderRadius: SenpAiRadius.borderMd,
      side: BorderSide(color: borderColor ?? SenpAiColors.bordaHairline, width: borderWidth),
    );
    final card = Material(
      color: color ?? SenpAiColors.superficieClara,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: onTap == null ? content : InkWell(onTap: onTap, child: content),
    );
    return margin == null ? card : Padding(padding: margin!, child: card);
  }
}

/// Selo semântico acessível: combina sempre cor + ícone + rótulo textual
/// (Seção 2.2 do Manual de Identidade Visual).
class SenpAiStatusBadge extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool onDark;

  const SenpAiStatusBadge({
    super.key,
    required this.label,
    required this.icon,
    required this.color,
    this.onDark = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: onDark ? 0.20 : 0.11),
        borderRadius: SenpAiRadius.borderPill,
        border: Border.all(color: color.withValues(alpha: onDark ? 0.50 : 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

/// Banner editorial no estilo "Dica do SenpAI" (Figura 2 / Seção 07):
/// superfície quente, barra lateral em Bambu/Madeira e selo Hanko opcional.
class SenpAiDicaBanner extends StatelessWidget {
  final String? titulo;
  final String texto;
  final bool mostrarHanko;
  final Widget? acao;
  final EdgeInsetsGeometry? margin;

  const SenpAiDicaBanner({
    super.key,
    this.titulo,
    required this.texto,
    this.mostrarHanko = true,
    this.acao,
    this.margin,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin ?? const EdgeInsets.fromLTRB(16, 12, 16, 4),
      decoration: BoxDecoration(
        color: SenpAiColors.superficieSuave,
        borderRadius: SenpAiRadius.borderMd,
        border: Border.all(color: SenpAiColors.bordaHairline),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 4,
              decoration: const BoxDecoration(
                color: SenpAiColors.bambuShinai,
                borderRadius: BorderRadius.horizontal(left: Radius.circular(SenpAiRadius.md)),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (titulo != null || mostrarHanko)
                      Row(
                        children: [
                          if (titulo != null)
                            Expanded(
                              child: Text(
                                titulo!,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: SenpAiColors.indigoAizome,
                                  letterSpacing: 0.3,
                                ),
                              ),
                            )
                          else
                            const Spacer(),
                          if (mostrarHanko) const SenpAiHanko(size: 24),
                        ],
                      ),
                    if (titulo != null) const SizedBox(height: 6),
                    Text(
                      texto,
                      style: const TextStyle(
                        fontSize: 13,
                        color: SenpAiColors.textoSecundario,
                        height: 1.45,
                      ),
                    ),
                    if (acao != null) ...[
                      const SizedBox(height: 6),
                      acao!,
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Fundo Washi Claro com marca d'água discreta do mon e cantoneiras sutis de
/// alinhamento (remetendo aos enquadramentos editoriais das Figuras 1 e 2).
class SenpAiDojoBackground extends StatelessWidget {
  final Widget child;
  final bool showWatermark;
  final bool showCornerMarks;
  final double watermarkScale;

  const SenpAiDojoBackground({
    super.key,
    required this.child,
    this.showWatermark = true,
    this.showCornerMarks = false,
    this.watermarkScale = 6.0,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: SenpAiColors.fundoClaro,
      child: Stack(
        children: [
          if (showWatermark)
            Positioned.fill(
              child: IgnorePointer(
                child: Opacity(
                  opacity: 0.025,
                  child: Container(
                    decoration: BoxDecoration(
                      image: DecorationImage(
                        image: const AssetImage('assets/mon-bunbukan.png'),
                        repeat: ImageRepeat.repeat,
                        scale: watermarkScale,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          if (showCornerMarks)
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(painter: _DojoCornerMarksPainter()),
              ),
            ),
          child,
        ],
      ),
    );
  }
}

class _DojoCornerMarksPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = SenpAiColors.bambuShinai.withValues(alpha: 0.45)
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;

    const inset = 22.0;
    const len = 18.0;

    // Top-left
    canvas.drawPath(
      Path()..moveTo(inset, inset + len)..lineTo(inset, inset)..lineTo(inset + len, inset),
      paint,
    );
    // Top-right
    canvas.drawPath(
      Path()
        ..moveTo(size.width - inset - len, inset)
        ..lineTo(size.width - inset, inset)
        ..lineTo(size.width - inset, inset + len),
      paint,
    );
    // Bottom-left
    canvas.drawPath(
      Path()
        ..moveTo(inset, size.height - inset - len)
        ..lineTo(inset, size.height - inset)
        ..lineTo(inset + len, size.height - inset),
      paint,
    );
    // Bottom-right
    canvas.drawPath(
      Path()
        ..moveTo(size.width - inset - len, size.height - inset)
        ..lineTo(size.width - inset, size.height - inset)
        ..lineTo(size.width - inset, size.height - inset - len),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
