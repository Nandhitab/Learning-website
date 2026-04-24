import 'package:cloud_firestore/cloud_firestore.dart';
import '../../auth/services/auth_service.dart';

class FeedService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AuthService _authService = AuthService();

  // Create a new post
  Future<void> createPost(String text) async {
    final currentUserUid = _authService.currentUser?.uid;
    if (currentUserUid == null) return;

    // Fetch user name
    final userDoc = await _firestore.collection('users').doc(currentUserUid).get();
    final userName = userDoc.data()?['name'] ?? 'Unknown User';

    await _firestore.collection('posts').add({
      'authorUid': currentUserUid,
      'authorName': userName,
      'text': text,
      'likesCount': 0,
      'commentsCount': 0,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // Get stream of all posts (global feed)
  Stream<QuerySnapshot> getGlobalPostsStream() {
    return _firestore
        .collection('posts')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // Like a post
  Future<void> likePost(String postId) async {
    final currentUserUid = _authService.currentUser?.uid;
    if (currentUserUid == null) return;

    final likeRef = _firestore.collection('posts').doc(postId).collection('likes').doc(currentUserUid);
    final docSnap = await likeRef.get();

    if (docSnap.exists) {
      // Unlike
      await likeRef.delete();
      await _firestore.collection('posts').doc(postId).update({
        'likesCount': FieldValue.increment(-1),
      });
    } else {
      // Like
      await likeRef.set({'timestamp': FieldValue.serverTimestamp()});
      await _firestore.collection('posts').doc(postId).update({
        'likesCount': FieldValue.increment(1),
      });
    }
  }

  // Add Comment
  Future<void> addComment(String postId, String commentText) async {
    final currentUserUid = _authService.currentUser?.uid;
    if (currentUserUid == null || commentText.trim().isEmpty) return;

    final userDoc = await _firestore.collection('users').doc(currentUserUid).get();
    final userName = userDoc.data()?['name'] ?? 'Unknown';

    await _firestore.collection('posts').doc(postId).collection('comments').add({
      'authorUid': currentUserUid,
      'authorName': userName,
      'text': commentText.trim(),
      'createdAt': FieldValue.serverTimestamp(),
    });

    await _firestore.collection('posts').doc(postId).update({
      'commentsCount': FieldValue.increment(1),
    });
  }

  // Stream of comments for a post
  Stream<QuerySnapshot> getCommentsStream(String postId) {
    return _firestore
        .collection('posts')
        .doc(postId)
        .collection('comments')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }
}
