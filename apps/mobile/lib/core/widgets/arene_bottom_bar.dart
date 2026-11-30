import 'package:flutter/material.dart';

import '../design/arene_colors.dart';
import '../design/tokens.dart';

class AreneBottomBar extends StatelessWidget {
  const AreneBottomBar({
    super.key,
    required this.currentIndex,
    required this.onDestinationSelected,
  });

  final int currentIndex;
  final ValueChanged<int> onDestinationSelected;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AreneColors.surface,
        border: Border(top: BorderSide(color: AreneColors.line)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: AreneTokens.bottomBarHeight,
          child: Row(
            children: [
              _Destination(
                label: 'Accueil',
                icon: Icons.home_outlined,
                selected: currentIndex == 0,
                onTap: () => onDestinationSelected(0),
              ),
              _Destination(
                label: 'Tournois',
                icon: Icons.emoji_events_outlined,
                selected: currentIndex == 1,
                onTap: () => onDestinationSelected(1),
              ),
              _Destination(
                label: 'Duels',
                icon: Icons.sports_mma_outlined,
                customIcon: const _CrossedSwordsIcon(),
                selected: currentIndex == 2,
                onTap: () => onDestinationSelected(2),
              ),
              _Destination(
                label: 'Profil',
                icon: Icons.person_outline,
                selected: currentIndex == 3,
                onTap: () => onDestinationSelected(3),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Destination extends StatelessWidget {
  const _Destination({
    required this.label,
    required this.icon,
    this.customIcon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Widget? customIcon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AreneColors.action : AreneColors.muted;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: AreneTokens.bottomBarHeight,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (customIcon case final customIcon?)
                  IconTheme(
                    data: IconThemeData(
                      color: color,
                      size: AreneTokens.iconSize,
                    ),
                    child: customIcon,
                  )
                else
                  Icon(icon, size: AreneTokens.iconSize, color: color),
                SizedBox(height: AreneTokens.space2),
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelMedium
                      ?.copyWith(color: color),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CrossedSwordsIcon extends StatelessWidget {
  const _CrossedSwordsIcon();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size.square(AreneTokens.iconSize),
      painter: _CrossedSwordsPainter(
        IconTheme.of(context).color ?? AreneColors.muted,
      ),
    );
  }
}

class _CrossedSwordsPainter extends CustomPainter {
  const _CrossedSwordsPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final bladePaint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final hiltPaint = Paint()
      ..color = color
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;

    final firstBlade = Path()
      ..moveTo(size.width * .18, size.height * .8)
      ..lineTo(size.width * .78, size.height * .2);
    final secondBlade = Path()
      ..moveTo(size.width * .82, size.height * .8)
      ..lineTo(size.width * .22, size.height * .2);
    canvas.drawPath(firstBlade, bladePaint);
    canvas.drawPath(secondBlade, bladePaint);
    canvas.drawLine(
      Offset(size.width * .08, size.height * .7),
      Offset(size.width * .28, size.height * .9),
      hiltPaint,
    );
    canvas.drawLine(
      Offset(size.width * .72, size.height * .9),
      Offset(size.width * .92, size.height * .7),
      hiltPaint,
    );
    canvas.drawLine(
      Offset(size.width * .08, size.height * .9),
      Offset(size.width * .18, size.height * .8),
      hiltPaint,
    );
    canvas.drawLine(
      Offset(size.width * .92, size.height * .9),
      Offset(size.width * .82, size.height * .8),
      hiltPaint,
    );
  }

  @override
  bool shouldRepaint(_CrossedSwordsPainter oldDelegate) =>
      oldDelegate.color != color;
}
