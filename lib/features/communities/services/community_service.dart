import 'package:cloud_firestore/cloud_firestore.dart';
import '../../auth/services/auth_service.dart';

class CommunityService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AuthService _authService = AuthService();

  // Create a new community
  Future<void> createCommunity(String name, String description) async {
    final currentUserUid = _authService.currentUser?.uid;
    if (currentUserUid == null) throw Exception('Not logged in');

    await _firestore.collection('communities').add({
      'name': name.trim(),
      'description': description.trim(),
      'creatorId': currentUserUid,
      'memberIds': [currentUserUid], // Creator is automatically a member
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // Join a community
  Future<void> joinCommunity(String communityId) async {
    final currentUserUid = _authService.currentUser?.uid;
    if (currentUserUid == null) throw Exception('Not logged in');

    await _firestore.collection('communities').doc(communityId).update({
      'memberIds': FieldValue.arrayUnion([currentUserUid]),
    });
  }

  // Leave a community
  Future<void> leaveCommunity(String communityId) async {
    final currentUserUid = _authService.currentUser?.uid;
    if (currentUserUid == null) throw Exception('Not logged in');

    await _firestore.collection('communities').doc(communityId).update({
      'memberIds': FieldValue.arrayRemove([currentUserUid]),
    });
  }

  // Get stream of all communities
  Stream<QuerySnapshot> getCommunitiesStream() {
    return _firestore
        .collection('communities')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }
}
