// lib/services/post_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';

Future<void> toggleLike(String postId, String userId, List<String> currentLikes) async {
  final postRef = FirebaseFirestore.instance.collection('posts').doc(postId);
  final postSnapshot = await postRef.get();

  if (!postSnapshot.exists) return;

  final postData = postSnapshot.data()!;
  final postOwnerId = postData['authorId']; // make sure you save this in posts
  final postOwnerName = postData['authorName'] ?? "User";

  if (currentLikes.contains(userId)) {
    // Unlike
    await postRef.update({
      'likes': FieldValue.arrayRemove([userId])
    });
  } else {
    // Like
    await postRef.update({
      'likes': FieldValue.arrayUnion([userId])
    });

    // 🔔 Add Notification
    if (userId != postOwnerId) {
      await FirebaseFirestore.instance.collection('notifications').add({
        "userId": postOwnerId,
        "message": "Your post got a new like ❤️",
        "postId": postId,
        "createdAt": Timestamp.now(),
        "ownerName": postOwnerName,
      });
    }
  }
}

Future<void> addComment(String postId, String userId, String commentText) async {
  final postRef = FirebaseFirestore.instance.collection('posts').doc(postId);
  final postSnapshot = await postRef.get();

  if (!postSnapshot.exists) return;

  final postData = postSnapshot.data()!;
  final postOwnerId = postData['authorId'];
  final postOwnerName = postData['authorName'] ?? "User";

  // ✅ Add comment
  await postRef.collection('comments').add({
    'userId': userId,
    'text': commentText,
    'createdAt': Timestamp.now(),
  });

  // 🔔 Add Notification
  if (userId != postOwnerId) {
    await FirebaseFirestore.instance.collection('notifications').add({
      "userId": postOwnerId,
      "message": "Your post got a new comment 💬",
      "postId": postId,
      "createdAt": Timestamp.now(),
      "ownerName": postOwnerName,
    });
  }
}
