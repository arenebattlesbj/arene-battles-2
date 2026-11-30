import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/design/arene_colors.dart';
import '../../../core/design/tokens.dart';
import '../../../core/widgets/creator_emblem.dart';
import '../../../core/widgets/neon_button.dart';
import '../domain/post.dart';
import 'post_providers.dart';

class StoriesStrip extends ConsumerStatefulWidget {
  const StoriesStrip({super.key});

  @override
  ConsumerState<StoriesStrip> createState() => _StoriesStripState();
}

class _StoriesStripState extends ConsumerState<StoriesStrip> {
  @override
  Widget build(BuildContext context) {
    final stories = ref.watch(postRepositoryProvider).stories;
    return SizedBox(
      height: 110,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: AreneTokens.space8),
        scrollDirection: Axis.horizontal,
        itemCount: stories.length,
        separatorBuilder: (_, _) => const SizedBox(width: AreneTokens.space8),
        itemBuilder: (context, index) {
          final story = stories[index];
          return SizedBox(
            width: 68,
            child: InkWell(
              key: ValueKey('story-${story.id}'),
              borderRadius: BorderRadius.circular(AreneTokens.radiusCard),
              onTap: () async {
                if (story.isMine) {
                  await context.push('/publier');
                } else {
                  await context.push('/stories/${story.id}');
                }
                if (mounted) setState(() {});
              },
              child: Column(
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: story.isViewed && !story.isMine
                              ? AreneColors.muted
                              : AreneColors.action,
                          boxShadow: story.isViewed
                              ? null
                              : [
                                  BoxShadow(
                                    color: AreneColors.action.withValues(
                                      alpha: .35,
                                    ),
                                    blurRadius: AreneTokens.space8,
                                  ),
                                ],
                        ),
                        child: CircleAvatar(
                          radius: 27,
                          backgroundColor: AreneColors.raised,
                          child: Text(
                            story.initial,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(color: AreneColors.ivory),
                          ),
                        ),
                      ),
                      if (story.isMine)
                        const Positioned(
                          right: 0,
                          bottom: 0,
                          child: CircleAvatar(
                            radius: 10,
                            backgroundColor: AreneColors.action,
                            child: Icon(Icons.add, size: 15),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: AreneTokens.space4),
                  Text(
                    story.creatorName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class PublicationCard extends ConsumerStatefulWidget {
  const PublicationCard({super.key, required this.post});

  final Post post;

  @override
  ConsumerState<PublicationCard> createState() => _PublicationCardState();
}

class _PublicationCardState extends ConsumerState<PublicationCard> {
  late Post _post;

  @override
  void initState() {
    super.initState();
    _post = widget.post;
    ref.read(postRepositoryProvider).ensurePost(_post);
  }

  void _refresh() {
    final post = ref.read(postRepositoryProvider).findPost(_post.id);
    if (post != null && mounted) setState(() => _post = post);
  }

  void _openCreator() {
    if (_post.creatorId == 'you') {
      context.push('/profil');
    } else {
      context.push('/createur/${_post.creatorId}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final repository = ref.read(postRepositoryProvider);
    return Container(
      decoration: BoxDecoration(
        color: AreneColors.surface,
        borderRadius: BorderRadius.circular(AreneTokens.radiusCard),
        border: Border.all(color: AreneColors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(AreneTokens.space12),
            child: Row(
              children: [
                InkWell(
                  onTap: _openCreator,
                  borderRadius: BorderRadius.circular(AreneTokens.radiusPill),
                  child: _PostAvatar(initial: _post.initial, size: 42),
                ),
                const SizedBox(width: AreneTokens.space8),
                Expanded(
                  child: InkWell(
                    onTap: _openCreator,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                _post.creatorName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.labelLarge,
                              ),
                            ),
                            if (_post.creatorVerified) ...[
                              const SizedBox(width: AreneTokens.space4),
                              const CreatorEmblem(rank: CreatorRank.creator),
                            ],
                          ],
                        ),
                        Text(
                          _timeAgo(_post.createdAt),
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(color: AreneColors.muted),
                        ),
                      ],
                    ),
                  ),
                ),
                if (!_post.isFollowing)
                  TextButton(
                    onPressed: () {
                      repository.toggleFollow(_post.id);
                      _refresh();
                    },
                    child: const Text('Suivre'),
                  ),
                PopupMenuButton<String>(
                  tooltip: 'Plus d’actions',
                  onSelected: (action) => _postAction(context, action),
                  itemBuilder: (context) => [
                    if (_post.isCreator)
                      const PopupMenuItem(
                        value: 'challenge',
                        child: Text('Défier'),
                      ),
                    const PopupMenuItem(
                      value: 'report',
                      child: Text('Signaler'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (_post.description.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AreneTokens.space12,
              ),
              child: Text(
                _post.description,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          const SizedBox(height: AreneTokens.space8),
          InkWell(
            onTap: () => context.push('/publication/${_post.id}', extra: _post),
            child: _PostMedia(initial: _post.initial, height: 236),
          ),
          Padding(
            padding: const EdgeInsets.all(AreneTokens.space8),
            child: Row(
              children: [
                Expanded(
                  child: _PostAction(
                    icon: _post.isLiked
                        ? Icons.favorite
                        : Icons.favorite_border,
                    label: _compact(_post.likeCount),
                    color: _post.isLiked
                        ? AreneColors.error
                        : AreneColors.muted,
                    onPressed: () {
                      repository.toggleLike(_post.id);
                      _refresh();
                    },
                  ),
                ),
                Expanded(
                  child: _PostAction(
                    icon: Icons.mode_comment_outlined,
                    label: _compact(_post.commentCount),
                    onPressed: () =>
                        context.push('/publication/${_post.id}', extra: _post),
                  ),
                ),
                Expanded(
                  child: _PostAction(
                    icon: Icons.share_outlined,
                    label: 'Partager',
                    onPressed: () => _showShare(context),
                  ),
                ),
              ],
            ),
          ),
          if (_post.isCreator)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AreneTokens.space12,
                0,
                AreneTokens.space12,
                AreneTokens.space12,
              ),
              child: OutlineNeonButton(
                label: 'Rejoindre sa tribu',
                onPressed: () =>
                    _showMessage(context, 'Tu as rejoint ${_post.tribeName}.'),
              ),
            ),
        ],
      ),
    );
  }
}

class PostDetailPage extends ConsumerStatefulWidget {
  const PostDetailPage({super.key, required this.postId, this.initialPost});

  final String postId;
  final Post? initialPost;

  @override
  ConsumerState<PostDetailPage> createState() => _PostDetailPageState();
}

class _PostDetailPageState extends ConsumerState<PostDetailPage> {
  final _commentController = TextEditingController();
  final _commentFocusNode = FocusNode();
  late Post? _post = widget.initialPost;
  var _mediaIndex = 0;

  @override
  void initState() {
    super.initState();
    if (_post case final post?) {
      ref.read(postRepositoryProvider).ensurePost(post);
    }
  }

  @override
  void dispose() {
    _commentController.dispose();
    _commentFocusNode.dispose();
    super.dispose();
  }

  void _refresh() {
    setState(() {
      _post = ref.read(postRepositoryProvider).findPost(widget.postId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final post =
        ref.watch(postRepositoryProvider).findPost(widget.postId) ?? _post;
    if (post == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Publication')),
        body: const Center(child: Text('Cette publication est introuvable.')),
      );
    }
    final repository = ref.read(postRepositoryProvider);
    final comments = repository.commentsFor(post.id);
    return Scaffold(
      backgroundColor: AreneColors.night,
      appBar: AppBar(
        title: const Text('Publication'),
        leading: IconButton(
          tooltip: 'Retour',
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                if (post.media.isNotEmpty)
                  Stack(
                    children: [
                      SizedBox(
                        height: 330,
                        child: PageView.builder(
                          itemCount: post.media.length,
                          onPageChanged: (index) =>
                              setState(() => _mediaIndex = index),
                          itemBuilder: (context, index) => _PostMedia(
                            initial: post.media[index],
                            height: 330,
                            squareCorners: true,
                          ),
                        ),
                      ),
                      Positioned(
                        right: AreneTokens.space12,
                        top: AreneTokens.space12,
                        child: _Pill(
                          label: '${_mediaIndex + 1}/${post.media.length}',
                        ),
                      ),
                    ],
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AreneTokens.space8,
                    vertical: AreneTokens.space4,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _PostAction(
                          icon: post.isLiked
                              ? Icons.favorite
                              : Icons.favorite_border,
                          label: _compact(post.likeCount),
                          color: post.isLiked
                              ? AreneColors.error
                              : AreneColors.muted,
                          onPressed: () {
                            repository.toggleLike(post.id);
                            _refresh();
                          },
                        ),
                      ),
                      Expanded(
                        child: _PostAction(
                          icon: Icons.mode_comment_outlined,
                          label: _compact(post.commentCount),
                          onPressed: () => _focusComment(context),
                        ),
                      ),
                      Expanded(
                        child: _PostAction(
                          icon: Icons.share_outlined,
                          label: 'Partager',
                          onPressed: () => _showShare(context),
                        ),
                      ),
                      IconButton(
                        tooltip: post.isSaved
                            ? 'Retirer des enregistrements'
                            : 'Enregistrer',
                        onPressed: () {
                          repository.toggleSaved(post.id);
                          _refresh();
                        },
                        icon: Icon(
                          post.isSaved ? Icons.bookmark : Icons.bookmark_border,
                          color: post.isSaved
                              ? AreneColors.action
                              : AreneColors.ivory,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AreneTokens.space16,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _PostAvatar(initial: post.initial, size: 36),
                          const SizedBox(width: AreneTokens.space8),
                          Text(
                            post.creatorName,
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                          if (post.creatorVerified) ...[
                            const SizedBox(width: AreneTokens.space4),
                            const CreatorEmblem(rank: CreatorRank.creator),
                          ],
                          const SizedBox(width: AreneTokens.space6),
                          Text(
                            _timeAgo(post.createdAt),
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(color: AreneColors.muted),
                          ),
                        ],
                      ),
                      const SizedBox(height: AreneTokens.space8),
                      Text(post.description),
                      const SizedBox(height: AreneTokens.space4),
                      Text(
                        post.tags.map((tag) => '#$tag').join(' '),
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(color: AreneColors.action),
                      ),
                      const Divider(height: AreneTokens.space24),
                      Text(
                        'Commentaires (${post.commentCount})',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: AreneTokens.space8),
                      for (final comment in comments)
                        _CommentTile(
                          key: ValueKey(comment.id),
                          comment: comment,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(AreneTokens.space8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const ValueKey('post-comment-input'),
                      controller: _commentController,
                      focusNode: _commentFocusNode,
                      decoration: const InputDecoration(
                        hintText: 'Écrire un commentaire…',
                      ),
                      onSubmitted: (_) => _addComment(post),
                    ),
                  ),
                  IconButton.filled(
                    tooltip: 'Envoyer le commentaire',
                    onPressed: () => _addComment(post),
                    style: IconButton.styleFrom(
                      backgroundColor: AreneColors.action,
                    ),
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _addComment(Post post) {
    final text = _commentController.text;
    if (text.trim().isEmpty) return;
    ref.read(postRepositoryProvider).addComment(post.id, text);
    _commentController.clear();
    _refresh();
  }

  void _focusComment(BuildContext context) {
    _commentFocusNode.requestFocus();
  }
}

class StoryViewerPage extends ConsumerStatefulWidget {
  const StoryViewerPage({super.key, required this.storyId});

  final String storyId;

  @override
  ConsumerState<StoryViewerPage> createState() => _StoryViewerPageState();
}

class _StoryViewerPageState extends ConsumerState<StoryViewerPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _progress = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 5),
  )..addStatusListener(_onProgressStatus);
  late List<CreatorStory> _stories;
  var _storyIndex = 0;
  var _frameIndex = 0;
  var _paused = false;

  CreatorStory get _story => _stories[_storyIndex];

  @override
  void initState() {
    super.initState();
    _stories = ref
        .read(postRepositoryProvider)
        .stories
        .where((story) => !story.isMine)
        .toList(growable: false);
    _storyIndex = _stories.indexWhere((story) => story.id == widget.storyId);
    if (_storyIndex < 0) _storyIndex = 0;
    _markViewed();
    _progress.forward();
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final frame = _story.frames[_frameIndex];
    return Scaffold(
      backgroundColor: AreneColors.abyss,
      body: GestureDetector(
        onTapUp: (details) {
          if (details.localPosition.dx > MediaQuery.sizeOf(context).width / 2) {
            _nextFrame();
          } else {
            _previousFrame();
          }
        },
        onLongPressStart: (_) {
          setState(() => _paused = true);
          _progress.stop();
        },
        onLongPressEnd: (_) {
          setState(() => _paused = false);
          _progress.forward();
        },
        onVerticalDragEnd: (details) {
          if ((details.primaryVelocity ?? 0) > 0) context.pop();
        },
        child: Stack(
          fit: StackFit.expand,
          children: [
            _PostMedia(initial: frame, height: double.infinity),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xAA01070F),
                    Colors.transparent,
                    Color(0xDD01070F),
                  ],
                  stops: [0, .35, 1],
                ),
              ),
            ),
            SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(AreneTokens.space12),
                    child: Row(
                      children: [
                        for (
                          var index = 0;
                          index < _story.frames.length;
                          index++
                        )
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 2,
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: AnimatedBuilder(
                                  animation: _progress,
                                  builder: (context, child) =>
                                      LinearProgressIndicator(
                                        minHeight: 3,
                                        value: index < _frameIndex
                                            ? 1
                                            : index == _frameIndex
                                            ? _progress.value
                                            : 0,
                                        backgroundColor: AreneColors.muted,
                                        valueColor:
                                            const AlwaysStoppedAnimation(
                                              AreneColors.ivory,
                                            ),
                                      ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  ListTile(
                    leading: _PostAvatar(initial: _story.initial, size: 38),
                    title: Text(_story.creatorName),
                    trailing: IconButton(
                      tooltip: 'Fermer',
                      onPressed: () => context.pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ),
                  const Spacer(),
                  if (_paused)
                    const Icon(Icons.pause, color: AreneColors.ivory, size: 48),
                  const Spacer(),
                  Padding(
                    padding: const EdgeInsets.all(AreneTokens.space24),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        for (final (label, icon, color) in const [
                          ('J’aime', Icons.favorite, AreneColors.error),
                          ('Applaudir', Icons.front_hand, AreneColors.gold),
                          (
                            'Encourager',
                            Icons.local_fire_department,
                            AreneColors.action,
                          ),
                        ])
                          IconButton(
                            tooltip: label,
                            onPressed: () => _showMessage(
                              context,
                              'Réaction envoyée : $label.',
                            ),
                            icon: Icon(icon, color: color, size: 28),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _onProgressStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) _nextFrame();
  }

  void _markViewed() {
    ref.read(postRepositoryProvider).markStoryViewed(_story.id);
  }

  void _nextFrame() {
    if (_frameIndex + 1 < _story.frames.length) {
      setState(() => _frameIndex++);
      _progress
        ..reset()
        ..forward();
      return;
    }
    if (_storyIndex + 1 < _stories.length) {
      setState(() {
        _storyIndex++;
        _frameIndex = 0;
      });
      _markViewed();
      _progress
        ..reset()
        ..forward();
    } else {
      context.pop();
    }
  }

  void _previousFrame() {
    if (_frameIndex > 0) {
      setState(() => _frameIndex--);
    } else if (_storyIndex > 0) {
      setState(() {
        _storyIndex--;
        _frameIndex = _story.frames.length - 1;
      });
    } else {
      return;
    }
    _markViewed();
    _progress
      ..reset()
      ..forward();
  }
}

class SavedPostsPage extends ConsumerWidget {
  const SavedPostsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final posts = ref.watch(postRepositoryProvider).savedPosts;
    return Scaffold(
      appBar: AppBar(title: const Text('Mes enregistrements')),
      body: posts.isEmpty
          ? const Center(
              child: Text('Tes publications enregistrées apparaîtront ici.'),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(AreneTokens.space12),
              itemCount: posts.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(height: AreneTokens.space12),
              itemBuilder: (context, index) =>
                  PublicationCard(post: posts[index]),
            ),
    );
  }
}

class PostComposerPage extends ConsumerStatefulWidget {
  const PostComposerPage({super.key});

  @override
  ConsumerState<PostComposerPage> createState() => _PostComposerPageState();
}

class _PostComposerPageState extends ConsumerState<PostComposerPage> {
  final _description = TextEditingController();
  var _kind = PostMediaKind.photo;
  var _visibility = PostVisibility.everyone;
  var _hasMedia = true;
  var _multiple = false;

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final canPublish = _description.text.trim().isNotEmpty || _hasMedia;
    return Scaffold(
      backgroundColor: AreneColors.night,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Fermer',
          onPressed: () => context.pop(),
          icon: const Icon(Icons.close),
        ),
        title: const Text('Créer une publication'),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                horizontal: AreneTokens.space8,
                vertical: AreneTokens.space4,
              ),
              child: Row(
                children: [
                  ChoiceChip(
                    label: const Text('Publication'),
                    selected: true,
                    onSelected: (_) {},
                    selectedColor: AreneColors.action,
                    backgroundColor: AreneColors.surface,
                    labelStyle: Theme.of(context).textTheme.labelMedium
                        ?.copyWith(color: AreneColors.ivory),
                    side: const BorderSide(color: AreneColors.action),
                  ),
                  const SizedBox(width: AreneTokens.space6),
                  ChoiceChip(
                    label: const Text('Duel'),
                    selected: false,
                    onSelected: (_) => context.go('/duels'),
                    selectedColor: AreneColors.action,
                    backgroundColor: AreneColors.surface,
                    labelStyle: Theme.of(context).textTheme.labelMedium
                        ?.copyWith(color: AreneColors.muted),
                    side: const BorderSide(color: AreneColors.line),
                  ),
                  const SizedBox(width: AreneTokens.space6),
                  ChoiceChip(
                    label: const Text('Répondre à un défi'),
                    selected: false,
                    onSelected: (_) => context.go('/defis'),
                    selectedColor: AreneColors.action,
                    backgroundColor: AreneColors.surface,
                    labelStyle: Theme.of(context).textTheme.labelMedium
                        ?.copyWith(color: AreneColors.muted),
                    side: const BorderSide(color: AreneColors.line),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AreneTokens.space12),
              child: Row(
                children: [
                  for (final kind in PostMediaKind.values)
                    Expanded(
                      child: ChoiceChip(
                        label: Text(_mediaKindLabel(kind)),
                        selected: _kind == kind,
                        selectedColor: AreneColors.action,
                        backgroundColor: AreneColors.surface,
                        labelStyle: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(
                              color: _kind == kind
                                  ? AreneColors.ivory
                                  : AreneColors.muted,
                            ),
                        side: BorderSide(
                          color: _kind == kind
                              ? AreneColors.action
                              : AreneColors.line,
                        ),
                        onSelected: (_) => setState(() {
                          _kind = kind;
                          _multiple = false;
                        }),
                      ),
                    ),
                  Expanded(
                    child: ChoiceChip(
                      label: const Text('Plusieurs'),
                      selected: _multiple,
                      selectedColor: AreneColors.action,
                      backgroundColor: AreneColors.surface,
                      labelStyle: Theme.of(context).textTheme.labelMedium
                          ?.copyWith(
                            color: _multiple
                                ? AreneColors.ivory
                                : AreneColors.muted,
                          ),
                      side: BorderSide(
                        color: _multiple
                            ? AreneColors.action
                            : AreneColors.line,
                      ),
                      onSelected: (_) => setState(() {
                        _kind = PostMediaKind.photo;
                        _multiple = true;
                        _hasMedia = true;
                      }),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AreneTokens.space16,
                ),
                children: [
                  TextField(
                    key: const ValueKey('post-composer-text'),
                    controller: _description,
                    maxLength: 500,
                    maxLines: 4,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      hintText: 'Qu’est-ce que tu veux partager ?',
                    ),
                  ),
                  if (_hasMedia)
                    Padding(
                      padding: const EdgeInsets.only(
                        top: AreneTokens.space8,
                        bottom: AreneTokens.space8,
                      ),
                      child: _PostMedia(
                        initial: _kind == PostMediaKind.video ? '▶' : 'M',
                        height: 156,
                      ),
                    ),
                  OutlinedButton.icon(
                    onPressed: () => setState(() => _hasMedia = !_hasMedia),
                    icon: const Icon(Icons.add_photo_alternate_outlined),
                    label: Text(
                      _hasMedia ? 'Changer le média' : 'Choisir un média',
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () => _showMessage(
                        context,
                        'La position sera ajoutée à cette publication.',
                      ),
                      icon: const Icon(Icons.location_on_outlined),
                      label: const Text('Ajouter une position'),
                    ),
                  ),
                  Wrap(
                    spacing: AreneTokens.space8,
                    children: [
                      for (final tag in const ['#mode', '#talent', '#duel'])
                        Chip(label: Text(tag)),
                    ],
                  ),
                  const SizedBox(height: AreneTokens.space12),
                  Text(
                    'Qui peut voir cette publication ?',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  DropdownButtonFormField<PostVisibility>(
                    initialValue: _visibility,
                    items: const [
                      DropdownMenuItem(
                        value: PostVisibility.everyone,
                        child: Text('Tout le monde'),
                      ),
                      DropdownMenuItem(
                        value: PostVisibility.followers,
                        child: Text('Mes abonnés'),
                      ),
                      DropdownMenuItem(
                        value: PostVisibility.tribe,
                        child: Text('Ma tribu'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) setState(() => _visibility = value);
                    },
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AreneTokens.space16),
              child: NeonButton(
                label: 'Publier',
                onPressed: canPublish ? _publish : null,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _publish() {
    if (_description.text.trim().isEmpty && !_hasMedia) return;
    ref
        .read(postRepositoryProvider)
        .publish(
          description: _description.text,
          kind: _kind,
          visibility: _visibility,
          hasMedia: _hasMedia,
        );
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Envoyée en vérification : elle sera en ligne dans quelques minutes',
        ),
      ),
    );
    context.pop();
  }
}

class _CommentTile extends StatelessWidget {
  const _CommentTile({super.key, required this.comment});

  final PostComment comment;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AreneTokens.space12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _PostAvatar(initial: comment.initial, size: 36),
        const SizedBox(width: AreneTokens.space8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    comment.author,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  const SizedBox(width: AreneTokens.space8),
                  Text(
                    comment.createdAt,
                    style: Theme.of(context).textTheme.labelSmall
                        ?.copyWith(color: AreneColors.muted),
                  ),
                  const Spacer(),
                  PopupMenuButton<String>(
                    tooltip: 'Actions sur le commentaire',
                    onSelected: (value) {
                      if (value == 'report') {
                        _showMessage(context, 'Commentaire signalé.');
                      }
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(value: 'report', child: Text('Signaler')),
                    ],
                  ),
                ],
              ),
              Text(comment.text),
              Row(
                children: [
                  Icon(
                    Icons.favorite_border,
                    size: 16,
                    color: AreneColors.muted,
                  ),
                  const SizedBox(width: AreneTokens.space4),
                  Text('${comment.likes}'),
                  TextButton(
                    onPressed: () => _showMessage(
                      context,
                      'La réponse libre sera bientôt disponible.',
                    ),
                    child: const Text('Répondre'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _PostMedia extends StatelessWidget {
  const _PostMedia({
    required this.initial,
    required this.height,
    this.squareCorners = false,
  });

  final String initial;
  final double height;
  final bool squareCorners;

  @override
  Widget build(BuildContext context) => Container(
    height: height,
    width: double.infinity,
    decoration: BoxDecoration(
      borderRadius: squareCorners
          ? BorderRadius.zero
          : BorderRadius.circular(AreneTokens.radiusSmall),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: initial == 'N'
            ? const [AreneColors.campB, AreneColors.abyss]
            : const [AreneColors.campA, AreneColors.abyss],
      ),
    ),
    alignment: Alignment.center,
    child: Text(
      initial,
      style: Theme.of(context).textTheme.displayLarge?.copyWith(
        color: AreneColors.ivory,
        shadows: const [Shadow(color: AreneColors.abyss, blurRadius: 16)],
      ),
    ),
  );
}

class _PostAvatar extends StatelessWidget {
  const _PostAvatar({required this.initial, required this.size});

  final String initial;
  final double size;

  @override
  Widget build(BuildContext context) => CircleAvatar(
    radius: size / 2,
    backgroundColor: AreneColors.raised,
    child: Text(initial),
  );
}

class _PostAction extends StatelessWidget {
  const _PostAction({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.color = AreneColors.muted,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final Color color;

  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: onPressed,
    style: TextButton.styleFrom(
      foregroundColor: color,
      padding: const EdgeInsets.symmetric(horizontal: AreneTokens.space4),
    ),
    icon: Icon(icon, size: AreneTokens.iconSize),
    label: Text(
      label,
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.ellipsis,
      style: Theme.of(context).textTheme.labelSmall,
    ),
  );
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AreneColors.abyss.withValues(alpha: .8),
      borderRadius: BorderRadius.circular(AreneTokens.radiusPill),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AreneTokens.space8,
        vertical: AreneTokens.space4,
      ),
      child: Text(label),
    ),
  );
}

void _postAction(BuildContext context, String action) {
  if (action == 'challenge') context.go('/duels');
  if (action == 'report') _showMessage(context, 'Publication signalée.');
}

Future<void> _showShare(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  backgroundColor: AreneColors.surface,
  builder: (context) => SafeArea(
    child: Wrap(
      children: [
        ListTile(
          leading: const Icon(Icons.chat_outlined),
          title: const Text('Partager sur WhatsApp'),
          onTap: () {
            Navigator.pop(context);
            _showMessage(
              context,
              'Le partage WhatsApp sera bientôt disponible.',
            );
          },
        ),
        ListTile(
          leading: const Icon(Icons.link),
          title: const Text('Copier le lien'),
          onTap: () {
            Navigator.pop(context);
            _showMessage(context, 'Lien copié.');
          },
        ),
      ],
    ),
  ),
);

void _showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

String _mediaKindLabel(PostMediaKind kind) =>
    kind == PostMediaKind.photo ? 'Photo' : 'Vidéo';

String _timeAgo(DateTime value) => '2 h';

String _compact(int value) => value >= 1000
    ? '${(value / 1000).toStringAsFixed(value % 1000 == 0 ? 0 : 1)} K'
    : value.toString();
