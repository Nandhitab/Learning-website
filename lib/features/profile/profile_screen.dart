import 'package:flutter/material.dart';
import '../auth/services/auth_service.dart';
import '../social/services/social_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'models/user_model.dart';
import '../../routes/app_routes.dart';

class ProfileScreen extends StatefulWidget {
  final String? userId; // If null, means current user's profile
  const ProfileScreen({super.key, this.userId});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final AuthService _authService = AuthService();
  final SocialService _socialService = SocialService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  late String _targetUid;
  bool _isCurrentUser = false;

  @override
  void initState() {
    super.initState();
    final currentUser = _authService.currentUser;
    if (widget.userId == null || widget.userId == currentUser?.uid) {
      _targetUid = currentUser?.uid ?? '';
      _isCurrentUser = true;
    } else {
      _targetUid = widget.userId!;
    }
  }

  Future<void> _logout() async {
    await _authService.signOut();
    if (mounted) {
      Navigator.pushReplacementNamed(context, AppRoutes.login);
    }
  }

  Future<void> _toggleFollow(bool isFollowing) async {
    if (isFollowing) {
      await _socialService.unfollowUser(_targetUid);
    } else {
      await _socialService.followUser(_targetUid);
    }
    setState(() {}); // refresh stat counts (though stream builder might handle it)
  }

  Future<void> _connect() async {
    await _socialService.sendConnectionRequest(_targetUid);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Connection request sent!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_targetUid.isEmpty) {
      return const Center(child: Text('User not found'));
    }

    return StreamBuilder<DocumentSnapshot>(
      stream: _firestore.collection('users').doc(_targetUid).snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final userModel = UserModel.fromDocument(snapshot.data!);

        return Scaffold(
          appBar: AppBar(
            title: Text(userModel.name),
            actions: [
              if (_isCurrentUser)
                IconButton(
                  icon: const Icon(Icons.logout),
                  onPressed: _logout,
                ),
            ],
          ),
          body: SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(height: 24),
                CircleAvatar(
                  radius: 50,
                  backgroundColor: Theme.of(context).primaryColor,
                  child: Text(
                    userModel.name.isNotEmpty ? userModel.name[0].toUpperCase() : '?',
                    style: const TextStyle(fontSize: 40, color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  userModel.name,
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  userModel.email,
                  style: TextStyle(fontSize: 14, color: Colors.white.withOpacity(0.6)),
                ),
                if (userModel.bio.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0),
                    child: Text(
                      userModel.bio,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                if (!_isCurrentUser) ...[
                  _buildActionButtons(),
                  const SizedBox(height: 24),
                ],
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildStatCol('Followers', userModel.followersCount),
                    _buildStatCol('Following', userModel.followingCount),
                    _buildStatCol('Connections', userModel.connectionsCount),
                  ],
                ),
                const SizedBox(height: 32),
                const Divider(),
                const SizedBox(height: 16),
                const Text(
                  'Recent Posts',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                // TODO: User Posts Feed
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatCol(String label, int count) {
    return Column(
      children: [
        Text(
          count.toString(),
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        Text(
          label,
          style: TextStyle(fontSize: 14, color: Colors.white.withOpacity(0.6)),
        ),
      ],
    );
  }

  Widget _buildActionButtons() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        StreamBuilder<bool>(
          stream: _socialService.isFollowing(_targetUid),
          builder: (context, snapshot) {
            final isFollowing = snapshot.data ?? false;
            return ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: isFollowing ? Colors.grey.shade800 : Theme.of(context).primaryColor,
              ),
              onPressed: () => _toggleFollow(isFollowing),
              child: Text(isFollowing ? 'Following' : 'Follow'),
            );
          },
        ),
        const SizedBox(width: 16),
        OutlinedButton(
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.white,
            side: const BorderSide(color: Colors.white),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          ),
          onPressed: _connect,
          child: const Text('Connect'),
        ),
      ],
    );
  }
}
