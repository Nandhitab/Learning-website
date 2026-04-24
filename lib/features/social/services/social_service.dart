import 'package:cloud_firestore/cloud_firestore.dart';
import '../../auth/services/auth_service.dart';

class SocialService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AuthService _authService = AuthService();

  // Follow a user
  Future<void> followUser(String targetUid) async {
    final currentUserUid = _authService.currentUser?.uid;
    if (currentUserUid == null || currentUserUid == targetUid) return;

    final batch = _firestore.batch();

    // 1. Add targetUid to the current user's 'following' subcollection
    final followingRef = _firestore
        .collection('users')
        .doc(currentUserUid)
        .collection('following')
        .doc(targetUid);

    // 2. Add currentUserUid to target user's 'followers' subcollection
    final followerRef = _firestore
        .collection('users')
        .doc(targetUid)
        .collection('followers')
        .doc(currentUserUid);

    batch.set(followingRef, {'timestamp': FieldValue.serverTimestamp()});
    batch.set(followerRef, {'timestamp': FieldValue.serverTimestamp()});

    // 3. Increment counts
    final currentUserRef = _firestore.collection('users').doc(currentUserUid);
    final targetUserRef = _firestore.collection('users').doc(targetUid);

    batch.update(currentUserRef, {'followingCount': FieldValue.increment(1)});
    batch.update(targetUserRef, {'followersCount': FieldValue.increment(1)});

    await batch.commit();
  }

  // Unfollow a user
  Future<void> unfollowUser(String targetUid) async {
    final currentUserUid = _authService.currentUser?.uid;
    if (currentUserUid == null || currentUserUid == targetUid) return;

    final batch = _firestore.batch();

    final followingRef = _firestore
        .collection('users')
        .doc(currentUserUid)
        .collection('following')
        .doc(targetUid);

    final followerRef = _firestore
        .collection('users')
        .doc(targetUid)
        .collection('followers')
        .doc(currentUserUid);

    batch.delete(followingRef);
    batch.delete(followerRef);

    final currentUserRef = _firestore.collection('users').doc(currentUserUid);
    final targetUserRef = _firestore.collection('users').doc(targetUid);

    batch.update(currentUserRef, {'followingCount': FieldValue.increment(-1)});
    batch.update(targetUserRef, {'followersCount': FieldValue.increment(-1)});

    await batch.commit();
  }

  // Check if current user is following target user
  Stream<bool> isFollowing(String targetUid) {
    final currentUserUid = _authService.currentUser?.uid;
    if (currentUserUid == null) return Stream.value(false);

    return _firestore
        .collection('users')
        .doc(currentUserUid)
        .collection('following')
        .doc(targetUid)
        .snapshots()
        .map((snapshot) => snapshot.exists);
  }

  // Send a connection request (LinkedIn style)
  Future<void> sendConnectionRequest(String targetUid) async {
    final currentUserUid = _authService.currentUser?.uid;
    if (currentUserUid == null || currentUserUid == targetUid) return;

    await _firestore
        .collection('users')
        .doc(targetUid)
        .collection('connection_requests')
        .doc(currentUserUid)
        .set({
      'from': currentUserUid,
      'status': 'pending',
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  // Accept a connection request
  Future<void> acceptConnectionRequest(String requestUid) async {
    final currentUserUid = _authService.currentUser?.uid;
    if (currentUserUid == null) return;

    final batch = _firestore.batch();

    // 1. Add to current user's connections
    final myConnectionRef = _firestore
        .collection('users')
        .doc(currentUserUid)
        .collection('connections')
        .doc(requestUid);

    // 2. Add to requester's connections
    final requesterConnectionRef = _firestore
        .collection('users')
        .doc(requestUid)
        .collection('connections')
        .doc(currentUserUid);

    batch.set(myConnectionRef, {'timestamp': FieldValue.serverTimestamp()});
    batch.set(requesterConnectionRef, {'timestamp': FieldValue.serverTimestamp()});

    // 3. Remove the pending request
    final requestRef = _firestore
        .collection('users')
        .doc(currentUserUid)
        .collection('connection_requests')
        .doc(requestUid);
    batch.delete(requestRef);

    // 4. Increment counts
    final currentUserRef = _firestore.collection('users').doc(currentUserUid);
    final requesterUserRef = _firestore.collection('users').doc(requestUid);

    batch.update(currentUserRef, {'connectionsCount': FieldValue.increment(1)});
    batch.update(requesterUserRef, {'connectionsCount': FieldValue.increment(1)});

    await batch.commit();
  }
}
