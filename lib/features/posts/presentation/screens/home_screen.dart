import 'package:campus_connect/features/posts/presentation/screens/add_post_screen.dart';
import 'package:campus_connect/features/posts/presentation/widgets/post_card.dart';
import 'package:campus_connect/features/profiles/presentation/screens/explore_students_screen.dart';
import 'package:campus_connect/features/profiles/presentation/screens/profile_screen.dart';
import 'package:campus_connect/providers/auth_provider.dart';
import 'package:campus_connect/providers/post_provider.dart';
import 'package:campus_connect/shared/widgets/app_empty_state.dart';
import 'package:campus_connect/utils/constants.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filteredPosts = ref.watch(filteredPostsProvider);
    final selectedCategory = ref.watch(selectedCategoryProvider);
    final currentUser = ref.watch(authStateProvider).value;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          AppBranding.appName,
          style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 24),
        ),
        leading: Padding(
          padding: const EdgeInsets.all(10.0),
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.hub_rounded, color: AppColors.primary, size: 20),
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Find Students',
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ExploreStudentsScreen())),
            icon: const Icon(Icons.search_rounded, color: Colors.white70),
          ),
          IconButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ProfileScreen()),
              );
            },
            icon: Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.primary.withOpacity(0.5), width: 1.5),
              ),
              child: CircleAvatar(
                radius: 14,
                backgroundColor: AppColors.surface,
                backgroundImage: currentUser?.photoURL != null ? NetworkImage(currentUser!.photoURL!) : null,
                child: currentUser?.photoURL == null ? const Icon(Icons.person, size: 18, color: Colors.white38) : null,
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          // Search & Filters Header
          Container(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
            child: Column(
              children: [
                // Search Bar
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white.withOpacity(0.05)),
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (value) {
                      setState(() {});
                      ref.read(searchQueryProvider.notifier).state = value;
                    },
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Search campus buzz...',
                      hintStyle: TextStyle(color: Colors.white.withOpacity(0.2)),
                      prefixIcon: const Icon(Icons.search_rounded, color: AppColors.primary),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 15),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                _searchController.clear();
                                setState(() {});
                                ref.read(searchQueryProvider.notifier).state = '';
                              },
                              icon: const Icon(Icons.close_rounded, size: 20, color: Colors.white24),
                            )
                          : null,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                
                // Categories Horizontal List
                SizedBox(
                  height: 36,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      _FilterChip(
                        label: 'All',
                        isSelected: selectedCategory == null,
                        onSelected: (_) => ref.read(selectedCategoryProvider.notifier).state = null,
                      ),
                      ...PostCategory.all.map((category) => _FilterChip(
                            label: category,
                            isSelected: selectedCategory == category,
                            onSelected: (_) => ref.read(selectedCategoryProvider.notifier).state = category,
                          )),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Sort Options
                Row(
                  children: [
                    Text('SORT BY', style: GoogleFonts.outfit(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white24, letterSpacing: 1)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: SortOption.values.map((option) {
                            final isSelected = ref.watch(sortOptionProvider) == option;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: InkWell(
                                onTap: () => ref.read(sortOptionProvider.notifier).state = option,
                                borderRadius: BorderRadius.circular(8),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: isSelected ? AppColors.primary.withOpacity(0.1) : Colors.transparent,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    option.name.toUpperCase(),
                                    style: TextStyle(
                                      color: isSelected ? AppColors.primary : Colors.white38,
                                      fontSize: 11,
                                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Feed
          Expanded(
            child: ref.watch(postsProvider).when(
                  data: (_) {
                    final connectedPosts = ref.watch(connectedPostsProvider);
                    // Exclude connected posts from the main feed to avoid duplicates
                    var otherPosts = filteredPosts.where((p) => !connectedPosts.any((cp) => cp.id == p.id)).toList();

                    if (filteredPosts.isEmpty && connectedPosts.isEmpty) {
                      return const AppEmptyState(
                        icon: Icons.auto_awesome_outlined,
                        title: 'Quiet on campus today',
                        subtitle: 'Be the first to share something!',
                      );
                    }

                    return RefreshIndicator(
                      onRefresh: () async => ref.refresh(postsProvider),
                      color: AppColors.primary,
                      backgroundColor: AppColors.surface,
                      child: ListView(
                        padding: const EdgeInsets.only(bottom: 100),
                        children: [
                          if (connectedPosts.isNotEmpty) ...[
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                              child: Text('🔥 From Your Connections', style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                            ),
                            ...connectedPosts.map((post) => PostCard(post: post)),
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
                              child: Divider(color: Colors.white12),
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                              child: Text('🌍 Explore Campus', style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white38)),
                            ),
                          ],
                          ...otherPosts.map((post) => PostCard(post: post)),
                        ],
                      ),
                    );
                  },
                  loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
                  error: (error, stack) => AppEmptyState(
                    icon: Icons.error_outline,
                    title: 'Feed unavailable',
                    subtitle: error.toString(),
                  ),
                ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AddPostScreen()),
          );
        },
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add_rounded, color: Colors.white, size: 28),
        label: const Text('Build Buzz', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final Function(bool) onSelected;

  const _FilterChip({required this.label, required this.isSelected, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: isSelected,
        onSelected: onSelected,
        selectedColor: AppColors.primary.withOpacity(0.2),
        backgroundColor: Colors.transparent,
        labelStyle: TextStyle(
          color: isSelected ? AppColors.primary : Colors.white60,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          fontSize: 13,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: isSelected ? AppColors.primary : Colors.white12),
        ),
        showCheckmark: false,
      ),
    );
  }
}
