import 'dart:io';

import 'package:arene_mobile/core/design/arene_theme.dart';
import 'package:arene_mobile/core/design/arene_images.dart';
import 'package:arene_mobile/core/widgets/neon_button.dart';
import 'package:arene_mobile/core/widgets/creator_emblem.dart';
import 'package:arene_mobile/features/duels/data/feed_repository.dart';
import 'package:arene_mobile/features/duels/presentation/feed_controller.dart';
import 'package:arene_mobile/features/home/presentation/home_page.dart';
import 'package:arene_mobile/features/posts/data/fake_post_repository.dart';
import 'package:arene_mobile/features/posts/domain/post.dart';
import 'package:arene_mobile/features/posts/presentation/post_pages.dart';
import 'package:arene_mobile/features/posts/presentation/post_providers.dart';
import 'package:arene_mobile/features/profile/data/fake_profile_repository.dart';
import 'package:arene_mobile/features/profile/presentation/creator_profile_page.dart';
import 'package:arene_mobile/features/profile/presentation/profile_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(_loadFonts);

  test('aimer puis retirer son J’aime met à jour le compteur', () {
    final repository = FakePostRepository();
    final post = repository.posts.first;
    final originalCount = post.likeCount;

    expect(repository.toggleLike(post.id), isTrue);
    expect(repository.findPost(post.id)?.likeCount, originalCount + 1);
    expect(repository.toggleLike(post.id), isFalse);
    expect(repository.findPost(post.id)?.likeCount, originalCount);
  });

  test('enregistrer puis retrouver une publication dans les favoris', () {
    final repository = FakePostRepository();
    final post = repository.posts.first;

    expect(repository.toggleSaved(post.id), isTrue);
    expect(repository.savedPosts.map((saved) => saved.id), contains(post.id));
    expect(repository.toggleSaved(post.id), isFalse);
    expect(repository.savedPosts, isEmpty);
  });

  testWidgets('enregistrer puis retrouver une publication', (tester) async {
    final repository = FakePostRepository();
    final post = repository.posts.first;
    await _pump(
      tester: tester,
      child: PostDetailPage(postId: post.id, initialPost: post),
      repository: repository,
    );

    await tester.tap(find.byTooltip('Enregistrer'));
    await tester.pump();
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [postRepositoryProvider.overrideWithValue(repository)],
        child: MaterialApp(theme: areneTheme(), home: const SavedPostsPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Mes enregistrements'), findsOneWidget);
    expect(find.text(post.creatorName), findsOneWidget);
  });

  testWidgets('une story vue est marquée et avance au toucher', (tester) async {
    final repository = FakePostRepository();
    final story = repository.stories.firstWhere(
      (item) => item.id == 'maya-story',
    );
    await _pump(
      tester: tester,
      child: StoryViewerPage(storyId: story.id),
      repository: repository,
      settle: false,
    );

    expect(
      repository.stories.firstWhere((item) => item.id == story.id).isViewed,
      isTrue,
    );
    expect(find.text('M').first, findsOneWidget);
    await tester.tapAt(const Offset(350, 420));
    await tester.pump();
    expect(find.text('A'), findsOneWidget);
  });

  testWidgets('ajouter un commentaire le rend visible dans le détail', (
    tester,
  ) async {
    final repository = FakePostRepository();
    final post = repository.posts.first;
    await _pump(
      tester: tester,
      child: PostDetailPage(postId: post.id, initialPost: post),
      repository: repository,
    );

    await tester.enterText(
      find.byKey(const ValueKey('post-comment-input')),
      'Très belle publication !',
    );
    await tester.tap(find.byTooltip('Envoyer le commentaire'));
    await tester.pump();

    expect(find.text('Très belle publication !'), findsOneWidget);
    expect(repository.findPost(post.id)?.commentCount, post.commentCount + 1);
  });

  testWidgets('publier est impossible sans texte ni média', (tester) async {
    final repository = FakePostRepository();
    final before = repository.posts.length;
    await _pump(
      tester: tester,
      child: const PostComposerPage(),
      repository: repository,
    );
    await tester.tap(find.text('Changer le média'));
    await tester.pump();

    final publishButton = tester.widget<NeonButton>(find.byType(NeonButton));
    expect(publishButton.onPressed, isNull);
    expect(repository.posts, hasLength(before));
    expect(
      () => repository.publish(
        description: '',
        kind: PostMediaKind.photo,
        visibility: PostVisibility.everyone,
        hasMedia: false,
      ),
      throwsArgumentError,
    );
  });

  testWidgets('S’abonner devient Abonné sur un profil public', (tester) async {
    await _setViewport(tester);
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          profileRepositoryProvider.overrideWithValue(FakeProfileRepository()),
        ],
        child: MaterialApp(
          theme: areneTheme(),
          home: const CreatorProfilePage(creatorId: 'maya'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('S’abonner'));
    await tester.pump();

    expect(find.text('Abonné'), findsOneWidget);
  });

  testWidgets('le profil public montre la tribu et les badges gagnés', (
    tester,
  ) async {
    await _setViewport(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileRepositoryProvider.overrideWithValue(FakeProfileRepository()),
        ],
        child: MaterialApp(
          theme: areneTheme(),
          home: const CreatorProfilePage(creatorId: 'maya'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tribu Zenith · 12 418 supporters'), findsOneWidget);
    expect(find.byType(CreatorEmblem), findsOneWidget);
    expect(find.textContaining('Camp Orange'), findsNothing);
    await tester.tap(find.text('Badges'));
    await tester.pumpAndSettle();
    expect(find.text('Première victoire'), findsOneWidget);
    expect(find.text('Invaincu'), findsNothing);
  });

  testWidgets('un profil non vérifié ne montre pas de bouclier', (
    tester,
  ) async {
    await _setViewport(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileRepositoryProvider.overrideWithValue(FakeProfileRepository()),
        ],
        child: MaterialApp(
          theme: areneTheme(),
          home: const CreatorProfilePage(creatorId: 'nova'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(CreatorEmblem), findsNothing);
    expect(find.text('Tribu Nova · 8 200 supporters'), findsOneWidget);
  });

  testWidgets('goldens des stories, publications et profil', (tester) async {
    await _setViewport(tester);
    final postRepository = FakePostRepository();
    final post = postRepository.posts.first;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          feedRepositoryProvider.overrideWithValue(_StoriesFeedRepository()),
          postRepositoryProvider.overrideWithValue(postRepository),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: areneTheme(),
          home: const HomePage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => precacheImage(
        const AssetImage(AreneImages.logo),
        tester.element(find.byType(HomePage)),
      ),
    );
    await tester.pump();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/stories.png'),
    );

    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [postRepositoryProvider.overrideWithValue(postRepository)],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: areneTheme(),
          home: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: true),
              child: const StoryViewerPage(storyId: 'maya-story'),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/story-visionneuse.png'),
    );

    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [postRepositoryProvider.overrideWithValue(postRepository)],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: areneTheme(),
          home: Scaffold(
            body: SingleChildScrollView(child: PublicationCard(post: post)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/publication-fil.png'),
    );

    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [postRepositoryProvider.overrideWithValue(postRepository)],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: areneTheme(),
          home: PostDetailPage(postId: post.id, initialPost: post),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/publication-detail.png'),
    );

    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [postRepositoryProvider.overrideWithValue(postRepository)],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: areneTheme(),
          home: const PostComposerPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/publier.png'),
    );
  });
}

