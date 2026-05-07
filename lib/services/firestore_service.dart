import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import '../models/post_model.dart';
import '../models/comment_model.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final _uuid = const Uuid();

  // Collection references
  CollectionReference get _postsCollection => _firestore.collection('posts');
  CollectionReference get _commentsCollection => _firestore.collection('comments');
  CollectionReference get _connectionsCollection => _firestore.collection('connection_requests');
  CollectionReference get _chatsCollection => _firestore.collection('chats');
  CollectionReference get _messagesCollection => _firestore.collection('messages');
  CollectionReference get _usersCollection => _firestore.collection('users');

  // ==================== POST METHODS ====================

  Stream<List<Post>> getPosts() {
    return _postsCollection.orderBy('createdAt', descending: true).snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => Post.fromMap(doc.data() as Map<String, dynamic>)).toList();
    });
  }

  Stream<List<Post>> getPostsByCategory(String category) {
    return _postsCollection
        .where('category', isEqualTo: category)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => Post.fromMap(doc.data() as Map<String, dynamic>)).toList());
  }

  Stream<List<Post>> getPostsByUser(String userId) {
    return _postsCollection.where('authorId', isEqualTo: userId).snapshots().map((snapshot) {
      final posts = snapshot.docs.map((doc) => Post.fromMap(doc.data() as Map<String, dynamic>)).toList();
      posts.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return posts;
    });
  }

  Future<void> addPost({
    required String title,
    required String description,
    required String category,
    required String authorId,
    required String authorName,
    String? authorPhotoUrl,
    List<String> imageUrls = const [],
    bool isAnonymous = false,
    bool isPinned = false,
    List<String> tags = const [],
  }) async {
    final postId = _uuid.v4();
    final post = Post(
      id: postId,
      title: title,
      description: description,
      category: category,
      authorId: authorId,
      authorName: authorName,
      authorPhotoUrl: authorPhotoUrl,
      imageUrls: imageUrls,
      createdAt: DateTime.now(),
      isAnonymous: isAnonymous,
      isPinned: isPinned,
      tags: tags,
    );
    await _postsCollection.doc(postId).set(post.toMap());
  }

  Future<void> updatePost(Post post) async {
    await _postsCollection.doc(post.id).update(post.toMap());
  }

  Future<void> deletePost(String postId) async {
    await _postsCollection.doc(postId).delete();
  }

  Future<void> toggleLike(String postId, String userId) async {
    final docRef = _postsCollection.doc(postId);
    final doc = await docRef.get();
    if (doc.exists) {
      final post = Post.fromMap(doc.data() as Map<String, dynamic>);
      List<String> likedBy = List.from(post.likedBy);
      if (likedBy.contains(userId)) {
        likedBy.remove(userId);
      } else {
        likedBy.add(userId);
      }
      await docRef.update({'likedBy': likedBy, 'likes': likedBy.length});
    }
  }

  Future<void> toggleBookmark(String postId, String userId) async {
    final docRef = _postsCollection.doc(postId);
    final doc = await docRef.get();
    if (doc.exists) {
      final post = Post.fromMap(doc.data() as Map<String, dynamic>);
      List<String> bookmarkedBy = List.from(post.bookmarkedBy);
      if (bookmarkedBy.contains(userId)) {
        bookmarkedBy.remove(userId);
      } else {
        bookmarkedBy.add(userId);
      }
      await docRef.update({'bookmarkedBy': bookmarkedBy});
    }
  }

  Future<void> toggleUpvote(String postId, String userId) async {
    final docRef = _postsCollection.doc(postId);
    final doc = await docRef.get();
    if (doc.exists) {
      final post = Post.fromMap(doc.data() as Map<String, dynamic>);
      List<String> upvotedBy = List.from(post.upvotedBy);
      List<String> downvotedBy = List.from(post.downvotedBy);
      if (downvotedBy.contains(userId)) downvotedBy.remove(userId);
      if (upvotedBy.contains(userId)) {
        upvotedBy.remove(userId);
      } else {
        upvotedBy.add(userId);
      }
      await docRef.update({'upvotedBy': upvotedBy, 'downvotedBy': downvotedBy});
    }
  }

  Future<void> toggleDownvote(String postId, String userId) async {
    final docRef = _postsCollection.doc(postId);
    final doc = await docRef.get();
    if (doc.exists) {
      final post = Post.fromMap(doc.data() as Map<String, dynamic>);
      List<String> upvotedBy = List.from(post.upvotedBy);
      List<String> downvotedBy = List.from(post.downvotedBy);
      if (upvotedBy.contains(userId)) upvotedBy.remove(userId);
      if (downvotedBy.contains(userId)) {
        downvotedBy.remove(userId);
      } else {
        downvotedBy.add(userId);
      }
      await docRef.update({'upvotedBy': upvotedBy, 'downvotedBy': downvotedBy});
    }
  }

  Stream<List<Post>> getBookmarkedPosts(String userId) {
    return _postsCollection.where('bookmarkedBy', arrayContains: userId).snapshots().map((snapshot) {
      final posts = snapshot.docs.map((doc) => Post.fromMap(doc.data() as Map<String, dynamic>)).toList();
      posts.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return posts;
    });
  }

  Stream<List<Post>> searchPosts(String query) {
    return _postsCollection.orderBy('createdAt', descending: true).snapshots().map((snapshot) {
      return snapshot.docs
          .map((doc) => Post.fromMap(doc.data() as Map<String, dynamic>))
          .where((post) => post.title.toLowerCase().contains(query.toLowerCase()) || post.description.toLowerCase().contains(query.toLowerCase()))
          .toList();
    });
  }

  // ==================== COMMENT METHODS ====================

  Future<void> addComment({
    required String postId,
    required String content,
    required String authorId,
    required String authorName,
    String? authorPhotoUrl,
  }) async {
    final commentId = _uuid.v4();
    final comment = Comment(
      id: commentId,
      postId: postId,
      content: content,
      authorId: authorId,
      authorName: authorName,
      authorPhotoUrl: authorPhotoUrl,
      createdAt: DateTime.now(),
    );
    await _commentsCollection.doc(commentId).set(comment.toMap());
    await _postsCollection.doc(postId).update({'commentCount': FieldValue.increment(1)});
  }

  Stream<List<Comment>> getComments(String postId) {
    return _commentsCollection.where('postId', isEqualTo: postId).snapshots().map((snapshot) {
      final comments = snapshot.docs.map((doc) => Comment.fromMap(doc.data() as Map<String, dynamic>)).toList();
      comments.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      return comments;
    });
  }

  Future<void> deleteComment(String commentId, String postId) async {
    await _commentsCollection.doc(commentId).delete();
    await _postsCollection.doc(postId).update({'commentCount': FieldValue.increment(-1)});
  }

  // ==================== CONNECTION METHODS ====================

  Future<void> sendConnectionRequest(String senderId, String receiverId) async {
    final requestId = '${senderId}_${receiverId}';
    await _connectionsCollection.doc(requestId).set({
      'id': requestId,
      'senderId': senderId,
      'receiverId': receiverId,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> acceptConnectionRequest(String requestId) async {
    await _connectionsCollection.doc(requestId).update({'status': 'accepted'});
  }

  Future<void> deleteConnection(String requestId) async {
    await _connectionsCollection.doc(requestId).delete();
  }

  Stream<DocumentSnapshot?> getConnectionRequestStream(String user1, String user2) {
    return _connectionsCollection
        .where(Filter.or(
          Filter.and(Filter('senderId', isEqualTo: user1), Filter('receiverId', isEqualTo: user2)),
          Filter.and(Filter('senderId', isEqualTo: user2), Filter('receiverId', isEqualTo: user1)),
        ))
        .snapshots()
        .map((snapshot) => snapshot.docs.isNotEmpty ? snapshot.docs.first : null);
  }

  Future<bool> areUsersConnected(String user1, String user2) async {
    print("USER1: $user1, USER2: $user2");
    // Fetch all connection requests, no complex filters
    final snapshot = await _connectionsCollection.get();
    
    for (var doc in snapshot.docs) {
      final data = doc.data() as Map<String, dynamic>;
      final sId = data['senderId'];
      final rId = data['receiverId'];
      final status = data['status'];
      
      if ((sId == user1 && rId == user2) || (sId == user2 && rId == user1)) {
        if (status == 'accepted') {
          print("MATCH FOUND");
          return true;
        }
      }
    }
    return false;
  }

  Stream<String?> getConnectionStatus(String currentUserId, String otherUserId) {
    return getConnectionRequestStream(currentUserId, otherUserId).map((doc) => doc?.get('status') as String?);
  }

  Stream<int> getConnectionCount(String userId) {
    return _connectionsCollection.where('status', isEqualTo: 'accepted').snapshots().map((snapshot) {
      return snapshot.docs.where((doc) => doc.get('senderId') == userId || doc.get('receiverId') == userId).length;
    });
  }

  Stream<List<String>> getConnectedUserIds(String userId) {
    return _connectionsCollection.where('status', isEqualTo: 'accepted').snapshots().map((snapshot) {
      final ids = <String>[];
      for (var doc in snapshot.docs) {
        if (doc.get('senderId') == userId) ids.add(doc.get('receiverId'));
        if (doc.get('receiverId') == userId) ids.add(doc.get('senderId'));
      }
      return ids;
    });
  }

  // ==================== CHAT METHODS ====================

  Future<String> startChat(String user1, String user2) async {
    final users = [user1, user2]..sort();
    final chatId = users.join('_');
    final doc = await _chatsCollection.doc(chatId).get();
    if (!doc.exists) {
      await _chatsCollection.doc(chatId).set({
        'id': chatId,
        'users': users,
        'lastMessageTime': FieldValue.serverTimestamp(),
      });
    }
    return chatId;
  }

  Future<void> sendMessage(String chatId, String senderId, String text) async {
    final messageId = _uuid.v4();
    await _messagesCollection.doc(messageId).set({
      'id': messageId,
      'chatId': chatId,
      'senderId': senderId,
      'text': text,
      'timestamp': FieldValue.serverTimestamp(),
    });
    await _chatsCollection.doc(chatId).update({'lastMessageTime': FieldValue.serverTimestamp()});
  }

  Stream<List<Map<String, dynamic>>> getMessages(String chatId) {
    return _messagesCollection
        .where('chatId', isEqualTo: chatId)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => doc.data() as Map<String, dynamic>).toList());
  }

  Future<Map<String, dynamic>?> getUserData(String userId) async {
    final doc = await _usersCollection.doc(userId).get();
    return doc.exists ? doc.data() as Map<String, dynamic> : null;
  }

  Future<void> updateUserBio(String userId, String bio) async {
    await _usersCollection.doc(userId).set({
      'bio': bio,
    }, SetOptions(merge: true));
  }

  Stream<List<Map<String, dynamic>>> getPendingRequests(String userId) {
    return _connectionsCollection
        .where('receiverId', isEqualTo: userId)
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => doc.data() as Map<String, dynamic>).toList());
  }

  Stream<List<Map<String, dynamic>>> getAllUsers() {
    return _usersCollection.snapshots().map((snapshot) => snapshot.docs.map((doc) {
          final data = doc.data() as Map<String, dynamic>;
          data['uid'] = doc.id; // Ensure uid is present
          return data;
        }).toList());
  }
}
