import 'package:cached_network_image/cached_network_image.dart';
import 'package:campus_connect/features/posts/presentation/screens/post_detail_screen.dart';
import 'package:campus_connect/features/posts/presentation/screens/add_post_screen.dart';
import 'package:campus_connect/features/profiles/presentation/screens/profile_screen.dart';
import 'package:campus_connect/models/post_model.dart';
import 'package:campus_connect/providers/auth_provider.dart';
import 'package:campus_connect/providers/post_provider.dart';
import 'package:campus_connect/utils/constants.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';

class PostCard extends ConsumerWidget {
  final Post post;

  const PostCard({super.key, required this.post});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUser = ref.watch(authStateProvider).value;
    final isUpvoted = currentUser != null && post.upvotedBy.contains(currentUser.uid);
    final isDownvoted = currentUser != null && post.downvotedBy.contains(currentUser.uid);
    final isBookmarked = currentUser != null && post.bookmarkedBy.contains(currentUser.uid);
    final firestoreService = ref.read(firestoreServiceProvider);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => PostDetailScreen(post: post)),
              );
            },
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Author Info & Category
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: AppColors.primary.withOpacity(0.2),
                          backgroundImage: (!post.isAnonymous && post.authorPhotoUrl != null) ? NetworkImage(post.authorPhotoUrl!) : null,
                          child: (post.isAnonymous || post.authorPhotoUrl == null)
                              ? Icon(post.isAnonymous ? Icons.visibility_off : Icons.person_rounded, size: 18, color: AppColors.primary)
                              : null,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              GestureDetector(
                                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ProfileScreen(userId: post.authorId))),
                                child: Text(
                                  post.isAnonymous ? 'Anonymous' : post.authorName,
                                  style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.white),
                                ),
                              ),
                              Text(
                                DateFormat('MMM dd • HH:mm').format(post.createdAt),
                                style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        _CategoryBadge(category: post.category),
                        
                        // Edit/Delete Menu
                        if (currentUser?.uid == post.authorId)
                          PopupMenuButton<String>(
                            icon: const Icon(Icons.more_vert_rounded, color: Colors.white38, size: 20),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            color: AppColors.surface,
                            onSelected: (value) async {
                              if (value == 'edit') {
                                Navigator.push(context, MaterialPageRoute(builder: (_) => AddPostScreen(postToEdit: post)));
                              } else if (value == 'delete') {
                                final confirm = await showDialog<bool>(
                                  context: context,
                                  builder: (ctx) => AlertDialog(
                                    backgroundColor: AppColors.surface,
                                    title: const Text('Delete Post?'),
                                    content: const Text('Are you sure you want to delete this post?'),
                                    actions: [
                                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                                      TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete', style: TextStyle(color: AppColors.error))),
                                    ],
                                  ),
                                );
                                if (confirm == true) {
                                  await firestoreService.deletePost(post.id);
                                }
                              }
                            },
                            itemBuilder: (ctx) => [
                              const PopupMenuItem(value: 'edit', child: Row(children: [Icon(Icons.edit_rounded, size: 18), SizedBox(width: 8), Text('Edit Post')])),
                              const PopupMenuItem(value: 'delete', child: Row(children: [Icon(Icons.delete_rounded, size: 18, color: AppColors.error), SizedBox(width: 8), Text('Delete Post', style: TextStyle(color: AppColors.error))])),
                            ],
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Pinned Label
                    if (post.isPinned)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          children: [
                            const Icon(Icons.push_pin_rounded, size: 14, color: AppColors.primary),
                            const SizedBox(width: 6),
                            Text('IMPORTANT NOTICE', style: GoogleFonts.outfit(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.primary, letterSpacing: 0.5)),
                          ],
                        ),
                      ),
                    
                    // Content
                    Text(
                      post.title,
                      style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white, letterSpacing: -0.2),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      post.description,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 14, height: 1.5),
                    ),

                    // Tags
                    if (post.tags.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        children: post.tags.map((tag) => Text('#$tag', style: const TextStyle(color: AppColors.primary, fontSize: 13, fontWeight: FontWeight.w600))).toList(),
                      ),
                    ],
                    
                    // Images (Carousel/List)
                    if (post.imageUrls.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 220,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: post.imageUrls.length,
                          itemBuilder: (context, index) {
                            return Padding(
                              padding: const EdgeInsets.only(right: 12),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: CachedNetworkImage(
                                  imageUrl: post.imageUrls[index],
                                  width: post.imageUrls.length > 1 ? 280 : MediaQuery.of(context).size.width - 64,
                                  fit: BoxFit.cover,
                                  placeholder: (_, __) => Container(color: Colors.white10),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                    
                    const SizedBox(height: 16),
                    const Divider(color: Colors.white10),
                  
                  // Action Buttons
                  Row(
                    children: [
                      // Like Button
                      _ActionButton(
                        icon: post.likedBy.contains(currentUser?.uid) 
                            ? Icons.favorite_rounded 
                            : Icons.favorite_border_rounded,
                        activeColor: Colors.redAccent,
                        isActive: post.likedBy.contains(currentUser?.uid),
                        label: '${post.likedBy.length}',
                        onTap: currentUser == null 
                            ? () {} 
                            : () => firestoreService.toggleLike(post.id, currentUser.uid),
                      ),
                      const SizedBox(width: 16),
                      
                      // Comments
                      _ActionButton(
                        icon: Icons.chat_bubble_outline_rounded,
                        label: '${post.commentCount}',
                        onTap: () {},
                      ),
                      const Spacer(),
                      
                      // Bookmark
                      _IconButton(
                        icon: isBookmarked ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                        isActive: isBookmarked,
                        onTap: currentUser == null ? null : () => firestoreService.toggleBookmark(post.id, currentUser.uid),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryBadge extends StatelessWidget {
  final String category;
  const _CategoryBadge({required this.category});

  @override
  Widget build(BuildContext context) {
    final color = PostCategory.getColor(category);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Text(
        category,
        style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold),
      ),
    );
  }
}

class _IconButton extends StatelessWidget {
  final IconData icon;
  final bool isActive;
  final Color? activeColor;
  final VoidCallback? onTap;

  const _IconButton({required this.icon, this.isActive = false, this.activeColor, this.onTap});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onTap,
      icon: Icon(icon, color: isActive ? (activeColor ?? AppColors.primary) : Colors.white38),
      splashRadius: 20,
      visualDensity: VisualDensity.compact,
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isActive;
  final Color? activeColor;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isActive = false,
    this.activeColor,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          children: [
            Icon(
              icon,
              size: 20,
              color: isActive ? (activeColor ?? AppColors.primary) : Colors.white38,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: isActive ? (activeColor ?? AppColors.primary) : Colors.white38,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