Future<void> _pump({
  required WidgetTester tester,
  required Widget child,
  required FakePostRepository repository,
  bool settle = true,
}) async {
  await _setViewport(tester);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [postRepositoryProvider.overrideWithValue(repository)],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: areneTheme(),
        home: child,
      ),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _setViewport(WidgetTester tester) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
}

class _StoriesFeedRepository implements FeedRepository {
  @override
  Future<FeedPage> page(String? cursor) async => FeedPage(
    items: cursor == null
        ? [
            FeedEntry(
              id: 'maya-1',
              type: FeedItemType.publication,
              title: 'MayaStyle',
              description: 'J’adore ce look ! Qu’en pensez-vous ?',
            ),
          ]
        : const [],
    nextCursor: null,
  );
}

Future<void> _loadFonts() async {
  final loader = FontLoader('Poppins')
    ..addFont(rootBundle.load('assets/fonts/Poppins-Regular.ttf'))
    ..addFont(rootBundle.load('assets/fonts/Poppins-Medium.ttf'))
    ..addFont(rootBundle.load('assets/fonts/Poppins-SemiBold.ttf'))
    ..addFont(rootBundle.load('assets/fonts/Poppins-Bold.ttf'))
    ..addFont(rootBundle.load('assets/fonts/Poppins-ExtraBold.ttf'));
  await loader.load();

  final flutterRoot = Platform.environment['FLUTTER_ROOT']!;
  final iconFont = File(
    '$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  final bytes = iconFont.readAsBytesSync();
  final iconData = ByteData.view(
    bytes.buffer,
    bytes.offsetInBytes,
    bytes.lengthInBytes,
  );
  await (FontLoader('MaterialIcons')..addFont(Future.value(iconData))).load();
}
