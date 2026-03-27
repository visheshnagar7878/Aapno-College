import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/gestures.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:aapno_college/app_theme.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:async';

class CommentScreen extends StatefulWidget {
  final String postId;
  final String userRole;
  final bool canComment;

  const CommentScreen({
    super.key, 
    required this.postId, 
    required this.userRole,
    this.canComment = true,
  });

  @override
  State<CommentScreen> createState() => _CommentScreenState();
}

class _CommentScreenState extends State<CommentScreen> 
    with TickerProviderStateMixin {
  final TextEditingController _commentCtrl = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();
  
  bool _isPosting = false;
  Timer? _debouncer;
  bool _canSend = false;
  String? _currentUserName;
  String? _currentUserProfilePic;
  bool _isExpanded = false;
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  
  // Comment interaction states
  final Map<String, bool> _likedComments = {};
  final Map<String, int> _commentLikes = {};

  @override
  void initState() {
    super.initState();
    _commentCtrl.addListener(_onTextChanged);
    _focusNode.addListener(_onFocusChanged);
    _canSend = _commentCtrl.text.trim().isNotEmpty;
    _fetchCurrentUserInfo();
    
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 1.05,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void dispose() {
    _debouncer?.cancel();
    _commentCtrl.removeListener(_onTextChanged);
    _commentCtrl.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    _animationController.dispose();
    super.dispose();
  }

  void _onFocusChanged() {
    setState(() {
      _isExpanded = _focusNode.hasFocus;
    });
  }

  Future<void> _fetchCurrentUserInfo() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      
      if (userDoc.exists && mounted) {
        final userData = userDoc.data() as Map<String, dynamic>;
        setState(() {
          _currentUserName = userData['name'] ?? user.displayName ?? "Anonymous";
          _currentUserProfilePic = userData['profilePicture'];
        });
      }
    } catch (e) {
      debugPrint('Error fetching user info: $e');
    }
  }

  bool get _canCommentDetermined {
    return widget.canComment && (widget.userRole == 'student' || widget.userRole == 'authority');
  }

  Future<void> _addComment() async {
    if (!_canCommentDetermined) {
      _showSnackBar('You do not have permission to comment', Colors.red);
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    final content = _commentCtrl.text.trim();
    
    if (user == null || content.isEmpty) return;

    setState(() => _isPosting = true);
    
    _animationController.forward().then((_) {
      _animationController.reverse();
    });

    try {
      String authorName = _currentUserName ?? "Anonymous";
      if (_currentUserName == null) {
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();
        
        if (userDoc.exists) {
          final userData = userDoc.data() as Map<String, dynamic>;
          authorName = userData['name'] ?? user.displayName ?? "Anonymous";
        }
      }

      final commentData = {
        "content": content,
        "authorId": user.uid,
        "authorName": authorName,
        "timestamp": FieldValue.serverTimestamp(),
        "createdAt": FieldValue.serverTimestamp(),
        "created": DateTime.now().millisecondsSinceEpoch,
        "likesCount": 0,
        "isEdited": false,
        "wordCount": content.split(' ').length,
      };

      final batch = FirebaseFirestore.instance.batch();
      
      final commentRef = FirebaseFirestore.instance
          .collection("posts")
          .doc(widget.postId)
          .collection("comments")
          .doc();
      
      batch.set(commentRef, commentData);

      final postRef = FirebaseFirestore.instance
          .collection('posts')
          .doc(widget.postId);
      
      batch.update(postRef, {
        'commentsCount': FieldValue.increment(1),
        'lastActivityAt': FieldValue.serverTimestamp(),
      });

      await batch.commit();

      HapticFeedback.mediumImpact();
      _showSuccessAnimation();
      
      _commentCtrl.clear();
      _focusNode.unfocus();
      
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOut,
        );
      }
      
    } catch (e) {
      debugPrint('Error posting comment: $e');
      HapticFeedback.heavyImpact();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(
                  child: Text("Failed to post comment: ${e.toString()}"),
                ),
              ],
            ),
            backgroundColor: Colors.red[600],
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            action: SnackBarAction(
              label: "RETRY",
              textColor: Colors.white,
              onPressed: () => _addComment(),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isPosting = false);
    }
  }

  void _showSuccessAnimation() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Icon(Icons.check_circle, color: Colors.white),
            SizedBox(width: 12),
            Text("Comment posted successfully!"),
          ],
        ),
        backgroundColor: Colors.green[600],
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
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
      ),
    );
  }

  Future<void> _toggleCommentLike(String commentId, bool isLiked) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      HapticFeedback.lightImpact();
      
      final likeRef = FirebaseFirestore.instance
          .collection('posts')
          .doc(widget.postId)
          .collection('comments')
          .doc(commentId)
          .collection('likes')
          .doc(user.uid);

      final commentRef = FirebaseFirestore.instance
          .collection('posts')
          .doc(widget.postId)
          .collection('comments')
          .doc(commentId);

      if (isLiked) {
        await likeRef.delete();
        await commentRef.update({'likesCount': FieldValue.increment(-1)});
        setState(() {
          _likedComments[commentId] = false;
          _commentLikes[commentId] = (_commentLikes[commentId] ?? 0) - 1;
        });
      } else {
        await likeRef.set({
          'userId': user.uid,
          'timestamp': FieldValue.serverTimestamp(),
        });
        await commentRef.update({'likesCount': FieldValue.increment(1)});
        setState(() {
          _likedComments[commentId] = true;
          _commentLikes[commentId] = (_commentLikes[commentId] ?? 0) + 1;
        });
      }
    } catch (e) {
      debugPrint('Error toggling comment like: $e');
    }
  }

  Widget _buildCommentContent(String content) {
    final RegExp urlRegExp = RegExp(r'https?://[^\s]+', caseSensitive: false);
    final RegExp mentionRegExp = RegExp(r'@\w+', caseSensitive: false);
    final RegExp hashtagRegExp = RegExp(r'#\w+', caseSensitive: false);
    
    final allMatches = <Match>[];
    allMatches.addAll(urlRegExp.allMatches(content));
    allMatches.addAll(mentionRegExp.allMatches(content));
    allMatches.addAll(hashtagRegExp.allMatches(content));
    
    if (allMatches.isEmpty) {
      return Text(
        content,
        style: const TextStyle(
          fontSize: 15,
          height: 1.5,
          color: Colors.black87,
        ),
        softWrap: true,
      );
    }

    allMatches.sort((a, b) => a.start.compareTo(b.start));
    
    List<TextSpan> spans = [];
    int lastIndex = 0;

    for (final match in allMatches) {
      if (match.start > lastIndex) {
        spans.add(TextSpan(
          text: content.substring(lastIndex, match.start),
          style: const TextStyle(color: Colors.black87),
        ));
      }

      final matchText = match.group(0)!;
      Color linkColor = AppTheme.lightTheme.primaryColor;
      VoidCallback? onTap;

      if (urlRegExp.hasMatch(matchText)) {
        onTap = () => _launchURL(matchText);
      } else if (mentionRegExp.hasMatch(matchText)) {
        linkColor = Colors.blue[600]!;
        onTap = () => _handleMention(matchText);
      } else if (hashtagRegExp.hasMatch(matchText)) {
        linkColor = Colors.purple[600]!;
        onTap = () => _handleHashtag(matchText);
      }

      spans.add(TextSpan(
        text: matchText,
        style: TextStyle(
          color: linkColor,
          decoration: TextDecoration.underline,
          fontWeight: FontWeight.w600,
        ),
        recognizer: TapGestureRecognizer()..onTap = onTap,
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
        style: const TextStyle(fontSize: 15, height: 1.5),
      ),
      softWrap: true,
    );
  }

  void _handleMention(String mention) {
    debugPrint('Mention tapped: $mention');
  }

  void _handleHashtag(String hashtag) {
    debugPrint('Hashtag tapped: $hashtag');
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

  void _onTextChanged() {
    _debouncer?.cancel();
    _debouncer = Timer(const Duration(milliseconds: 300), () {
      if (mounted) {
        final canSend = _commentCtrl.text.trim().isNotEmpty && !_isPosting;
        if (_canSend != canSend) {
          setState(() {
            _canSend = canSend;
          });
        }
      }
    });
  }

  String _formatTimestamp(dynamic timestamp) {
    if (timestamp == null) return 'Just now';
    
    DateTime date;
    if (timestamp is Timestamp) {
      date = timestamp.toDate();
    } else if (timestamp is int) {
      date = DateTime.fromMillisecondsSinceEpoch(timestamp);
    } else {
      return 'Just now';
    }
    
    final now = DateTime.now();
    final diff = now.difference(date);
    
    if (diff.inSeconds < 30) return 'Just now';
    if (diff.inMinutes < 1) return '${diff.inSeconds}s';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) return '${diff.inHours}h';
    if (diff.inDays < 7) return '${diff.inDays}d';
    
    return DateFormat('MMM dd').format(date);
  }

  Widget _buildCommentItem(DocumentSnapshot commentDoc) {
    final comment = commentDoc.data() as Map<String, dynamic>;
    final authorId = comment['authorId'] ?? '';
    final commentAuthorName = comment['authorName'] ?? 'Anonymous';
    final content = comment['content'] ?? '';
    final commentId = commentDoc.id;
    final likesCount = comment['likesCount'] ?? 0;
    
    dynamic timestamp = comment['createdAt'] ?? comment['timestamp'] ?? comment['created'];
    final formattedTime = _formatTimestamp(timestamp);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        elevation: 2,
        shadowColor: Colors.black.withOpacity(0.05),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            // Handle comment tap
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FutureBuilder<DocumentSnapshot>(
                  future: FirebaseFirestore.instance
                      .collection('users')
                      .doc(authorId)
                      .get(),
                  builder: (context, userSnapshot) {
                    String displayName = commentAuthorName;
                    String? profileImageUrl;
                    String? userRole;

                    if (userSnapshot.hasData && userSnapshot.data!.exists) {
                      final userData = userSnapshot.data!.data() as Map<String, dynamic>;
                      displayName = userData['name'] ?? commentAuthorName;
                      profileImageUrl = userData['profilePicture'];
                      userRole = userData['role'];
                    }

                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Stack(
                          children: [
                            CircleAvatar(
                              radius: 20,
                              backgroundColor: AppTheme.lightTheme.primaryColor,
                              backgroundImage: profileImageUrl != null && profileImageUrl.isNotEmpty
                                  ? NetworkImage(profileImageUrl)
                                  : null,
                              child: profileImageUrl == null || profileImageUrl.isEmpty
                                  ? Text(
                                      displayName.isNotEmpty ? displayName[0].toUpperCase() : "A",
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                      ),
                                    )
                                  : null,
                            ),
                            if (userSnapshot.hasData)
                              Positioned(
                                right: 0,
                                bottom: 0,
                                child: Container(
                                  width: 12,
                                  height: 12,
                                  decoration: BoxDecoration(
                                    color: Colors.green,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Colors.white, width: 2),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      displayName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                        color: Colors.black87,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 1,
                                    ),
                                  ),
                                  if (userRole != null) ...[
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: _getRoleColor(userRole),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        userRole.toUpperCase(),
                                        style: const TextStyle(
                                          fontSize: 8,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      formattedTime,
                                      style: TextStyle(
                                        color: Colors.grey[600],
                                        fontSize: 12,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (comment['isEdited'] == true) ...[
                                    Text(
                                      ' • edited',
                                      style: TextStyle(
                                        color: Colors.grey[500],
                                        fontSize: 11,
                                        fontStyle: FontStyle.italic,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                        PopupMenuButton<String>(
                          icon: Icon(Icons.more_vert, color: Colors.grey[400], size: 18),
                          onSelected: (value) {
                            if (value == 'report') {
                              _reportComment(commentId);
                            }
                          },
                          itemBuilder: (context) => [
                            const PopupMenuItem(
                              value: 'report',
                              child: Row(
                                children: [
                                  Icon(Icons.flag, size: 16),
                                  SizedBox(width: 8),
                                  Text('Report'),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    );
                  },
                ),
                
                const SizedBox(height: 12),
                
                _buildCommentContent(content),
                
                const SizedBox(height: 16),
                
                if (_canCommentDetermined)
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('posts')
                        .doc(widget.postId)
                        .collection('comments')
                        .doc(commentId)
                        .collection('likes')
                        .snapshots(),
                    builder: (context, likesSnapshot) {
                      final actualLikesCount = likesSnapshot.data?.docs.length ?? likesCount;
                      final isLiked = likesSnapshot.hasData && 
                          likesSnapshot.data!.docs.any((doc) => 
                              doc.id == FirebaseAuth.instance.currentUser?.uid);

                      return SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            GestureDetector(
                              onTap: () => _toggleCommentLike(commentId, isLiked),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: isLiked ? Colors.red[50] : Colors.grey[100],
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: isLiked ? Colors.red[200]! : Colors.grey[300]!,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      isLiked ? Icons.favorite : Icons.favorite_border,
                                      size: 14,
                                      color: isLiked ? Colors.red[600] : Colors.grey[600],
                                    ),
                                    if (actualLikesCount > 0) ...[
                                      const SizedBox(width: 4),
                                      Text(
                                        '$actualLikesCount',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: isLiked ? Colors.red[600] : Colors.grey[600],
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            GestureDetector(
                              onTap: () => _replyToComment(displayName: commentAuthorName),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.grey[100],
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.reply,
                                      size: 14,
                                      color: Colors.grey[600],
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      'Reply',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _reportComment(String commentId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Report Comment'),
        content: const Text('Are you sure you want to report this comment?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Comment reported')),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Report'),
          ),
        ],
      ),
    );
  }

  void _replyToComment({required String displayName}) {
    if (!_canCommentDetermined) return;
    
    _commentCtrl.text = '@$displayName ';
    _commentCtrl.selection = TextSelection.fromPosition(
      TextPosition(offset: _commentCtrl.text.length),
    );
    _focusNode.requestFocus();
  }

  Color _getRoleColor(String role) {
    switch (role.toLowerCase()) {
      case 'authority':
        return Colors.red;
      case 'moderator':
        return Colors.purple;
      case 'student':
      default:
        return Colors.blue;
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Row(
          children: [
            Flexible(
              child: Text(
                "💬 Comments",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.lightTheme.primaryColor,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection("posts")
                  .doc(widget.postId)
                  .collection("comments")
                  .snapshots(),
              builder: (context, snapshot) {
                final count = snapshot.data?.docs.length ?? 0;
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.blue[100],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '$count',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue[800],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
        centerTitle: false,
        iconTheme: const IconThemeData(color: Colors.black87),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () {
              setState(() {});
              HapticFeedback.lightImpact();
            },
            tooltip: 'Refresh comments',
          ),
        ],
      ),
      // **FIXED**: Use resizeToAvoidBottomInset to handle keyboard properly
      resizeToAvoidBottomInset: true,
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection("posts")
                  .doc(widget.postId)
                  .collection("comments")
                  .orderBy("createdAt", descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection("posts")
                        .doc(widget.postId)
                        .collection("comments")
                        .orderBy("timestamp", descending: true)
                        .snapshots(),
                    builder: (context, fallbackSnapshot) {
                      if (fallbackSnapshot.hasError) {
                        return StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance
                              .collection("posts")
                              .doc(widget.postId)
                              .collection("comments")
                              .orderBy("created", descending: true)
                              .snapshots(),
                          builder: (context, createdSnapshot) {
                            if (createdSnapshot.hasError) {
                              return StreamBuilder<QuerySnapshot>(
                                stream: FirebaseFirestore.instance
                                    .collection("posts")
                                    .doc(widget.postId)
                                    .collection("comments")
                                    .snapshots(),
                                builder: (context, finalSnapshot) {
                                  return _buildCommentsView(finalSnapshot, user);
                                },
                              );
                            }
                            return _buildCommentsView(createdSnapshot, user);
                          },
                        );
                      }
                      return _buildCommentsView(fallbackSnapshot, user);
                    },
                  );
                }
                
                return _buildCommentsView(snapshot, user);
              },
            ),
          ),
          
          // **FIXED**: Improved comment input without overflow
          _buildFixedCommentInput(user),
        ],
      ),
    );
  }

  Widget _buildCommentsView(AsyncSnapshot<QuerySnapshot> snapshot, User? user) {
    if (snapshot.connectionState == ConnectionState.waiting) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: AppTheme.lightTheme.primaryColor),
            const SizedBox(height: 16),
            Text(
              "Loading comments...",
              style: TextStyle(color: Colors.grey[600]),
            ),
          ],
        ),
      );
    }

    if (snapshot.hasError) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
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
                "Error loading comments",
                style: TextStyle(
                  color: Colors.red[400], 
                  fontSize: 16, 
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                "Please try again",
                style: TextStyle(color: Colors.grey[600]),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () => setState(() {}),
                icon: const Icon(Icons.refresh),
                label: const Text("Retry"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.lightTheme.primaryColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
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
                child: Icon(
                  Icons.chat_bubble_outline_rounded,
                  size: 64,
                  color: Colors.grey[400],
                ),
              ),
              const SizedBox(height: 24),
              Text(
                "No comments yet",
                style: TextStyle(
                  fontSize: 20,
                  color: Colors.grey[700],
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                _canCommentDetermined
                    ? "Be the first to share your thoughts!"
                    : "Comments will appear here when posted",
                style: TextStyle(
                  color: Colors.grey[500],
                  fontSize: 15,
                ),
                textAlign: TextAlign.center,
              ),
              if (_canCommentDetermined) ...[
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: () => _focusNode.requestFocus(),
                  icon: const Icon(Icons.add_comment),
                  label: const Text("Add Comment"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.lightTheme.primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(25),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }

    final comments = snapshot.data!.docs;

    comments.sort((a, b) {
      final aData = a.data() as Map<String, dynamic>;
      final bData = b.data() as Map<String, dynamic>;
      
      final aTime = aData['createdAt'] ?? aData['timestamp'] ?? aData['created'];
      final bTime = bData['createdAt'] ?? bData['timestamp'] ?? bData['created'];
      
      if (aTime == null && bTime == null) return 0;
      if (aTime == null) return 1;
      if (bTime == null) return -1;
      
      if (aTime is Timestamp && bTime is Timestamp) {
        return bTime.compareTo(aTime);
      } else if (aTime is int && bTime is int) {
        return bTime.compareTo(aTime);
      } else if (aTime is String && bTime is String) {
        return bTime.compareTo(aTime);
      }
      
      DateTime? aDate, bDate;
      try {
        if (aTime is Timestamp) {
          aDate = aTime.toDate();
        } else if (aTime is int) {
          aDate = DateTime.fromMillisecondsSinceEpoch(aTime);
        } else if (aTime is String) {
          aDate = DateTime.parse(aTime);
        }
        
        if (bTime is Timestamp) {
          bDate = bTime.toDate();
        } else if (bTime is int) {
          bDate = DateTime.fromMillisecondsSinceEpoch(bTime);
        } else if (bTime is String) {
          bDate = DateTime.parse(bTime);
        }
        
        if (aDate != null && bDate != null) {
          return bDate.compareTo(aDate);
        }
      } catch (e) {
        debugPrint('Error parsing timestamps: $e');
      }
      
      return 0;
    });

    return RefreshIndicator(
      onRefresh: () async {
        setState(() {});
        await Future.delayed(const Duration(milliseconds: 500));
        HapticFeedback.lightImpact();
      },
      color: AppTheme.lightTheme.primaryColor,
      backgroundColor: Colors.white,
      child: ListView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: comments.length,
        itemBuilder: (context, index) {
          return _buildCommentItem(comments[index]);
        },
      ),
    );
  }

  // **FIXED**: Completely rewritten comment input to prevent overflow
  Widget _buildFixedCommentInput(User? user) {
    if (!_canCommentDetermined) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.orange[50]!, Colors.amber[50]!],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border(top: BorderSide(color: Colors.orange[200]!)),
        ),
        child: SafeArea(
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.orange[100],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.visibility, color: Colors.orange[700], size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  "Viewing comments in read-only mode",
                  style: TextStyle(
                    color: Colors.orange[700],
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 15,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // User avatar
              CircleAvatar(
                radius: 18,
                backgroundColor: AppTheme.lightTheme.primaryColor,
                backgroundImage: _currentUserProfilePic != null && _currentUserProfilePic!.isNotEmpty
                    ? NetworkImage(_currentUserProfilePic!)
                    : null,
                child: _currentUserProfilePic == null || _currentUserProfilePic!.isEmpty
                    ? Text(
                        _currentUserName?.isNotEmpty == true 
                            ? _currentUserName![0].toUpperCase() 
                            : "U",
                        style: const TextStyle(
                          color: Colors.white, 
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              
              // **FIXED**: Text input with proper constraints
              Expanded(
                child: Container(
                  constraints: const BoxConstraints(
                    minHeight: 36,
                    maxHeight: 80, // Reduced max height
                  ),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: _isExpanded 
                          ? AppTheme.lightTheme.primaryColor
                          : Colors.grey[300]!,
                      width: _isExpanded ? 2 : 1,
                    ),
                  ),
                  child: TextField(
                    controller: _commentCtrl,
                    focusNode: _focusNode,
                    enabled: !_isPosting,
                    maxLines: null,
                    minLines: 1,
                    maxLength: 500,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _canSend ? _addComment() : null,
                    buildCounter: (context, {required currentLength, required isFocused, maxLength}) => null,
                    decoration: InputDecoration(
                      hintText: "Add a comment...",
                      hintStyle: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 14,
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, 
                        vertical: 10,
                      ),
                      isDense: true,
                    ),
                    style: const TextStyle(fontSize: 14),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              
              // **FIXED**: Send button with proper sizing
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  gradient: _canSend && !_isPosting
                      ? LinearGradient(
                          colors: [
                            AppTheme.lightTheme.primaryColor,
                            AppTheme.lightTheme.primaryColor.withOpacity(0.8),
                          ],
                        )
                      : LinearGradient(
                          colors: [Colors.grey[400]!, Colors.grey[400]!],
                        ),
                  shape: BoxShape.circle,
                  boxShadow: _canSend && !_isPosting ? [
                    BoxShadow(
                      color: AppTheme.lightTheme.primaryColor.withOpacity(0.3),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ] : null,
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: (_canSend && !_isPosting) ? _addComment : null,
                    child: Center(
                      child: _isPosting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(
                              Icons.send_rounded, 
                              color: Colors.white, 
                              size: 16,
                            ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
