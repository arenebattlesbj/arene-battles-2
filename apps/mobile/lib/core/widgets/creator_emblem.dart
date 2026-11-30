import 'package:flutter/material.dart';

import '../design/arene_colors.dart';
import '../design/tokens.dart';

enum CreatorRank { creator, champion }

class CreatorEmblem extends StatelessWidget {
  const CreatorEmblem({
    super.key,
    required this.rank,
    this.size = AreneTokens.emblemSize,
  });

  final CreatorRank rank;
  final double size;

  @override
  Widget build(BuildContext context) {
    final label = rank == CreatorRank.creator
        ? 'Créateur'
        : 'Champion de saison';
    return Semantics(
      label: label,
      child: ExcludeSemantics(
        child: CustomPaint(
          size: Size.square(size),
          painter: _EmblemPainter(
            color: rank == CreatorRank.creator
                ? AreneColors.action
                : AreneColors.gold,
            rank: rank,
          ),
        ),
      ),
    );
  }
}

class _EmblemPainter extends CustomPainter {
  const _EmblemPainter({required this.color, required this.rank});

  final Color color;
  final CreatorRank rank;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final path = Path();

    if (rank == CreatorRank.creator) {
      path
        ..moveTo(size.width * .5, size.height * .04)
        ..lineTo(size.width * .94, size.height * .22)
        ..lineTo(size.width * .86, size.height * .64)
        ..quadraticBezierTo(
          size.width * .5,
          size.height * .98,
          size.width * .14,
          size.height * .64,
        )
        ..lineTo(size.width * .06, size.height * .22)
        ..close();
    } else {
      path
        ..moveTo(size.width * .08, size.height * .22)
        ..lineTo(size.width * .34, size.height * .42)
        ..lineTo(size.width * .5, size.height * .08)
        ..lineTo(size.width * .66, size.height * .42)
        ..lineTo(size.width * .92, size.height * .22)
        ..lineTo(size.width * .82, size.height * .72)
        ..lineTo(size.width * .18, size.height * .72)
        ..close();
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            size.width * .2,
            size.height * .8,
            size.width * .6,
            size.height * .12,
          ),
          Radius.circular(size.width * .04),
        ),
        paint,
      );
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_EmblemPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.rank != rank;
}
