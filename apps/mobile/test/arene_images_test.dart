import 'package:arene_mobile/core/design/arene_colors.dart';
import 'package:arene_mobile/core/design/arene_images.dart';
import 'package:arene_mobile/core/design/arene_theme.dart';
import 'package:arene_mobile/core/widgets/glow_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('chaque chemin AreneImages existe dans les assets', (
    tester,
  ) async {
    expect(AreneImages.all, hasLength(36));
    for (final image in AreneImages.all) {
      await rootBundle.load(image);
    }
  });

  testWidgets('vitrine des images et de leurs lueurs à 390 × 844', (
    tester,
  ) async {
    await _loadFonts();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: areneTheme(),
        home: Scaffold(
          backgroundColor: AreneColors.abyss,
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _sectionTitle('La vitrine'),
                  _imageRow([
                    _ImageSpec(
                      AreneImages.coupes.vainqueurBataille,
                      'Vainqueur',
                      52,
                    ),
                    _ImageSpec(
                      AreneImages.coupes.coupeSupporters,
                      'Supporters',
                      52,
                    ),
                    _ImageSpec(
                      AreneImages.coupes.championSaison,
                      'Champion',
                      52,
                    ),
                  ]),
                  _sectionTitle('Les cadeaux'),
                  _imageGrid([
                    _ImageSpec(
                      AreneImages.cadeaux.applaudissements,
                      'Applaudis',
                      34,
                    ),
                    _ImageSpec(AreneImages.cadeaux.tambour, 'Tambour', 34),
                    _ImageSpec(AreneImages.cadeaux.flammeDuCamp, 'Flamme', 34),
                    _ImageSpec(
                      AreneImages.cadeaux.projecteur,
                      'Projecteur',
                      34,
                    ),
                    _ImageSpec(AreneImages.cadeaux.ola, 'Ola', 34),
                    _ImageSpec(AreneImages.cadeaux.echarpe, 'Écharpe', 34),
                    _ImageSpec(AreneImages.cadeaux.couronne, 'Couronne', 34),
                    _ImageSpec(AreneImages.cadeaux.tropheeOr, 'Trophée', 34),
                    _ImageSpec(AreneImages.cadeaux.grandeArene, 'Arène', 34),
                  ]),
                  _sectionTitle('Les badges'),
                  _imageGrid([
                    _ImageSpec(
                      AreneImages.badges.createurPremiereVictoire,
                      '',
                      34,
                    ),
                    _ImageSpec(AreneImages.badges.createurRemontee, '', 34),
                    _ImageSpec(AreneImages.badges.createurInvaincu, '', 34),
                    _ImageSpec(AreneImages.badges.votantVoixDecisive, '', 34),
                    _ImageSpec(AreneImages.badges.votantSerie, '', 34),
                    _ImageSpec(AreneImages.badges.votantOracle, '', 34),
                    _ImageSpec(
                      AreneImages.badges.tribuPlusGrandCri,
                      '',
                      34,
                      locked: true,
                    ),
                    _ImageSpec(
                      AreneImages.badges.tribuChampionne,
                      '',
                      34,
                      locked: true,
                    ),
                    _ImageSpec(
                      AreneImages.badges.tribuFidele,
                      '',
                      34,
                      locked: true,
                    ),
                  ]),
                  _sectionTitle('Les icônes'),
                  _imageGrid([
                    _ImageSpec(AreneImages.icones.pieceCredit, 'Crédit', 28),
                    _ImageSpec(AreneImages.icones.vote, 'Vote', 28),
                    _ImageSpec(AreneImages.icones.defiFlash, 'Défi flash', 28),
                    _ImageSpec(AreneImages.icones.serie, 'Série', 28),
                    _ImageSpec(AreneImages.icones.gelDeSerie, 'Gel', 28),
                    _ImageSpec(AreneImages.icones.flair, 'Flair', 28),
                  ]),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    final imageWidgets = tester.widgetList<GlowImage>(find.byType(GlowImage));
    final context = tester.element(find.byType(Scaffold));
    await tester.runAsync(() async {
      for (final image in imageWidgets) {
        await precacheImage(AssetImage(image.image), context);
      }
    });
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/images.png'),
    );
  });
}

Future<void> _loadFonts() async {
  final loader = FontLoader('Poppins')
    ..addFont(rootBundle.load('assets/fonts/Poppins-Regular.ttf'))
    ..addFont(rootBundle.load('assets/fonts/Poppins-Medium.ttf'))
    ..addFont(rootBundle.load('assets/fonts/Poppins-SemiBold.ttf'))
    ..addFont(rootBundle.load('assets/fonts/Poppins-Bold.ttf'))
    ..addFont(rootBundle.load('assets/fonts/Poppins-ExtraBold.ttf'));
  await loader.load();
}

Widget _sectionTitle(String title) => Padding(
  padding: const EdgeInsets.only(top: 8, bottom: 4),
  child: Text(
    title,
    style: const TextStyle(
      color: AreneColors.ivory,
      fontSize: 14,
      fontWeight: FontWeight.w600,
    ),
  ),
);

Widget _imageRow(List<_ImageSpec> items) => Row(
  mainAxisAlignment: MainAxisAlignment.spaceAround,
  children: [for (final item in items) _imageTile(item)],
);

Widget _imageGrid(List<_ImageSpec> items) => Wrap(
  alignment: WrapAlignment.spaceAround,
  runAlignment: WrapAlignment.center,
  spacing: 2,
  runSpacing: 0,
  children: [for (final item in items) _imageTile(item)],
);

Widget _imageTile(_ImageSpec item) => SizedBox(
  width: 112,
  child: Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      GlowImage(
        image: item.path,
        size: item.size,
        verrouille: item.locked,
        semanticLabel: item.label,
      ),
      if (item.label.isNotEmpty)
        Text(
          item.label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: AreneColors.muted, fontSize: 9),
        ),
    ],
  ),
);

class _ImageSpec {
  const _ImageSpec(this.path, this.label, this.size, {this.locked = false});

  final String path;
  final String label;
  final double size;
  final bool locked;
}
