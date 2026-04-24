import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String name;
  final String email;
  final String bio;
  final int followersCount;
  final int followingCount;
  final int connectionsCount;

  UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.bio,
    this.followersCount = 0,
    this.followingCount = 0,
    this.connectionsCount = 0,
  });

  factory UserModel.fromMap(Map<String, dynamic> data) {
    return UserModel(
      uid: data['uid'] ?? '',
      name: data['name'] ?? '',
      email: data['email'] ?? '',
      bio: data['bio'] ?? '',
      followersCount: data['followersCount'] ?? 0,
      followingCount: data['followingCount'] ?? 0,
      connectionsCount: data['connectionsCount'] ?? 0,
    );
  }

  factory UserModel.fromDocument(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>?;
    if (data == null) {
      return UserModel(uid: doc.id, name: 'Unknown', email: '', bio: '');
    }
    return UserModel.fromMap(data);
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'bio': bio,
      'followersCount': followersCount,
      'followingCount': followingCount,
      'connectionsCount': connectionsCount,
    };
  }
}
