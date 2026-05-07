import 'package:campus_connect/models/post_model.dart';
import 'package:campus_connect/providers/auth_provider.dart';
import 'package:campus_connect/providers/comment_provider.dart';
import 'package:campus_connect/providers/post_provider.dart';
import 'package:campus_connect/shared/widgets/app_empty_state.dart';
import 'package:campus_connect/utils/constants.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';

class PostDetailScreen extends ConsumerStatefulWidget {
  final Post post;

  const PostDetailScreen({super.key, required this.post});

  @override
  ConsumerState<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends ConsumerState<PostDetailScreen> {
  final _commentController = TextEditingController();

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _addComment() async {
    if (_commentController.text.trim().isEmpty) return;
    final currentUser = ref.read(authStateProvider).value;
    if (currentUser == null) return;

    try {
      await ref.read(firestoreServiceProvider).addComment(
            postId: widget.post.id,
            content: _commentController.text.trim(),
            authorId: currentUser.uid,
            authorName: currentUser.displayName ?? 'Anonymous',
            authorPhotoUrl: currentUser.photoURL,
          );
      if (!mounted) return;
      _commentController.clear();
      FocusScope.of(context).unfocus();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = ref.watch(authStateProvider).value;
    final commentsAsync = ref.watch(commentsProvider(widget.post.id));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Buzz Thread', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
        actions: [
          if (currentUser?.uid == widget.post.authorId)
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded, color: Colors.white60),
              onPressed: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    backgroundColor: AppColors.surface,
                    title: const Text('Delete Buzz?'),
                    content: const Text('This action cannot be undone.'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                      TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete', style: TextStyle(color: AppColors.error))),
                    ],
                  ),
                );
                if (confirm == true) {
                  await ref.read(firestoreServiceProvider).deletePost(widget.post.id);
                  if (!mounted) return;
                  Navigator.pop(context);
                }
              },
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Author Info
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: AppColors.primary.withOpacity(0.1),
                        backgroundImage: (!widget.post.isAnonymous && widget.post.authorPhotoUrl != null) ? NetworkImage(widget.post.authorPhotoUrl!) : null,
                        child: (widget.post.isAnonymous || widget.post.authorPhotoUrl == null)
                            ? Icon(widget.post.isAnonymous ? Icons.visibility_off : Icons.person_rounded, size: 20, color: AppColors.primary)
                            : null,
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(widget.post.isAnonymous ? 'Anonymous' : widget.post.authorName, style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white)),
                          Text(DateFormat('MMM dd • HH:mm').format(widget.post.createdAt), style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 12)),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Post Content
                  Text(
                    widget.post.title,
                    style: GoogleFonts.outfit(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white, height: 1.2),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    widget.post.description,
                    style: const TextStyle(fontSize: 16, color: Colors.white70, height: 1.6),
                  ),

                  // Tags
                  if (widget.post.tags.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 8,
                      children: widget.post.tags.map((tag) => Text('#$tag', style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold))).toList(),
                    ),
                  ],

                  // Images
                  if (widget.post.imageUrls.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    SizedBox(
                      height: 300,
                      child: PageView.builder(
                        itemCount: widget.post.imageUrls.length,
                        itemBuilder: (context, index) {
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(24),
                              child: CachedNetworkImage(
                                imageUrl: widget.post.imageUrls[index],
                                fit: BoxFit.cover,
                                placeholder: (_, __) => Container(color: Colors.white10),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    if (widget.post.imageUrls.length > 1)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Center(child: Text('Swipe for more (${widget.post.imageUrls.length})', style: const TextStyle(color: Colors.white24, fontSize: 10))),
                      ),
                  ],

                  // Lost & Found Matching
                  if (widget.post.category == PostCategory.lostFound) ...[
                    const SizedBox(height: 32),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: AppColors.primary.withOpacity(0.1)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.psychology_alt_rounded, color: AppColors.primary),
                              const SizedBox(width: 12),
                              Text('Potential Matches', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.primary)),
                            ],
                          ),
                          const SizedBox(height: 12),
                          ref.watch(postsProvider).when(
                            data: (posts) {
                              final matches = posts.where((p) => 
                                p.id != widget.post.id &&
                                p.category == PostCategory.lostFound &&
                                (p.title.toLowerCase().split(' ').any((word) => 
                                  word.length > 3 && widget.post.title.toLowerCase().contains(word)))
                              ).take(3).toList();

                              if (matches.isEmpty) {
                                return const Text('No matches found yet. We will notify you if someone posts something similar.', style: TextStyle(color: Colors.white38, fontSize: 13));
                              }

                              return Column(
                                children: matches.map((m) => ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(m.title, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
                                  subtitle: Text(m.authorName, style: const TextStyle(color: Colors.white38, fontSize: 12)),
                                  trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppColors.primary),
                                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PostDetailScreen(post: m))),
                                )).toList(),
                              );
                            },
                            loading: () => const Center(child: CircularProgressIndicator()),
                            error: (_, __) => const SizedBox(),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 32),
                  const Divider(color: Colors.white10),
                  const SizedBox(height: 12),

                  // Comments Section Header
                  Row(
                    children: [
                      const Icon(Icons.chat_bubble_outline_rounded, size: 18, color: AppColors.primary),
                      const SizedBox(width: 8),
                      Text('Comments', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Comments List
                  commentsAsync.when(
                    data: (comments) {
                      if (comments.isEmpty) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(40),
                            child: Text('No comments yet. Be the first!', style: TextStyle(color: Colors.white.withOpacity(0.3))),
                          ),
                        );
                      }
                      return ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: comments.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 16),
                        itemBuilder: (_, index) => _CommentCard(
                          comment: comments[index],
                          isAuthor: currentUser?.uid == comments[index].authorId,
                          onDelete: () => ref.read(firestoreServiceProvider).deleteComment(comments[index].id, widget.post.id),
                        ),
                      );
                    },
                    loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
                    error: (e, __) => Text('Error: $e'),
                  ),
                ],
              ),
            ),
          ),

          // Comment Input
          if (currentUser != null)
            Container(
              padding: EdgeInsets.fromLTRB(16, 8, 16, MediaQuery.of(context).viewInsets.bottom + 16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: Colors.white.withOpacity(0.05))),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: TextField(
                        controller: _commentController,
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          hintText: 'Add a comment...',
                          hintStyle: TextStyle(color: Colors.white.withOpacity(0.2)),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: _addComment,
                    icon: const Icon(Icons.send_rounded, color: AppColors.primary),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _CommentCard extends StatelessWidget {
  final dynamic comment;
  final bool isAuthor;
  final VoidCallback onDelete;

  const _CommentCard({required this.comment, required this.isAuthor, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.03)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 14,
                backgroundColor: Colors.white10,
                child: Text(comment.authorName[0].toUpperCase(), style: const TextStyle(fontSize: 10, color: Colors.white)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(comment.authorName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.white70)),
              ),
              if (isAuthor)
                IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  icon: const Icon(Icons.close_rounded, size: 16, color: Colors.white24),
                  onPressed: onDelete,
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(comment.content, style: const TextStyle(color: Colors.white, fontSize: 14, height: 1.4)),
        ],
      ),
    );
  }
}
