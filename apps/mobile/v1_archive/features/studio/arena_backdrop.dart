import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/design/arene_colors.dart';

/// La scène derrière le créateur, comme photographiée au téléobjectif (« mode portrait ») : mur
/// d'écrans flou, bulles de lumière hors mise au point, faisceaux dans la brume, sol brillant qui
/// reflète la lumière. Dessinée par Flutter, sans 3D (D-024).
class ArenaBackdrop extends StatefulWidget {
  const ArenaBackdrop({super.key, required this.camp});

  final Color camp;

  @override
  State<ArenaBackdrop> createState() => _ArenaBackdropState();
}

class _ArenaBackdropState extends State<ArenaBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 120),
  )..repeat();

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        painter: _BackdropPainter(_clock, widget.camp),
        child: const SizedBox.expand(),
      ),
    );
  }
}

/// Une bulle de lumière floue : position et taille en fraction de l'écran.
class _Bokeh {
  const _Bokeh(this.x, this.y, this.r, this.camp, this.speed, this.phase);
  final double x, y, r, speed, phase;
  final bool camp;
}

class _BackdropPainter extends CustomPainter {
  _BackdropPainter(this.clock, this.camp) : super(repaint: clock);

  final Animation<double> clock;
  final Color camp;

  static final _bokeh = List.generate(18, (i) {
    final rnd = math.Random(i * 7 + 3);
    return _Bokeh(
      rnd.nextDouble(),
      .12 + rnd.nextDouble() * .5,
      .03 + rnd.nextDouble() * .07,
      i % 3 != 0,
      .2 + rnd.nextDouble() * .5,
      rnd.nextDouble() * 6.28,
    );
  });

  @override
  void paint(Canvas canvas, Size size) {
    final t = clock.value * 120;
    final w = size.width, h = size.height;
    final floorY = h * .74;

    // Fond : nuit, avec la lumière du camp qui monte du fond de la scène.
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFF07080D),
            Color.lerp(AreneColors.night, camp, .18)!,
            const Color(0xFF07080D),
          ],
          stops: const [0, .6, 1],
        ).createShader(Offset.zero & size),
    );

    // Mur d'écrans au fond, très flou : une nappe de lumière quadrillée. Uniquement des dégradés :
    // un flou de masque sur une grande surface bloque l'affichage de certains téléphones.
    final wall = Rect.fromLTWH(-w * .1, h * .18, w * 1.2, h * .46);
    canvas.drawRect(
      wall,
      Paint()
        ..shader = RadialGradient(
          colors: [camp.withValues(alpha: .26), camp.withValues(alpha: 0)],
        ).createShader(wall),
    );
    final pixel = Paint()..blendMode = BlendMode.plus;
    for (var gx = 0; gx < 14; gx++) {
      for (var gy = 0; gy < 8; gy++) {
        final glow = .5 + .5 * math.sin(t * .6 + gx * .7 + gy * 1.3);
        pixel.color = camp.withValues(alpha: .05 + .06 * glow);
        canvas.drawCircle(
          Offset(w * (gx + .5) / 14, h * (.22 + gy * .05)),
          w * .018,
          pixel,
        );
      }
    }

    // Faisceaux dans la brume.
    final beam = Paint()..blendMode = BlendMode.plus;
    for (var i = 0; i < 3; i++) {
      final color = i == 1 ? AreneColors.ivory : camp;
      canvas.save();
      canvas.translate(w * (.18 + .32 * i), -h * .03);
      canvas.rotate(math.sin(t * .4 + i * 1.9) * .28);
      beam.shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          color.withValues(alpha: i == 1 ? .16 : .22),
          color.withValues(alpha: 0),
        ],
      ).createShader(Rect.fromLTWH(-w * .2, 0, w * .4, floorY));
      canvas.drawPath(
        Path()
          ..moveTo(-w * .012, 0)
          ..lineTo(w * .012, 0)
          ..lineTo(w * .16, floorY)
          ..lineTo(-w * .16, floorY)
          ..close(),
        beam,
      );
      canvas.restore();
    }

    // Bulles de lumière hors mise au point, qui dérivent lentement.
    for (final b in _bokeh) {
      final x = (b.x + math.sin(t * .05 * b.speed + b.phase) * .03) * w;
      final y = (b.y + math.cos(t * .04 * b.speed + b.phase) * .02) * h;
      final r = b.r * w;
      final color = b.camp ? camp : AreneColors.ivory;
      final pulse = .7 + .3 * math.sin(t * b.speed + b.phase);
      canvas.drawCircle(
        Offset(x, y),
        r,
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = RadialGradient(
            colors: [
              color.withValues(alpha: .1 * pulse),
              color.withValues(alpha: .16 * pulse),
              color.withValues(alpha: 0),
            ],
            stops: const [0, .8, 1],
          ).createShader(Rect.fromCircle(center: Offset(x, y), radius: r)),
      );
    }

    // Brume qui traverse la scène.
    final haze = Rect.fromLTWH(0, h * .45, w, h * .35);
    canvas.drawRect(
      haze,
      Paint()
        ..blendMode = BlendMode.plus
        ..shader = LinearGradient(
          begin: Alignment(-1 + math.sin(t * .1) * .5, 0),
          end: Alignment(1 + math.sin(t * .1) * .5, 0),
          colors: [
            AreneColors.ivory.withValues(alpha: 0),
            AreneColors.ivory.withValues(alpha: .05),
            AreneColors.ivory.withValues(alpha: 0),
          ],
        ).createShader(haze),
    );

    // Sol brillant : bord de scène lumineux et reflet de la lumière du camp.
    final floor = Rect.fromLTWH(0, floorY, w, h - floorY);
    canvas.drawRect(
      floor,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(const Color(0xFF07080D), camp, .22)!,
            const Color(0xFF05060A),
          ],
        ).createShader(floor),
    );
    final edge = Rect.fromLTWH(0, floorY - 4, w, 8);
    canvas.drawRect(
      edge,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            camp.withValues(alpha: 0),
            camp.withValues(alpha: .75),
            camp.withValues(alpha: 0),
          ],
        ).createShader(edge),
    );
    final reflection = Rect.fromCenter(
      center: Offset(w / 2, floorY + h * .06),
      width: w * .9,
      height: h * .12,
    );
    canvas.drawOval(
      reflection,
      Paint()
        ..blendMode = BlendMode.plus
        ..shader = RadialGradient(
          colors: [camp.withValues(alpha: .35), camp.withValues(alpha: 0)],
        ).createShader(reflection),
    );

    // Au premier plan, les lumières des téléphones du public, floues : orange à gauche, bleu à droite.
    final dot = Paint()..blendMode = BlendMode.plus;
    for (var i = 0; i < 40; i++) {
      final x = (i * 37 % 100) / 100 * w;
      final y = h * (.9 + (i * 13 % 9) / 100);
      final glow = .45 + .55 * math.sin(t * (1.2 + i % 4) + i);
      final color = x < w / 2 ? AreneColors.campA : AreneColors.campB;
      final r = 3.0 + glow * 3;
      dot.shader = RadialGradient(
        colors: [
          color.withValues(alpha: .5 * glow),
          color.withValues(alpha: 0),
        ],
      ).createShader(Rect.fromCircle(center: Offset(x, y), radius: r * 2));
      canvas.drawCircle(Offset(x, y), r * 2, dot);
    }
  }

  @override
  bool shouldRepaint(_BackdropPainter old) => old.camp != camp;
}
