import '../domain/post.dart';
import 'post_repository.dart';

class FakePostRepository implements PostRepository {
  final Map<String, Post> _posts = {
    'maya-1': Post(
      id: 'maya-1',
      creatorId: 'maya',
      creatorName: 'MayaStyle',
      initial: 'M',
      description: 'J’adore ce look ! Qu’en pensez-vous ? 😍',
      media: const ['M', 'A', 'S'],
      likeCount: 2418,
      commentCount: 312,
      createdAt: DateTime(2026, 10, 30, 8),
      creatorVerified: true,
      tribeName: 'Tribu Zenith',
      tribeSupporters: 12418,
    ),
    'nova-1': Post(
      id: 'nova-1',
      creatorId: 'nova',
      creatorName: 'Nova',
      initial: 'N',
      description: 'Ce n’est pas encore fini, on prépare du lourd !',
      media: const ['N'],
      likeCount: 128,
      commentCount: 24,
      createdAt: DateTime(2026, 10, 30, 8),
      creatorVerified: false,
      tribeName: 'Tribu Nova',
      tribeSupporters: 8200,
    ),
    'user-1': Post(
      id: 'user-1',
      creatorId: 'you',
      creatorName: 'Toi',
      initial: 'T',
      description: 'Une belle journée à Cotonou.',
      media: const ['T'],
      likeCount: 16,
      commentCount: 3,
      createdAt: DateTime(2026, 10, 30, 8),
      isCreator: false,
    ),
  };

  final Map<String, List<PostComment>> _comments = {
    'maya-1': [
      const PostComment(
        id: 'comment-1',
        author: 'Yasmine',
        initial: 'Y',
        text: 'J’adore ! Tu es magnifique 😍',
        createdAt: '1 h',
        likes: 24,
      ),
      const PostComment(
        id: 'comment-2',
        author: 'Koffi_Style',
        initial: 'K',
        text: 'J’adore ce look ! Le style africain est unique.',
        createdAt: '50 min',
        likes: 17,
      ),
      const PostComment(
        id: 'comment-3',
        author: 'Aïcha_Danse',
        initial: 'A',
        text: 'Tu es incroyable ! Continue comme ça 💙',
        createdAt: '32 min',
        likes: 12,
      ),
    ],
  };

  final Map<String, CreatorStory> _stories = {
    'mine': CreatorStory(
      id: 'mine',
      creatorName: 'Mon story',
      initial: 'M',
      frames: const ['M'],
      expiresAt: DateTime.now().add(const Duration(hours: 24)),
      isViewed: true,
      isMine: true,
    ),
    'maya-story': CreatorStory(
      id: 'maya-story',
      creatorName: 'MayaStyle',
      initial: 'M',
      frames: const ['M', 'A', 'Y'],
      expiresAt: DateTime.now().add(const Duration(hours: 24)),
    ),
    'yasmine-story': CreatorStory(
      id: 'yasmine-story',
      creatorName: 'Yasmine',
      initial: 'Y',
      frames: const ['Y'],
      expiresAt: DateTime.now().add(const Duration(hours: 24)),
    ),
    'sarah-story': CreatorStory(
      id: 'sarah-story',
      creatorName: 'Sarah',
      initial: 'S',
      frames: const ['S', 'A'],
      expiresAt: DateTime.now().add(const Duration(hours: 24)),
      isViewed: true,
    ),
    'tribu-story': CreatorStory(
      id: 'tribu-story',
      creatorName: 'Tribu Zenith',
      initial: 'Z',
      frames: const ['Z'],
      expiresAt: DateTime.now().add(const Duration(hours: 24)),
    ),
  };

  @override
  List<Post> get posts => List.unmodifiable(_posts.values);

  @override
  List<CreatorStory> get stories => List.unmodifiable(
    _stories.values.where((story) => story.expiresAt.isAfter(DateTime.now())),
  );

  @override
  List<Post> get savedPosts =>
      List.unmodifiable(_posts.values.where((post) => post.isSaved));

  @override
  List<PostComment> commentsFor(String postId) =>
      List.unmodifiable(_comments[postId] ?? const []);

  @override
  Post? findPost(String id) => _posts[id];

  @override
  void ensurePost(Post post) {
    _posts.putIfAbsent(post.id, () => post);
  }

  @override
  bool toggleLike(String id) {
    final post = _requirePost(id);
    final liked = !post.isLiked;
    _posts[id] = post.copyWith(
      isLiked: liked,
      likeCount: post.likeCount + (liked ? 1 : -1),
    );
    return liked;
  }

  @override
  bool toggleFollow(String id) {
    final post = _requirePost(id);
    final following = !post.isFollowing;
    _posts[id] = post.copyWith(isFollowing: following);
    return following;
  }

  @override
  bool toggleSaved(String id) {
    final post = _requirePost(id);
    final saved = !post.isSaved;
    _posts[id] = post.copyWith(isSaved: saved);
    return saved;
  }

  @override
  void addComment(String postId, String text) {
    final content = text.trim();
    if (content.isEmpty) {
      throw ArgumentError.value(text, 'text', 'Le commentaire est vide.');
    }
    final post = _requirePost(postId);
    final comments = _comments.putIfAbsent(postId, () => []);
    comments.insert(
      0,
      PostComment(
        id: 'comment-${DateTime.now().microsecondsSinceEpoch}',
        author: 'Toi',
        initial: 'T',
        text: content,
        createdAt: 'À l’instant',
      ),
    );
    _posts[postId] = post.copyWith(commentCount: post.commentCount + 1);
  }

  @override
  void markStoryViewed(String storyId) {
    final story = _stories[storyId];
    if (story == null) {
      throw ArgumentError.value(storyId, 'storyId', 'Story introuvable.');
    }
    _stories[storyId] = story.copyWith(isViewed: true);
  }

  @override
  void publish({
    required String description,
    required PostMediaKind kind,
    required PostVisibility visibility,
    required bool hasMedia,
  }) {
    if (description.trim().isEmpty && !hasMedia) {
      throw ArgumentError.value(
        description,
        'description',
        'Une publication doit contenir du texte ou un média.',
      );
    }
    final post = Post(
      id: 'post-${DateTime.now().microsecondsSinceEpoch}',
      creatorId: 'you',
      creatorName: 'Toi',
      initial: 'T',
      description: description.trim(),
      media: hasMedia ? const ['T'] : const [],
      likeCount: 0,
      commentCount: 0,
      createdAt: DateTime.now(),
      isCreator: false,
      mediaKind: kind,
      visibility: visibility,
    );
    _posts[post.id] = post;
  }

  Post _requirePost(String id) {
    final post = _posts[id];
    if (post == null) {
      throw ArgumentError.value(id, 'id', 'Publication introuvable.');
    }
    return post;
  }
}
