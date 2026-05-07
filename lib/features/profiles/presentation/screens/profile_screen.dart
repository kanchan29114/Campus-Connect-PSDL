import 'package:campus_connect/features/profiles/presentation/screens/connection_requests_screen.dart';
import 'package:campus_connect/features/profiles/presentation/screens/connections_list_screen.dart';
import 'package:campus_connect/features/auth/presentation/screens/login_screen.dart';
import 'package:campus_connect/features/posts/presentation/widgets/post_card.dart';
import 'package:campus_connect/providers/auth_provider.dart';
import 'package:campus_connect/providers/post_provider.dart';
import 'package:campus_connect/shared/widgets/app_empty_state.dart';
import 'package:campus_connect/utils/constants.dart';
import 'package:campus_connect/features/messaging/presentation/screens/chat_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

class ProfileScreen extends ConsumerWidget {
  final String? userId;
  const ProfileScreen({super.key, this.userId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentAuthUser = ref.watch(authStateProvider).value;
    final targetUserId = userId ?? currentAuthUser?.uid;
    
    if (currentAuthUser == null) return const LoginScreen();
    if (targetUserId == null) return const Center(child: CircularProgressIndicator());

    final isMe = targetUserId == currentAuthUser.uid;
    final firestore = ref.read(firestoreServiceProvider);
    
    final postsAsync = ref.watch(userPostsProvider(targetUserId));
    final bookmarkedPostsAsync = ref.watch(bookmarkedPostsProvider(targetUserId));
    final targetUserAsync = ref.watch(userDataProvider(targetUserId));
    final connectionsCountAsync = ref.watch(connectionCountProvider(targetUserId));

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: Text(isMe ? 'My Profile' : 'Student Profile', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
          actions: [
            if (isMe) ...[
              IconButton(
                tooltip: 'Connection Requests',
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ConnectionRequestsScreen())),
                icon: const Icon(Icons.people_outline_rounded, color: Colors.white70),
              ),
              IconButton(
                tooltip: 'Sign out',
                onPressed: () => ref.read(authServiceProvider).signOut(),
                icon: const Icon(Icons.logout_rounded, color: Colors.white70),
              ),
            ],
          ],
        ),
        body: Column(
          children: [
            // Profile Header
            Container(
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [AppColors.primary.withOpacity(0.1), Colors.transparent],
                ),
              ),
              child: targetUserAsync.when(
                data: (userData) {
                  final name = userData?['displayName'] ?? (isMe ? currentAuthUser.displayName : 'Anonymous Scholar');
                  final photoUrl = userData?['photoURL'] ?? (isMe ? currentAuthUser.photoURL : null);
                  final email = userData?['email'] ?? (isMe ? currentAuthUser.email : '');

                  return Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.primary.withOpacity(0.5), width: 2),
                        ),
                        child: CircleAvatar(
                          radius: 50,
                          backgroundColor: AppColors.surface,
                          backgroundImage: photoUrl != null ? NetworkImage(photoUrl) : null,
                          child: photoUrl == null
                              ? Text(name[0].toUpperCase(), style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: AppColors.primary))
                              : null,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(name, style: GoogleFonts.outfit(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
                      if (email.isNotEmpty)
                        Text(email, style: TextStyle(color: Colors.white38, fontSize: 13)),
                      const SizedBox(height: 12),
                      connectionsCountAsync.when(
                        data: (count) => TextButton(
                          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ConnectionsListScreen(userId: targetUserId, isMe: isMe))),
                          child: Text('Connections ($count)', style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 13)),
                        ),
                        loading: () => const SizedBox(height: 16),
                        error: (_, __) => const SizedBox(),
                      ),
                      
