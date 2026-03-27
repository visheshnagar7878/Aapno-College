import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:aapno_college/app_theme.dart';
import 'comment_screen.dart';
import 'package:intl/intl.dart';

class PostDetailScreen extends StatelessWidget {
  final String postId;
  
  const PostDetailScreen({super.key, required this.postId});

  Widget _buildPostDetail(Map<String, dynamic> postData, String userRole, User? currentUser) {
    final authorId = postData['authorId'] ?? '';
    final postAuthorName = postData['authorName'] ?? 'Anonymous';

    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance.collection('users').doc(authorId).get(),
      builder: (context, userSnapshot) {
        String authorName = postAuthorName;
        String? profileImageUrl;

        if (userSnapshot.hasData && userSnapshot.data!.exists) {
          final userData = userSnapshot.data!.data() as Map<String, dynamic>;
          authorName = userData['name'] ?? postAuthorName;
          profileImageUrl = userData['profilePicture'];
        }

        return Card(
          margin: const EdgeInsets.all(16),
          color: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 3,
          shadowColor: Colors.black26,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Author info
                Row(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: AppTheme.lightTheme.primaryColor,
                      backgroundImage: profileImageUrl != null && profileImageUrl.isNotEmpty
                          ? NetworkImage(profileImageUrl)
                          : null,
                      child: profileImageUrl == null || profileImageUrl.isEmpty
                          ? Text(
                              authorName.isNotEmpty ? authorName[0].toUpperCase() : "A",
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            authorName,
                            style: AppTheme.lightTheme.textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: Colors.black87,
                            ),
                          ),
                          Text(
                            _formatTimestamp(postData['timestamp']),
                            style: AppTheme.lightTheme.textTheme.bodySmall?.copyWith(
                              color: Colors.grey[600],
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.blue[100],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        (postData['role'] ?? 'Student').toUpperCase(),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue[800],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Post content
                Text(
                  postData['content'] ?? "",
                  style: AppTheme.lightTheme.textTheme.bodyLarge?.copyWith(
                    fontSize: 16,
                    color: Colors.black87,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),

                // Interaction stats
                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('posts')
                      .doc(postId)
                      .collection('likes')
                      .snapshots(),
                  builder: (context, likesSnapshot) {
                    final likesCount = likesSnapshot.data?.docs.length ?? 0;
                    final hasLiked = currentUser != null && 
                        likesSnapshot.hasData &&
                        likesSnapshot.data!.docs.any((doc) => doc.id == currentUser.uid);

                    return StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('posts')
                          .doc(postId)
                          .collection('comments')
                          .snapshots(),
                      builder: (context, commentsSnapshot) {
                        final commentsCount = commentsSnapshot.data?.docs.length ?? 0;

                        return Column(
                          children: [
                            const Divider(height: 1, color: Colors.grey),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                if (userRole == "student") ...[
                                  // Like button for students
                                  TextButton.icon(
                                    onPressed: currentUser != null 
                                        ? () => _toggleLike(hasLiked, currentUser) 
                                        : null,
                                    icon: Icon(
                                      hasLiked ? Icons.favorite : Icons.favorite_border,
                                      color: hasLiked ? Colors.red : Colors.grey[600],
                                      size: 20,
                                    ),
                                    label: Text(
                                      "$likesCount ${likesCount == 1 ? 'like' : 'likes'}",
                                      style: TextStyle(
                                        color: hasLiked ? Colors.red : Colors.grey[600],
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                  // Comment button for students
                                  TextButton.icon(
                                    onPressed: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => CommentScreen(
                                            postId: postId,
                                            userRole: userRole,
                                          ),
                                        ),
                                      );
                                    },
                                    icon: Icon(Icons.comment_outlined, 
                                        color: Colors.grey[600], size: 20),
                                    label: Text(
                                      "$commentsCount ${commentsCount == 1 ? 'comment' : 'comments'}",
                                      style: TextStyle(
                                        color: Colors.grey[600],
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ] else ...[
                                  // Read-only stats for non-students
                                  Row(
                                    children: [
                                      Icon(Icons.favorite, color: Colors.grey[400], size: 18),
                                      const SizedBox(width: 4),
                                      Text(
                                        "$likesCount ${likesCount == 1 ? 'like' : 'likes'}",
                                        style: TextStyle(color: Colors.grey[600], fontSize: 14),
                                      ),
                                      const SizedBox(width: 20),
                                      Icon(Icons.comment, color: Colors.grey[400], size: 18),
                                      const SizedBox(width: 4),
                                      Text(
                                        "$commentsCount ${commentsCount == 1 ? 'comment' : 'comments'}",
                                        style: TextStyle(color: Colors.grey[600], fontSize: 14),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ],
                        );
                      },
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _toggleLike(bool hasLiked, User currentUser) async {
    try {
      final likesRef = FirebaseFirestore.instance
          .collection('posts')
          .doc(postId)
          .collection('likes')
          .doc(currentUser.uid);

      if (hasLiked) {
        await likesRef.delete();
        await FirebaseFirestore.instance
            .collection('posts')
            .doc(postId)
            .update({'likesCount': FieldValue.increment(-1)});
      } else {
        await likesRef.set({
          'userId': currentUser.uid,
          'timestamp': FieldValue.serverTimestamp(),
        });
        await FirebaseFirestore.instance
            .collection('posts')
            .doc(postId)
            .update({'likesCount': FieldValue.increment(1)});
      }
    } catch (e) {
      debugPrint('Error toggling like: $e');
    }
  }

  String _formatTimestamp(dynamic timestamp) {
    if (timestamp == null) return "Just now";
    
    DateTime dt;
    if (timestamp is Timestamp) {
      dt = timestamp.toDate();
    } else if (timestamp is DateTime) {
      dt = timestamp;
    } else {
      return "Just now";
    }
    
    final now = DateTime.now();
    final diff = now.difference(dt);

    if (diff.inSeconds < 30) return "Just now";
    if (diff.inMinutes < 1) return "${diff.inSeconds}s ago";
    if (diff.inMinutes < 60) return "${diff.inMinutes}m ago";
    if (diff.inHours < 24) return "${diff.inHours}h ago";
    if (diff.inDays < 7) return "${diff.inDays}d ago";
    
    return DateFormat('MMM dd, yyyy').format(dt);
  }

  @override
  Widget build(BuildContext context) {
    // ✅ Fixed: Now using currentUser in the widget tree
    final currentUser = FirebaseAuth.instance.currentUser;
    
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: AppTheme.lightTheme.appBarTheme.backgroundColor,
        title: const Text("Post"),
        centerTitle: true,
        elevation: 1,
        // ✅ Using currentUser in AppBar actions
        actions: [
          if (currentUser != null)
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: CircleAvatar(
                radius: 16,
                backgroundColor: AppTheme.lightTheme.primaryColor,
                child: Text(
                  (currentUser.displayName?.substring(0, 1) ?? currentUser.email?.substring(0, 1) ?? "U").toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
        ],
      ),
      body: FutureBuilder<DocumentSnapshot>(
        future: FirebaseFirestore.instance.collection('posts').doc(postId).get(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: AppTheme.lightTheme.primaryColor),
                  const SizedBox(height: 16),
                  const Text("Loading post..."),
                ],
              ),
            );
          }
          
          if (!snapshot.hasData || !snapshot.data!.exists) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 64, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  const Text("Post not found"),
                  const SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text("Go Back"),
                  ),
                ],
              ),
            );
          }
          
          final post = snapshot.data!.data() as Map<String, dynamic>;
          
          return SingleChildScrollView(
            child: Column(
              children: [
                // ✅ Now passing currentUser to _buildPostDetail method
                _buildPostDetail(post, "student", currentUser),
                const SizedBox(height: 16),
                // Comments section
                Container(
                  constraints: BoxConstraints(
                    minHeight: MediaQuery.of(context).size.height * 0.4,
                  ),
                  child:  CommentScreen(
                    postId: postId,
                    userRole: "student",
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
