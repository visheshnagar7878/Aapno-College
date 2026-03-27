import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/gestures.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:aapno_college/app_theme.dart';
import 'comment_screen.dart';
import 'package:intl/intl.dart';
import 'dart:async';
import 'package:rxdart/rxdart.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;
import 'dart:io';

class NotificationScreen extends StatefulWidget {
  final String userRole;
  
  const NotificationScreen({super.key, required this.userRole});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> with TickerProviderStateMixin {
  // ❌ REMOVED: Overlay notification variables
  // StreamSubscription<QuerySnapshot>? _postSubscription;
  // StreamSubscription<QuerySnapshot>? _newsSubscription;
  // final Set<String> _processedPostIds = <String>{};
  // final Set<String> _processedNewsIds = <String>{};
  
  late AnimationController _refreshController;
 
  @override
  void initState() {
    super.initState();
    _refreshController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    // ❌ REMOVED: _initializeNotificationListeners();
  }

  @override
  void dispose() {
    // ❌ REMOVED: _postSubscription?.cancel();
    // ❌ REMOVED: _newsSubscription?.cancel();
    _refreshController.dispose();
    super.dispose();
  }

  String _safeSubstring(String? text, int maxLength) {
    if (text == null || text.isEmpty) return '';
    return text.length <= maxLength ? text : text.substring(0, maxLength);
  }

  // ❌ REMOVED: _initializeNotificationListeners() method - No more overlay popups
  // ❌ REMOVED: _showInAppNotification() method - No more overlay popups

  Future<void> _handleNotificationTap(BuildContext context, NotificationItem notification) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Center(
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: AppTheme.lightTheme.primaryColor),
              const SizedBox(height: 16),
              Text(
                'Opening ${notification.type}...',
                style: TextStyle(color: Colors.grey[700]),
              ),
            ],
          ),
        ),
      ),
    );

    try {
      if (notification.type == 'post' && (notification.postId?.isNotEmpty ?? false)) {
        final postDoc = await FirebaseFirestore.instance
            .collection('posts')
            .doc(notification.postId)
            .get();

        Navigator.pop(context);

        if (postDoc.exists) {
          final postData = postDoc.data() as Map<String, dynamic>;
          _showModernPostDetail(context, postData, notification.postId!);
        } else {
          _showErrorDialog(context, 'Post not found', 'This post may have been deleted.');
        }
      } else if (notification.type == 'news' && (notification.postId?.isNotEmpty ?? false)) {
        final newsDoc = await FirebaseFirestore.instance
            .collection('news')
            .doc(notification.postId)
            .get();

        Navigator.pop(context);

        if (newsDoc.exists) {
          final newsData = newsDoc.data() as Map<String, dynamic>;
          _showModernNewsDetail(context, newsData, notification.postId!);
        } else {
          _showErrorDialog(context, 'News not found', 'This news may have been deleted.');
        }
      }
    } catch (e) {
      Navigator.pop(context);
      _showErrorDialog(context, 'Error', 'Unable to open ${notification.type}. Please try again.');
    }
  }

  void _showModernPostDetail(BuildContext context, Map<String, dynamic> postData, String postId) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.92,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.symmetric(vertical: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                children: [
                  Text(
                    "Post Details",
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.lightTheme.primaryColor,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            
            const Divider(height: 1),
            
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    _buildInstagramStylePost(postData, postId),
                    const SizedBox(height: 16),
                    
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: Colors.grey[50],
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: CommentScreen(
                        postId: postId,
                        userRole: widget.userRole,
                      ),
                    ),
                    
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showModernNewsDetail(BuildContext context, Map<String, dynamic> newsData, String newsId) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.92,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.symmetric(vertical: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                children: [
                  Text(
                    "📰 News Details",
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.lightTheme.primaryColor,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            
            const Divider(height: 1),
            
            Expanded(
              child: SingleChildScrollView(
                child: _buildGoogleNewsCard(newsData, newsId),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInstagramStylePost(Map<String, dynamic> postData, String postId) {
    final currentUser = FirebaseAuth.instance.currentUser;
    final authorId = postData['authorId'] ?? '';
    final postAuthorName = postData['authorName'] ?? "Anonymous";
    final postAuthorRole = postData['role'] ?? 'student';

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('posts')
          .doc(postId)
          .collection('votes')
          .snapshots(),
      builder: (context, votesSnapshot) {
        int upvotes = 0;
        int downvotes = 0;
        String? userVote;

        if (votesSnapshot.hasData && currentUser != null) {
          for (var doc in votesSnapshot.data!.docs) {
            final voteData = doc.data() as Map<String, dynamic>;
            if (voteData['type'] == 'upvote') {
              upvotes++;
            } else if (voteData['type'] == 'downvote') {
              downvotes++;
            }
            
            if (doc.id == currentUser.uid) {
              userVote = voteData['type'];
            }
          }
        }

        final netVotes = upvotes - downvotes;

        return FutureBuilder<DocumentSnapshot>(
          future: FirebaseFirestore.instance
              .collection('users')
              .doc(authorId)
              .get(),
          builder: (context, userSnapshot) {
            String authorName = postAuthorName;
            String? profileImageUrl;

            if (userSnapshot.hasData && userSnapshot.data!.exists) {
              final userData = userSnapshot.data!.data() as Map<String, dynamic>;
              authorName = userData['name'] ?? postAuthorName;
              profileImageUrl = userData['profilePicture'];
            }

            return Container(
              margin: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 20,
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
                                    fontSize: 16,
                                  ),
                                )
                              : null,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    authorName,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                      color: Colors.black87,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: _getRoleColor(postAuthorRole),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      postAuthorRole.toUpperCase(),
                                      style: const TextStyle(
                                        fontSize: 9,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                _formatTimestamp(postData['timestamp']),
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: _buildPostContent(postData['content'] ?? ""),
                  ),

                  _buildMediaDisplay(postData),

                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: _buildActionButtons(postId, upvotes, downvotes, userVote, currentUser, netVotes),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildGoogleNewsCard(Map<String, dynamic> news, String newsId) {
    final newsAuthorName = news['authorName'] ?? 'Authority';
    final createdAt = news['createdAt'];
    final category = news['category'] ?? 'General';
    final isImportant = news['isImportant'] ?? false;

    String timeAgo = 'Recently';
    if (createdAt != null) {
      final date = (createdAt as Timestamp).toDate();
      final now = DateTime.now();
      final diff = now.difference(date);
      
      if (diff.inMinutes < 1) {
        timeAgo = 'Just now';
      } else if (diff.inMinutes < 60) {
        timeAgo = '${diff.inMinutes}m ago';
      } else if (diff.inHours < 24) {
        timeAgo = '${diff.inHours}h ago';
      } else if (diff.inDays < 7) {
        timeAgo = '${diff.inDays}d ago';
      } else {
        timeAgo = DateFormat('MMM dd').format(date);
      }
    }

    return Container(
      margin: const EdgeInsets.all(16),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        elevation: 2,
        shadowColor: Colors.black.withOpacity(0.1),
        child: Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: _getCategoryColor(category).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      category.toUpperCase(),
                      style: TextStyle(
                        color: _getCategoryColor(category),
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  if (isImportant) ...[ 
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text(
                        'URGENT',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 8,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                  const Spacer(),
                  Text(
                    timeAgo,
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 12),
              
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          news["title"] ?? "",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey[900],
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          news["content"] ?? "",
                          style: TextStyle(
                            fontSize: 15,
                            color: Colors.grey[700],
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  
                  if (news['imageUrl'] != null && news['imageUrl'].toString().isNotEmpty) ...[
                    const SizedBox(width: 12),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: AspectRatio(
                          aspectRatio: 1.2,
                          child: Image.network(
                            news['imageUrl'],
                            fit: BoxFit.cover,
                            loadingBuilder: (context, child, loadingProgress) {
                              if (loadingProgress == null) return child;
                              return Container(
                                color: Colors.grey[100],
                                child: Center(
                                  child: CircularProgressIndicator(
                                    color: AppTheme.lightTheme.primaryColor,
                                    strokeWidth: 2,
                                  ),
                                ),
                              );
                            },
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                color: Colors.grey[200],
                                child: Icon(
                                  Icons.broken_image,
                                  color: Colors.grey[400],
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ] else if (news['pdfUrl'] != null) ...[
                    const SizedBox(width: 12),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => _openPDF(news['pdfUrl'], news['pdfName'] ?? 'Document'),
                        child: Container(
                          height: 80,
                          decoration: BoxDecoration(
                            color: Colors.red[50],
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.red[200]!),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.picture_as_pdf,
                                color: Colors.red[600],
                                size: 24,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'PDF',
                                style: TextStyle(
                                  color: Colors.red[600],
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              
              const SizedBox(height: 16),
              
              Row(
                children: [
                  CircleAvatar(
                    radius: 10,
                    backgroundColor: Colors.blue[100],
                    child: Icon(
                      Icons.verified,
                      color: Colors.blue[600],
                      size: 12,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    newsAuthorName,
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.more_horiz,
                    color: Colors.grey[400],
                    size: 16,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionButtons(String postId, int upvotes, int downvotes, String? userVote, User? currentUser, int netVotes) {
    final String currentUserRole = widget.userRole;
    
    if (currentUserRole == "student" || currentUserRole == "authority") {
      return Row(
        children: [
          _buildActionButton(
            icon: Icons.keyboard_arrow_up,
            count: upvotes,
            isActive: userVote == 'upvote',
            color: Colors.orange,
            onTap: currentUser != null 
                ? () => _toggleVote(postId, 'upvote', userVote, currentUser)
                : null,
          ),
          const SizedBox(width: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: netVotes > 0 ? Colors.green[50] : 
                     netVotes < 0 ? Colors.red[50] : Colors.grey[100],
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              netVotes > 0 ? "+$netVotes" : "$netVotes",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: netVotes > 0 ? Colors.green[700] : 
                       netVotes < 0 ? Colors.red[700] : Colors.grey[700],
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(width: 16),
          if (currentUserRole != "student")
            _buildActionButton(
              icon: Icons.keyboard_arrow_down,
              count: downvotes,
              isActive: userVote == 'downvote',
              color: Colors.blue,
              onTap: currentUser != null 
                  ? () => _toggleVote(postId, 'downvote', userVote, currentUser)
                  : null,
            ),
          const Spacer(),
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('posts')
                .doc(postId)
                .collection('comments')
                .snapshots(),
            builder: (context, cmtSnapshot) {
              final cmtCount = cmtSnapshot.data?.docs.length ?? 0;
              return _buildActionButton(
                icon: Icons.chat_bubble_outline,
                count: cmtCount,
                isActive: false,
                color: Colors.grey[600]!,
                onTap: () {},
              );
            },
          ),
        ],
      );
    } else {
      return Row(
        children: [
          _buildStatDisplay(Icons.keyboard_arrow_up, upvotes, Colors.orange),
          const SizedBox(width: 16),
          _buildStatDisplay(Icons.emoji_events, netVotes, Colors.green),
          if (currentUserRole == "moderator") ...[ 
            const SizedBox(width: 16),
            _buildStatDisplay(Icons.keyboard_arrow_down, downvotes, Colors.blue),
          ],
          const Spacer(),
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('posts')
                .doc(postId)
                .collection('comments')
                .snapshots(),
            builder: (context, cmtSnapshot) {
              final cmtCount = cmtSnapshot.data?.docs.length ?? 0;
              return _buildStatDisplay(Icons.chat_bubble_outline, cmtCount, Colors.grey[600]!);
            },
          ),
        ],
      );
    }
  }

  Widget _buildActionButton({
    required IconData icon,
    required int count,
    required bool isActive,
    required Color color,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? color.withOpacity(0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: isActive ? color : Colors.grey[600],
              size: 18,
            ),
            const SizedBox(width: 4),
            Text(
              "$count",
              style: TextStyle(
                color: isActive ? color : Colors.grey[600],
                fontWeight: FontWeight.w500,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatDisplay(IconData icon, int count, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 16),
        const SizedBox(width: 4),
        Text(
          "$count",
          style: TextStyle(
            color: color,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildMediaDisplay(Map<String, dynamic> postData) {
    final imageUrl = postData['imageUrl'];
    final pdfUrl = postData['pdfUrl'];
    final pdfName = postData['pdfName'];
    final fileSize = postData['fileSize'];

    if (imageUrl != null && imageUrl.toString().isNotEmpty) {
      return _buildImageDisplay(imageUrl);
    } else if (pdfUrl != null && pdfUrl.toString().isNotEmpty) {
      return _buildPDFDisplay(pdfUrl, pdfName, fileSize);
    }
    return const SizedBox.shrink();
  }

  Widget _buildImageDisplay(String imageUrl) {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      child: ClipRRect(
        borderRadius: const BorderRadius.all(Radius.circular(8)),
        child: GestureDetector(
          onTap: () => _showFullScreenImage(context, imageUrl),
          child: Image.network(
            imageUrl,
            width: double.infinity,
            height: 300,
            fit: BoxFit.cover,
            loadingBuilder: (context, child, loadingProgress) {
              if (loadingProgress == null) return child;
              return Container(
                height: 300,
                color: Colors.grey[100],
                child: Center(
                  child: CircularProgressIndicator(
                    color: AppTheme.lightTheme.primaryColor,
                  ),
                ),
              );
            },
            errorBuilder: (context, error, stackTrace) {
              return Container(
                height: 300,
                color: Colors.grey[100],
                child: const Center(
                  child: Icon(Icons.broken_image, size: 48),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildPDFDisplay(String pdfUrl, String? pdfName, String? fileSize) {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.red[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.red[200]!),
      ),
      child: GestureDetector(
        onTap: () => _openPDFViewer(pdfUrl, pdfName ?? 'Document'),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red[100],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.picture_as_pdf,
                color: Colors.red[600],
                size: 32,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    pdfName ?? 'PDF Document',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Colors.black87,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.file_present,
                        size: 14,
                        color: Colors.grey[600],
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'PDF Document${fileSize != null ? ' • $fileSize' : ''}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        Icons.visibility,
                        size: 14,
                        color: Colors.blue[600],
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Tap to view PDF',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.blue[600],
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios,
              color: Colors.grey[400],
              size: 16,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPostContent(String content) {
    final RegExp urlRegExp = RegExp(r'https?://[^\s]+', caseSensitive: false);
    final matches = urlRegExp.allMatches(content);
    
    if (matches.isEmpty) {
      return Text(
        content,
        style: const TextStyle(
          fontSize: 15,
          color: Colors.black87,
          height: 1.4,
        ),
      );
    }

    List<TextSpan> spans = [];
    int lastIndex = 0;

    for (final match in matches) {
      if (match.start > lastIndex) {
        spans.add(TextSpan(
          text: content.substring(lastIndex, match.start),
          style: const TextStyle(color: Colors.black87),
        ));
      }

      spans.add(TextSpan(
        text: match.group(0),
        style: TextStyle(
          color: AppTheme.lightTheme.primaryColor,
          decoration: TextDecoration.underline,
          fontWeight: FontWeight.w500,
        ),
        recognizer: TapGestureRecognizer()
          ..onTap = () => _launchURL(match.group(0)!),
      ));

      lastIndex = match.end;
    }

    if (lastIndex < content.length) {
      spans.add(TextSpan(
        text: content.substring(lastIndex),
        style: const TextStyle(color: Colors.black87),
      ));
    }

    return RichText(
      text: TextSpan(
        children: spans,
        style: const TextStyle(
          fontSize: 15,
          height: 1.4,
        ),
      ),
    );
  }

  Future<void> _launchURL(String url) async {
    try {
      final Uri uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      debugPrint('Error launching URL: $e');
    }
  }

  void _showFullScreenImage(BuildContext context, String imageUrl) {
    Navigator.of(context).push(
      PageRouteBuilder(
        opaque: false,
        barrierColor: Colors.black87,
        pageBuilder: (context, animation, secondaryAnimation) {
          return FadeTransition(
            opacity: animation,
            child: Scaffold(
              backgroundColor: Colors.transparent,
              body: GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Center(
                  child: InteractiveViewer(
                    child: Image.network(
                      imageUrl,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
              appBar: AppBar(
                backgroundColor: Colors.transparent,
                elevation: 0,
                iconTheme: const IconThemeData(color: Colors.white),
                actions: [
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _openPDFViewer(String pdfUrl, String pdfName) async {
    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: CircularProgressIndicator(),
        ),
      );

      final file = await _downloadPDF(pdfUrl, pdfName);
      
      if (mounted) Navigator.of(context).pop();

      if (file != null) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => PDFViewerScreen(
              filePath: file.path,
              title: pdfName,
            ),
          ),
        );
      } else {
        _showSnackBar('Failed to load PDF', Colors.red);
      }
    } catch (e) {
      if (mounted) Navigator.of(context).pop();
      _showSnackBar('Error opening PDF: $e', Colors.red);
    }
  }

  Future<void> _openPDF(String pdfUrl, String fileName) async {
    try {
      final Uri uri = Uri.parse(pdfUrl);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        _showSnackBar("Cannot open PDF", Colors.red);
      }
    } catch (e) {
      _showSnackBar("Error opening PDF: $e", Colors.red);
    }
  }

  Future<File?> _downloadPDF(String url, String filename) async {
    try {
      final response = await http.get(Uri.parse(url));
      final bytes = response.bodyBytes;
      
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/$filename.pdf');
      
      await file.writeAsBytes(bytes, flush: true);
      return file;
    } catch (e) {
      debugPrint('Error downloading PDF: $e');
      return null;
    }
  }

  Future<void> _toggleVote(String postId, String voteType, String? currentVote, User currentUser) async {
    try {
      final votesRef = FirebaseFirestore.instance
          .collection('posts')
          .doc(postId)
          .collection('votes')
          .doc(currentUser.uid);

      final postRef = FirebaseFirestore.instance.collection('posts').doc(postId);

      if (currentVote == voteType) {
        await votesRef.delete();
        await postRef.update({
          '${voteType}s': FieldValue.increment(-1),
          'totalVotes': FieldValue.increment(-1),
          'netVotes': FieldValue.increment(voteType == 'upvote' ? -1 : 1),
        });
      } else {
        await votesRef.set({
          'userId': currentUser.uid,
          'type': voteType,
          'timestamp': FieldValue.serverTimestamp(),
        });

        Map<String, dynamic> updates = {};
        
        if (currentVote != null) {
          updates['${currentVote}s'] = FieldValue.increment(-1);
          updates['${voteType}s'] = FieldValue.increment(1);
          updates['netVotes'] = FieldValue.increment(
            voteType == 'upvote' ? (currentVote == 'downvote' ? 2 : 1) : (currentVote == 'upvote' ? -2 : -1)
          );
        } else {
          updates['${voteType}s'] = FieldValue.increment(1);
          updates['totalVotes'] = FieldValue.increment(1);
          updates['netVotes'] = FieldValue.increment(voteType == 'upvote' ? 1 : -1);
        }

        await postRef.update(updates);
      }
      
      HapticFeedback.lightImpact();
    } catch (e) {
      debugPrint('Error toggling vote: $e');
    }
  }

  Color _getRoleColor(String role) {
    switch (role.toLowerCase()) {
      case 'authority':
        return Colors.red;
      case 'moderator':
        return Colors.purple;
      default:
        return Colors.blue;
    }
  }

  Color _getCategoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'academic':
        return Colors.indigo[600]!;
      case 'events':
        return Colors.purple[600]!;
      case 'sports':
        return Colors.orange[600]!;
      case 'technology':
        return Colors.green[600]!;
      case 'announcement':
        return Colors.red[600]!;
      default:
        return Colors.blue[600]!;
    }
  }

  void _showErrorDialog(BuildContext context, String title, String message) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.error_outline, color: Colors.red[400]),
            const SizedBox(width: 8),
            Text(title),
          ],
        ),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'OK',
              style: TextStyle(color: AppTheme.lightTheme.primaryColor),
            ),
          ),
        ],
      ),
    );
  }

  void _showSnackBar(String message, Color backgroundColor) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: backgroundColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  IconData _getNotificationIcon(String type) {
    switch (type) {
      case 'post':
        return Icons.article_outlined;
      case 'comment':
        return Icons.chat_bubble_outline;
      case 'news':
        return Icons.campaign_outlined;
      case 'like':
        return Icons.favorite_outline;
      case 'system':
        return Icons.info_outline;
      default:
        return Icons.notifications_outlined;
    }
  }

  Color _getNotificationColor(String type) {
    switch (type) {
      case 'post':
        return const Color(0xFF2196F3);
      case 'comment':
        return const Color(0xFF4CAF50);
      case 'news':
        return const Color(0xFFFF9800);
      case 'like':
        return const Color(0xFFE91E63);
      case 'system':
        return const Color(0xFF9C27B0);
      default:
        return const Color(0xFF607D8B);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;
    
    if (currentUser == null) {
      return Scaffold(
        backgroundColor: AppTheme.lightTheme.scaffoldBackgroundColor,
        appBar: AppBar(
          backgroundColor: AppTheme.lightTheme.appBarTheme.backgroundColor,
          title: const Text("Notifications"),
          centerTitle: true,
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.login, size: 64, color: Colors.grey[400]),
              const SizedBox(height: 16),
              const Text("Please sign in to view notifications"),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Row(
          children: [
            Text(
              "🔔 Notifications",
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppTheme.lightTheme.primaryColor,
              ),
            ),
            const SizedBox(width: 8),
            StreamBuilder<List<NotificationItem>>(
              stream: _getCombinedNotificationsStream(),
              builder: (context, snapshot) {
                final count = snapshot.data?.length ?? 0;
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.red[100],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '$count',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: Colors.red[800],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
        centerTitle: false,
        actions: [
          IconButton(
            onPressed: () {
              _refreshController.forward(from: 0);
              setState(() {});
              HapticFeedback.lightImpact();
            },
            icon: RotationTransition(
              turns: _refreshController,
              child: Icon(
                Icons.refresh_rounded,
                color: AppTheme.lightTheme.primaryColor,
              ),
            ),
          ),
        ],
      ),
      body: StreamBuilder<List<NotificationItem>>(
        stream: _getCombinedNotificationsStream(),
        builder: (ctx, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(
                    color: AppTheme.lightTheme.primaryColor,
                    strokeWidth: 3,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    "Loading your notifications...",
                    style: AppTheme.lightTheme.textTheme.bodyLarge?.copyWith(
                      color: Colors.grey[600],
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.red[50],
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(Icons.error_outline, size: 48, color: Colors.red[400]),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Error loading notifications',
                    style: TextStyle(color: Colors.red[400], fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text('${snapshot.error}', style: TextStyle(color: Colors.grey[600])),
                ],
              ),
            );
          }

          final notifications = snapshot.data ?? [];
          
          if (notifications.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(32),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.blue[50]!, Colors.purple[50]!],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(100),
                    ),
                    child: Icon(Icons.notifications_none_rounded, size: 64, color: Colors.grey[400]),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    "No new notifications",
                    style: TextStyle(
                      fontSize: 20,
                      color: Colors.grey[700], 
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "We'll notify you when something new arrives",
                    style: TextStyle(fontSize: 15, color: Colors.grey[500]),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () async {
              _refreshController.forward(from: 0);
              setState(() {});
              await Future.delayed(const Duration(milliseconds: 500));
              HapticFeedback.mediumImpact();
            },
            color: AppTheme.lightTheme.primaryColor,
            backgroundColor: Colors.white,
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 12),
              itemCount: notifications.length,
              itemBuilder: (ctx, index) {
                return _buildNotificationItem(notifications[index], index);
              },
            ),
          );
        },
      ),
    );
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

  Widget _buildNotificationItem(NotificationItem notification, int index) {
    return AnimatedContainer(
      duration: Duration(milliseconds: 300 + (index * 100)),
      curve: Curves.easeOutQuart,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Card(
        elevation: 4,
        shadowColor: _getNotificationColor(notification.type).withOpacity(0.2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: _getNotificationColor(notification.type).withOpacity(0.3),
            width: 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _handleNotificationTap(context, notification),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: LinearGradient(
                colors: [
                  Colors.white,
                  _getNotificationColor(notification.type).withOpacity(0.02),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Row(
              children: [
                Hero(
                  tag: 'notification_${notification.id}',
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          _getNotificationColor(notification.type),
                          _getNotificationColor(notification.type).withOpacity(0.8),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: _getNotificationColor(notification.type).withOpacity(0.3),
                          blurRadius: 12,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Icon(
                      _getNotificationIcon(notification.type),
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              notification.title,
                              style: AppTheme.lightTheme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                                fontSize: 17,
                                color: Colors.black87,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: _getNotificationColor(notification.type),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text(
                              'NEW',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        notification.message,
                        style: AppTheme.lightTheme.textTheme.bodyLarge?.copyWith(
                          color: Colors.grey[700],
                          height: 1.4,
                          fontSize: 15,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.access_time,
                                size: 14,
                                color: Colors.grey[500],
                              ),
                              const SizedBox(width: 4),
                              Text(
                                _formatTimestamp(notification.timestamp),
                                style: AppTheme.lightTheme.textTheme.bodySmall?.copyWith(
                                  color: Colors.grey[600],
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppTheme.lightTheme.primaryColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: AppTheme.lightTheme.primaryColor.withOpacity(0.3),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  "View ${notification.type}",
                                  style: TextStyle(
                                    color: AppTheme.lightTheme.primaryColor,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  Icons.arrow_forward_ios,
                                  size: 10,
                                  color: AppTheme.lightTheme.primaryColor,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Stream<List<NotificationItem>> _getCombinedNotificationsStream() {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return const Stream.empty();

    final postStream = FirebaseFirestore.instance
        .collection('posts')
        .orderBy('timestamp', descending: true)
        .limit(20)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .where((doc) {
            final data = doc.data();
            final authorId = data['authorId'] as String?;
            return authorId != null && (authorId != currentUser.uid);
          })
          .map((doc) {
            final data = doc.data();
            return NotificationItem(
              id: doc.id,
              title: '📱 New Campus Post',
              message: '${data['authorName'] ?? 'Someone'} shared: ${_safeSubstring(data['content']?.toString(), 70)}...',
              timestamp: data['timestamp'] as Timestamp?,
              type: 'post',
              postId: doc.id,
              authorName: data['authorName'] as String?,
            );
          })
          .toList();
    });

    final newsStream = FirebaseFirestore.instance
        .collection('news')
        .orderBy('createdAt', descending: true)
        .limit(15)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return NotificationItem(
          id: doc.id,
          title: data['isImportant'] == true ? '🚨 Important News' : '📰 College News',
          message: _safeSubstring(data['title']?.toString(), 80) ?? 'New announcement published',
          timestamp: data['createdAt'] as Timestamp?,
          type: 'news',
          postId: doc.id,
        );
      }).toList();
    });

    return Rx.combineLatest2<List<NotificationItem>, List<NotificationItem>, List<NotificationItem>>(
      postStream,
      newsStream,
      (posts, news) {
        final combined = [...posts, ...news];
        combined.sort((a, b) => (b.timestamp?.toDate() ?? DateTime(0)).compareTo(a.timestamp?.toDate() ?? DateTime(0)));
        return combined;
      },
    );
  }
}

class PDFViewerScreen extends StatefulWidget {
  final String filePath;
  final String title;

  const PDFViewerScreen({
    super.key,
    required this.filePath,
    required this.title,
  });

  @override
  State<PDFViewerScreen> createState() => _PDFViewerScreenState();
}

class _PDFViewerScreenState extends State<PDFViewerScreen> {
  int? pages = 0;
  int? currentPage = 0;
  bool isReady = false;
  String errorMessage = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Text(
          widget.title,
          style: const TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.black87),
        actions: [
          if (isReady) ...[
            Container(
              margin: const EdgeInsets.all(8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.blue[100],
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${currentPage! + 1}/${pages!}',
                style: TextStyle(
                  color: Colors.blue[800],
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ],
      ),
      body: Stack(
        children: [
          PDFView(
            filePath: widget.filePath,
            enableSwipe: true,
            swipeHorizontal: true,
            autoSpacing: false,
            pageFling: false,
            onRender: (pages) {
              setState(() {
                this.pages = pages;
                isReady = true;
              });
            },
            onError: (error) {
              setState(() {
                errorMessage = error.toString();
              });
            },
            onPageError: (page, error) {
              setState(() {
                errorMessage = '$page: ${error.toString()}';
              });
            },
            onPageChanged: (int? page, int? total) {
              setState(() {
                currentPage = page;
              });
            },
          ),
          if (errorMessage.isNotEmpty)
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.error_outline,
                    size: 64,
                    color: Colors.red[400],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Error loading PDF',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.red[400],
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    errorMessage,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
          if (!isReady && errorMessage.isEmpty)
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(
                    color: AppTheme.lightTheme.primaryColor,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Loading PDF...',
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class NotificationItem {
  final String id;
  final String title;
  final String message;
  final Timestamp? timestamp;
  final String type;
  final String? postId;
  final String? authorName;

  NotificationItem({
    required this.id,
    required this.title,
    required this.message,
    required this.timestamp,
    required this.type,
    this.postId,
    this.authorName,
  });
}