                      if (!isMe) ...[
                        Consumer(builder: (context, ref, child) {
                          final myConnsAsync = ref.watch(connectedUserIdsProvider(currentAuthUser.uid));
                          final theirConnsAsync = ref.watch(connectedUserIdsProvider(targetUserId));
                          
                          if (myConnsAsync.hasValue && theirConnsAsync.hasValue) {
                            final myConns = myConnsAsync.value ?? [];
                            final theirConns = theirConnsAsync.value ?? [];
                            final mutualCount = myConns.toSet().intersection(theirConns.toSet()).length;
                            
                            if (mutualCount > 0) {
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 8.0),
                                child: Text('$mutualCount mutual connection${mutualCount > 1 ? 's' : ''}', style: TextStyle(color: Colors.white38, fontSize: 12)),
                              );
                            }
                          }
                          return const SizedBox();
                        }),
                      ],
                      const SizedBox(height: 16),
                      
                      if (!isMe)
                        FutureBuilder<bool>(
                          future: firestore.areUsersConnected(currentAuthUser.uid, targetUserId),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState == ConnectionState.waiting) {
                              return const Center(child: Padding(
                                padding: EdgeInsets.all(8.0),
                                child: CircularProgressIndicator(strokeWidth: 2),
                              ));
                            }
                            
                            final isConnected = snapshot.data ?? false;

                            if (isConnected) {
                              return Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  _ActionBtn(
                                    label: 'Connected',
                                    icon: Icons.check_circle_outline_rounded,
                                    color: Colors.white24,
                                    onTap: () {},
                                  ),
                                  const SizedBox(width: 12),
                                  _ActionBtn(
                                    label: 'Message',
                                    icon: Icons.chat_bubble_outline_rounded,
                                    color: AppColors.primary,
                                    onTap: () async {
                                      final chatId = await firestore.startChat(currentAuthUser.uid, targetUserId);
                                      if (!context.mounted) return;
                                      Navigator.push(context, MaterialPageRoute(builder: (_) => ChatScreen(chatId: chatId, otherUserId: targetUserId)));
                                    },
                                  ),
                                ],
                              );
                            } else {
                              return _ActionBtn(
                                label: 'Connect',
                                icon: Icons.person_add_alt_1_rounded,
                                color: AppColors.primary,
                                onTap: () async {
                                  await firestore.sendConnectionRequest(currentAuthUser.uid, targetUserId);
                                  // Refresh the UI if possible or just show a snackbar
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Connection request sent!')));
                                  }
                                },
                              );
                            }
                          },
                        ),
                    ],
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, __) => Center(child: Text('Error: $e')),
              ),
            ),
            
            // Tabs
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
              ),
              child: TabBar(
                indicator: BoxDecoration(borderRadius: BorderRadius.circular(12), color: AppColors.primary.withOpacity(0.1)),
                indicatorSize: TabBarIndicatorSize.tab,
                labelColor: AppColors.primary,
                unselectedLabelColor: Colors.white38,
                dividerColor: Colors.transparent,
                tabs: const [
                  Tab(text: 'Buzz'),
                  Tab(text: 'Saved'),
                  Tab(text: 'About'),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: TabBarView(
                children: [
                  _buildPostList(postsAsync, 'No buzz yet', isMe: isMe),
                  _buildPostList(bookmarkedPostsAsync, 'No saved buzz yet', isMe: isMe),
                  _AboutSection(userId: targetUserId, isMe: isMe),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPostList(AsyncValue<List<dynamic>> postsAsync, String emptyTitle, {required bool isMe}) {
    return postsAsync.when(
      data: (posts) {
        final filteredPosts = isMe ? posts : posts.where((p) => !(p.isAnonymous)).toList();
        if (filteredPosts.isEmpty) return Center(child: Text(emptyTitle, style: const TextStyle(color: Colors.white24)));
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: filteredPosts.length,
          itemBuilder: (context, index) => PostCard(post: filteredPosts[index]),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, __) => Center(child: Text('Error: $e')),
    );
  }
}

class _AboutSection extends ConsumerStatefulWidget {
  final String userId;
  final bool isMe;
  const _AboutSection({required this.userId, required this.isMe});

  @override
  ConsumerState<_AboutSection> createState() => _AboutSectionState();
}

class _AboutSectionState extends ConsumerState<_AboutSection> {
  final _bioController = TextEditingController();
  bool _isEditing = false;

  @override
  void dispose() {
    _bioController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final userDataAsync = ref.watch(userDataProvider(widget.userId));

    return userDataAsync.when(
      data: (data) {
        final currentBio = data?['bio'] ?? 'No bio yet.';
        if (!_isEditing) _bioController.text = currentBio;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('ABOUT ME', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: Colors.white24, letterSpacing: 1.2, fontSize: 12)),
                  if (widget.isMe)
                    IconButton(
                      icon: Icon(_isEditing ? Icons.check_rounded : Icons.edit_rounded, color: AppColors.primary, size: 20),
                      onPressed: () async {
                        if (_isEditing) {
                          await ref.read(firestoreServiceProvider).updateUserBio(widget.userId, _bioController.text.trim());
                        }
                        setState(() => _isEditing = !_isEditing);
                      },
                    ),
                ],
              ),
              const SizedBox(height: 16),
              if (_isEditing)
                TextField(
                  controller: _bioController,
                  maxLines: 5,
                  style: const TextStyle(color: Colors.white, height: 1.5),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: Colors.white.withOpacity(0.05),
                    hintText: 'Tell the campus about yourself...',
                    hintStyle: const TextStyle(color: Colors.white24),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                  ),
                )
              else
                Text(currentBio, style: const TextStyle(color: Colors.white, fontSize: 16, height: 1.6)),
            ],
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, __) => Text('Error: $e'),
    );
  }
}

class _ActionBtn extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _ActionBtn({required this.label, required this.icon, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: color == AppColors.primary ? color : Colors.transparent,
        foregroundColor: color == AppColors.primary ? Colors.white : color,
        side: color != AppColors.primary ? BorderSide(color: color) : null,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      icon: Icon(icon, size: 18),
      label: Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
    );
  }
}
