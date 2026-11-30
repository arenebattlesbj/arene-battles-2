import '../domain/post.dart';

abstract interface class PostRepository {
  List<Post> get posts;
  List<CreatorStory> get stories;
  List<PostComment> commentsFor(String postId);
  Post? findPost(String id);
  void ensurePost(Post post);
  bool toggleLike(String id);
  bool toggleFollow(String id);
  bool toggleSaved(String id);
  void addComment(String postId, String text);
  void markStoryViewed(String storyId);
  void publish({
    required String description,
    required PostMediaKind kind,
    required PostVisibility visibility,
    required bool hasMedia,
  });
  List<Post> get savedPosts;
}
