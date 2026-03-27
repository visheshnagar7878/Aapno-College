import 'package:cloud_firestore/cloud_firestore.dart';

class PostModel {
  final String id;
  final String authorId;
  final String authorName;
  final String content;
  final DateTime timestamp;
  final List<String> likes; // userIds of users who liked
  final int commentsCount;

  PostModel({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.content,
    required this.timestamp,
    this.likes = const [],
    this.commentsCount = 0,
  });

  factory PostModel.fromMap(String id, Map<String, dynamic> data) {
    // ✅ Debug prints placed in correct location
    print("📌 Debug Post Data: $data");

    return PostModel(
      id: id,
      authorId: data['authorId'] ?? '',
      authorName: data['authorName'] ?? 'Anonymous',
      content: data['content'] ?? '',
      timestamp: (data['timestamp'] as Timestamp).toDate(),
      likes: List<String>.from(data['likes'] ?? []),
      commentsCount: data['commentsCount'] ?? 0,
    );
  }

  factory PostModel.fromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    // ✅ Debug Firestore snapshot
    print("📂 Debug Firestore Doc (${doc.id}): $data");

    return PostModel.fromMap(doc.id, data);
  }

  Map<String, dynamic> toMap() {
    return {
      'authorId': authorId,
      'authorName': authorName,
      'content': content,
      'timestamp': timestamp,
      'likes': likes,
      'commentsCount': commentsCount,
    };
  }
}
