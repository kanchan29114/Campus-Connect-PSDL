import 'package:cloud_firestore/cloud_firestore.dart';

class Post {
  final String id;
  final String title;
  final String description;
  final String category;
  final String authorId;
  final String authorName;
  final String? authorPhotoUrl;
  final List<String> imageUrls; // Multiple images
  final DateTime createdAt;
  final List<String> likedBy; 
  final List<String> upvotedBy;
  final List<String> downvotedBy;
  final List<String> bookmarkedBy;
  final int commentCount;
  final bool isAnonymous;
  final bool isPinned;
  final List<String> tags;

  Post({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.authorId,
    required this.authorName,
    this.authorPhotoUrl,
    this.imageUrls = const [],
    required this.createdAt,
    this.likedBy = const [],
    this.upvotedBy = const [],
    this.downvotedBy = const [],
    this.bookmarkedBy = const [],
    this.commentCount = 0,
    this.isAnonymous = false,
    this.isPinned = false,
    this.tags = const [],
  });

  // Backwards compatibility for single imageUrl
  String? get imageUrl => imageUrls.isNotEmpty ? imageUrls.first : null;

  // Calculate score for trending logic
  int get score => upvotedBy.length - downvotedBy.length;
  int get trendingScore => score + (commentCount * 2); // Simple trending logic

  // Convert Post to Map for Firestore
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'category': category,
      'authorId': authorId,
      'authorName': authorName,
      'authorPhotoUrl': authorPhotoUrl,
      'imageUrls': imageUrls,
      'createdAt': Timestamp.fromDate(createdAt),
      'likedBy': likedBy,
      'upvotedBy': upvotedBy,
      'downvotedBy': downvotedBy,
      'bookmarkedBy': bookmarkedBy,
      'commentCount': commentCount,
      'isAnonymous': isAnonymous,
      'isPinned': isPinned,
      'tags': tags,
    };
  }

  // Create Post from Firestore document
  factory Post.fromMap(Map<String, dynamic> map) {
    final createdAtRaw = map['createdAt'];
    
    // Handle legacy single imageUrl
    List<String> images = [];
    if (map['imageUrls'] != null) {
      images = List<String>.from(map['imageUrls']);
    } else if (map['imageUrl'] != null) {
      images = [map['imageUrl']];
    }

    return Post(
      id: map['id'] as String? ?? '',
      title: map['title'] as String? ?? '',
      description: map['description'] as String? ?? '',
      category: map['category'] as String? ?? '',
      authorId: map['authorId'] as String? ?? '',
      authorName: map['authorName'] as String? ?? 'Anonymous',
      authorPhotoUrl: map['authorPhotoUrl'] as String?,
      imageUrls: images,
      createdAt: createdAtRaw is Timestamp ? createdAtRaw.toDate() : DateTime.now(),
      likedBy: List<String>.from(map['likedBy'] as Iterable<dynamic>? ?? []),
      upvotedBy: List<String>.from(map['upvotedBy'] as Iterable<dynamic>? ?? []),
      downvotedBy: List<String>.from(map['downvotedBy'] as Iterable<dynamic>? ?? []),
      bookmarkedBy: List<String>.from(map['bookmarkedBy'] as Iterable<dynamic>? ?? []),
      commentCount: map['commentCount'] as int? ?? 0,
      isAnonymous: map['isAnonymous'] as bool? ?? false,
      isPinned: map['isPinned'] as bool? ?? false,
      tags: List<String>.from(map['tags'] as Iterable<dynamic>? ?? []),
    );
  }

  // Create a copy with modifications
  Post copyWith({
    String? id,
    String? title,
    String? description,
    String? category,
    String? authorId,
    String? authorName,
    String? authorPhotoUrl,
    List<String>? imageUrls,
    DateTime? createdAt,
    List<String>? upvotedBy,
    List<String>? downvotedBy,
    List<String>? likedBy,
    List<String>? bookmarkedBy,
    int? commentCount,
    bool? isAnonymous,
    bool? isPinned,
    List<String>? tags,
  }) {
    return Post(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      authorId: authorId ?? this.authorId,
      authorName: authorName ?? this.authorName,
      authorPhotoUrl: authorPhotoUrl ?? this.authorPhotoUrl,
      imageUrls: imageUrls ?? this.imageUrls,
      createdAt: createdAt ?? this.createdAt,
      likedBy: likedBy ?? this.likedBy,
      upvotedBy: upvotedBy ?? this.upvotedBy,
      downvotedBy: downvotedBy ?? this.downvotedBy,
      bookmarkedBy: bookmarkedBy ?? this.bookmarkedBy,
      commentCount: commentCount ?? this.commentCount,
      isAnonymous: isAnonymous ?? this.isAnonymous,
      isPinned: isPinned ?? this.isPinned,
      tags: tags ?? this.tags,
    );
  }
}
