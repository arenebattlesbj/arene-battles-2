import 'package:arene_mobile/core/design/arene_colors.dart';
import 'package:arene_mobile/core/design/arene_theme.dart';
import 'package:arene_mobile/core/design/tokens.dart';
import 'package:arene_mobile/core/widgets/arene_bottom_bar.dart';
import 'package:arene_mobile/core/widgets/camp_button.dart';
import 'package:arene_mobile/core/widgets/neon_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('NeonButton déclenche son action', (tester) async {
    var pressed = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: areneTheme(),
        home: Scaffold(
          body: NeonButton(label: 'Commencer', onPressed: () => pressed = true),
        ),
      ),
    );

    await tester.tap(find.text('Commencer'));
    expect(pressed, isTrue);
  });

  testWidgets(
    'AreneBottomBar affiche les quatre onglets MVP et colore le sélectionné',
    (tester) async {
      int? selected;
      await tester.pumpWidget(
        MaterialApp(
          theme: areneTheme(),
          home: Scaffold(
            bottomNavigationBar: AreneBottomBar(
              currentIndex: 2,
              onDestinationSelected: (index) => selected = index,
            ),
          ),
        ),
      );

      expect(find.text('Accueil'), findsOneWidget);
      expect(find.text('Tournois'), findsOneWidget);
      expect(find.text('Duels'), findsOneWidget);
      expect(find.text('Profil'), findsOneWidget);
      expect(find.text('Défis'), findsNothing);
      expect(find.byTooltip('Publier'), findsNothing);
      expect(find.byIcon(Icons.sports_mma_outlined), findsNothing);
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is CustomPaint &&
              widget.size == const Size.square(AreneTokens.iconSize),
        ),
        findsOneWidget,
      );
      expect(
        tester.widget<Icon>(find.byIcon(Icons.emoji_events_outlined)).color,
        AreneColors.muted,
      );
      expect(
        tester.widget<Icon>(find.byIcon(Icons.home_outlined)).color,
        AreneColors.muted,
      );

      await tester.tap(find.text('Tournois'));
      expect(selected, 1);
    },
  );

  testWidgets('CampButton nomme le créateur sur la couleur de son camp', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: areneTheme(),
        home: Scaffold(
          body: CampButton(
            creatorName: 'Nova',
            camp: AreneCamp.b,
            onPressed: () {},
          ),
        ),
      ),
    );

    expect(find.text('Voter pour Nova'), findsOneWidget);
    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.style?.backgroundColor?.resolve({}), AreneColors.campB);
  });
}
