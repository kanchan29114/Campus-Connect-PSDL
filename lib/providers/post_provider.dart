import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart' show StateProvider;
import '../models/post_model.dart';
import '../services/firestore_service.dart';
import 'auth_provider.dart';

// Firestore service provider
final firestoreServiceProvider = Provider<FirestoreService>((ref) {
  return FirestoreService();
});

// All posts provider
final postsProvider = StreamProvider<List<Post>>((ref) {
  return ref.watch(firestoreServiceProvider).getPosts();
});

// Selected category provider
final selectedCategoryProvider = StateProvider<String?>((ref) => null);

// Search query provider
final searchQueryProvider = StateProvider<String>((ref) => '');

// Sort option provider
enum SortOption { popular, recent, trending, oldest }

final sortOptionProvider = StateProvider<SortOption>(
  (ref) => SortOption.recent,
);

// Filtered posts provider (combines category filter, search, and sorting)
final filteredPostsProvider = Provider<List<Post>>((ref) {
  final postsAsync = ref.watch(postsProvider);
  final selectedCategory = ref.watch(selectedCategoryProvider);
  final searchQuery = ref.watch(searchQueryProvider);
  final sortOption = ref.watch(sortOptionProvider);

  return postsAsync.when(
    data: (posts) {
      var filtered = List<Post>.from(posts);

      // Filter by category
      if (selectedCategory != null) {
        filtered = filtered
            .where((post) => post.category == selectedCategory)
            .toList();
      }

      // Filter by search query
      if (searchQuery.isNotEmpty) {
        filtered = filtered.where((post) {
          return post.title.toLowerCase().contains(searchQuery.toLowerCase()) ||
              post.description.toLowerCase().contains(
                searchQuery.toLowerCase(),
              );
        }).toList();
      }

      // Sort posts based on selected option
      // Pinned posts always come first
      filtered.sort((a, b) {
        if (a.isPinned && !b.isPinned) return -1;
        if (!a.isPinned && b.isPinned) return 1;
        
        // Within same pin status, apply user sort
        switch (sortOption) {
          case SortOption.popular:
            return b.score.compareTo(a.score);
          case SortOption.trending:
            return b.trendingScore.compareTo(a.trendingScore);
          case SortOption.recent:
            return b.createdAt.compareTo(a.createdAt);
          case SortOption.oldest:
            return a.createdAt.compareTo(b.createdAt);
        }
      });

      return filtered;
    },
    loading: () => [],
    error: (_, __) => [],
  );
});

// User posts provider
final userPostsProvider = StreamProvider.family<List<Post>, String>((
  ref,
  userId,
) {
  return ref.watch(firestoreServiceProvider).getPostsByUser(userId);
});

// Bookmarked posts provider
final bookmarkedPostsProvider = StreamProvider.family<List<Post>, String>((
  ref,
  userId,
) {
  return ref.watch(firestoreServiceProvider).getBookmarkedPosts(userId);
});
// Connection providers
final connectionStatusProvider = StreamProvider.family<String?, String>((ref, otherUserId) {
  final currentUserId = ref.watch(authStateProvider).value?.uid;
  if (currentUserId == null) return Stream.value(null);
  return ref.read(firestoreServiceProvider).getConnectionStatus(currentUserId, otherUserId);
});

final connectionCountProvider = StreamProvider.family<int, String>((ref, userId) {
  return ref.read(firestoreServiceProvider).getConnectionCount(userId);
});

final messagesProvider = StreamProvider.family<List<Map<String, dynamic>>, String>((ref, chatId) {
  return ref.read(firestoreServiceProvider).getMessages(chatId);
});

final userDataProvider = StreamProvider.family<Map<String, dynamic>?, String>((ref, userId) {
  return FirebaseFirestore.instance.collection('users').doc(userId).snapshots().map((doc) => doc.data());
});

final connectedUserIdsProvider = StreamProvider.family<List<String>, String>((ref, userId) {
  return ref.read(firestoreServiceProvider).getConnectedUserIds(userId);
});

final connectedPostsProvider = Provider<List<Post>>((ref) {
  final currentUser = ref.watch(authStateProvider).value;
  if (currentUser == null) return [];
  
  final connectedIdsAsync = ref.watch(connectedUserIdsProvider(currentUser.uid));
  final postsAsync = ref.watch(postsProvider);

  return connectedIdsAsync.when(
    data: (connectedIds) {
      if (connectedIds.isEmpty) return [];
      return postsAsync.when(
        data: (posts) {
          return posts.where((post) => connectedIds.contains(post.authorId)).toList();
        },
        loading: () => [],
        error: (_, __) => [],
      );
    },
    loading: () => [],
    error: (_, __) => [],
  );
});
