import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/gestures.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'comment_screen.dart';
import 'package:aapno_college/app_theme.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;
import 'dart:io';

class NewsScreen extends StatefulWidget {
  final String role;
  const NewsScreen({super.key, required this.role});

  @override
  State<NewsScreen> createState() => _NewsScreenState();
}

class _NewsScreenState extends State<NewsScreen> with TickerProviderStateMixin {
  late AnimationController _refreshAnimController;
  late AnimationController _filterAnimController;
  late AnimationController _postAnimController;
  late Animation<double> _filterSlideAnimation;
  late Animation<Offset> _postSlideAnimation;

  final Map<String, FilterOption> filterOptions = {
    'all': const FilterOption(
      key: 'all',
      label: 'All',
      icon: Icons.apps_rounded,
      gradient: [Color(0xFF667eea), Color(0xFF764ba2)],
    ),
    'recent': const FilterOption(
      key: 'recent',
      label: 'Recent',
      icon: Icons.access_time_rounded,
      gradient: [Color(0xFF43e97b), Color(0xFF38f9d7)],
    ),
    'mostvoted': const FilterOption(
      key: 'mostvoted',
      label: 'Most Voted',
      icon: Icons.trending_up_rounded,
      gradient: [Color(0xFFfa709a), Color(0xFFfee140)],
    ),
    'mostcommented': const FilterOption(
      key: 'mostcommented',
      label: 'Most Commented',
      icon: Icons.forum_rounded,
      gradient: [Color(0xFFf093fb), Color(0xFFf5576c)],
    ),
  };

  String selectedFilter = 'all';
  bool isFilterExpanded = false;
  bool showSearchBar = false;
  final TextEditingController searchController = TextEditingController();
  final ScrollController _filterScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _refreshAnimController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _filterAnimController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
    _postAnimController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _filterSlideAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _filterAnimController,
      curve: Curves.elasticOut,
    ));

    _postSlideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _postAnimController,
      curve: Curves.easeOutCubic,
    ));

    _filterAnimController.forward();
    _postAnimController.forward();
  }

  @override
  void dispose() {
    _refreshAnimController.dispose();
    _filterAnimController.dispose();
    _postAnimController.dispose();
    searchController.dispose();
    _filterScrollController.dispose();
    super.dispose();
  }

  Widget buildEnhancedAppBar() {
    return Container(
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 8,
        left: 16,
        right: 16,
        bottom: 8,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.white,
            Colors.blue[50]!.withOpacity(0.5),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: Row(
          children: [
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: showSearchBar
                    ? buildSearchBar()
                    : Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              AppTheme.lightTheme.primaryColor,
                              AppTheme.lightTheme.primaryColor.withOpacity(0.8),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(25),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.lightTheme.primaryColor
                                  .withOpacity(0.3),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.school_rounded,
                              color: Colors.white,
                              size: 18,
                            ),
                            SizedBox(width: 12),
                            Text(
                              'Student Portal',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Row(
              children: [
                buildActionButton(
                  icon: showSearchBar ? Icons.close : Icons.search,
                  onTap: () {
                    setState(() {
                      showSearchBar = !showSearchBar;
                      if (!showSearchBar) {
                        searchController.clear();
                      }
                    });
                    HapticFeedback.lightImpact();
                  },
                  gradient: [Colors.blue[400]!, Colors.blue[600]!],
                ),
                const SizedBox(width: 8),
                buildActionButton(
                  icon: Icons.refresh_rounded,
                  onTap: () {
                    _refreshAnimController.forward(from: 0);
                    setState(() {});
                    HapticFeedback.mediumImpact();
                  },
                  gradient: [Colors.green[400]!, Colors.green[600]!],
                  child: RotationTransition(
                    turns: _refreshAnimController,
                    child: const Icon(
                      Icons.refresh_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget buildActionButton({
    required IconData icon,
    required VoidCallback onTap,
    required List<Color> gradient,
    Widget? child,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: gradient),
          borderRadius: BorderRadius.circular(25),
          boxShadow: [
            BoxShadow(
              color: gradient[0].withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: child ??
            Icon(
              icon,
              color: Colors.white,
              size: 20,
            ),
      ),
    );
  }

  Widget buildSearchBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: Colors.grey[300]!),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: TextField(
        controller: searchController,
        autofocus: true,
        decoration: InputDecoration(
          hintText: 'Search posts...',
          prefixIcon: Icon(Icons.search, color: Colors.grey[400]),
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          hintStyle: TextStyle(color: Colors.grey[500]),
        ),
        onChanged: (value) {
          setState(() {});
        },
      ),
    );
  }

  Widget buildCompactFilterSection() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.white,
            Colors.blue[50]!.withOpacity(0.15),
          ],
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withOpacity(0.08),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: SingleChildScrollView(
          controller: _filterScrollController,
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: filterOptions.keys.map((key) {
              final filter = filterOptions[key]!;
              final isSelected = selectedFilter == key;
              return Container(
                margin: const EdgeInsets.only(right: 10),
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      selectedFilter = key;
                    });
                    HapticFeedback.lightImpact();
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeInOut,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      gradient: isSelected
                          ? LinearGradient(colors: filter.gradient)
                          : LinearGradient(
                              colors: [Colors.grey[100]!, Colors.white]),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected
                            ? Colors.transparent
                            : Colors.grey[300]!,
                        width: 1.5,
                      ),
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color: filter.gradient[0].withOpacity(0.4),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ]
                          : null,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          filter.icon,
                          size: 16,
                          color: isSelected ? Colors.white : Colors.grey[600],
                        ),
                        const SizedBox(width: 8),
                        Text(
                          filter.label,
                          style: TextStyle(
                            color: isSelected ? Colors.white : Colors.grey[700],
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  Stream<QuerySnapshot> getFilteredPosts() {
    Query query = FirebaseFirestore.instance.collection('posts');

    switch (selectedFilter) {
      case 'mostvoted':
        query = query.orderBy('votesScore', descending: true).limit(20);
        break;
      case 'mostcommented':
        query = query.orderBy('commentsCount', descending: true).limit(20);
        break;
      case 'recent':
        query = query.orderBy('timestamp', descending: true).limit(20);
        break;
      default:
        query = query.orderBy('timestamp', descending: true);
    }

    return query.snapshots();
  }

  Widget buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppTheme.lightTheme.primaryColor.withOpacity(0.1),
                  AppTheme.lightTheme.primaryColor.withOpacity(0.05),
                ],
              ),
              borderRadius: BorderRadius.circular(30),
            ),
            child: SizedBox(
              width: 40,
              height: 40,
              child: CircularProgressIndicator(
                color: AppTheme.lightTheme.primaryColor,
                strokeWidth: 3,
              ),
            ),
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.grey[100]!, Colors.white],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'Loading posts...',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildEmptyState() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(40),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.blue.withOpacity(0.1),
                    Colors.purple.withOpacity(0.05),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(100),
              ),
              child: Icon(
                Icons.forum_outlined,
                size: 80,
                color: Colors.blue[400],
              ),
            ),
            const SizedBox(height: 32),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.grey[100]!, Colors.white],
                ),
                borderRadius: BorderRadius.circular(25),
                border: Border.all(color: Colors.grey[200]!),
              ),
              child: const Text(
                'No Posts Yet',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              selectedFilter == 'all'
                  ? 'No posts have been shared yet. Be the first to post something!'
                  : 'No posts found for the current filter. Try changing your filter options.',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
                height: 1.6,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget buildNewsCard(QueryDocumentSnapshot postDoc) {
    final post = postDoc.data() as Map<String, dynamic>?;
    if (post == null) return const SizedBox.shrink();

    final postId = postDoc.id;
    final currentUser = FirebaseAuth.instance.currentUser;

    final String authorName = post['authorName']?.toString() ?? 'Unknown';
    final String content = post['content']?.toString() ?? '';
    final String authorRole = post['role']?.toString() ?? 'student';
    final String authorId = post['authorId']?.toString() ?? '';
    final dynamic timestamp = post['timestamp'];
    final int votesScore = post['votesScore'] as int? ?? 0;
    final int upvotes = post['upvotes'] as int? ?? 0;
    final int downvotes = post['downvotes'] as int? ?? 0;
    final int commentsCount = post['commentsCount'] as int? ?? 0;

    String timeAgo = 'Just now';
    if (timestamp != null) {
      try {
        final DateTime dateTime = (timestamp as Timestamp).toDate();
        final now = DateTime.now();
        final difference = now.difference(dateTime);

        if (difference.inDays > 0) {
          timeAgo = '${difference.inDays}d ago';
        } else if (difference.inHours > 0) {
          timeAgo = '${difference.inHours}h ago';
        } else if (difference.inMinutes > 0) {
          timeAgo = '${difference.inMinutes}m ago';
        }
      } catch (e) {
        timeAgo = 'Just now';
      }
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: SlideTransition(
        position: _postSlideAnimation,
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          elevation: 8,
          shadowColor: Colors.blue.withOpacity(0.1),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () {},
            child: Container(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  buildPostHeader(authorName, authorRole, authorId, timeAgo,
                      postId, currentUser?.uid),
                  const SizedBox(height: 16),
                  buildPostContent(post),
                  const SizedBox(height: 20),
                  buildVotingSection(postId, votesScore, upvotes, downvotes,
                      commentsCount, currentUser),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget buildPostContent(Map<String, dynamic> post) {
    final String content = post['content']?.toString() ?? '';
    final String? imageUrl = post['imageUrl']?.toString();
    final String? pdfUrl = post['pdfUrl']?.toString();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (content.isNotEmpty) ...[
          buildRichTextContent(content),
          const SizedBox(height: 16),
        ],
        if (imageUrl != null && imageUrl.isNotEmpty) ...[
          buildImageDisplay(imageUrl),
          const SizedBox(height: 16),
        ],
        if (pdfUrl != null && pdfUrl.isNotEmpty) ...[
          buildInlineDocumentCard(post),
          const SizedBox(height: 16),
        ],
      ],
    );
  }

  Widget buildRichTextContent(String content) {
    final RegExp urlRegExp = RegExp(
      r'https?://[^\s]+',
      caseSensitive: false,
    );
    final matches = urlRegExp.allMatches(content);

    if (matches.isEmpty) {
      return Text(
        content,
        style: const TextStyle(
          fontSize: 16,
          height: 1.6,
          color: Colors.black87,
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
          fontWeight: FontWeight.w600,
        ),
        recognizer: TapGestureRecognizer()
          ..onTap = () => launchURL(match.group(0)!),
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
        style: const TextStyle(fontSize: 16, height: 1.6),
      ),
    );
  }

  Widget buildImageDisplay(String imageUrl) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: GestureDetector(
        onTap: () => showFullScreenImage(context, imageUrl),
        child: Hero(
          tag: imageUrl,
          child: Image.network(
            imageUrl,
            width: double.infinity,
            height: 300,
            fit: BoxFit.cover,
            loadingBuilder: (context, child, loadingProgress) {
              if (loadingProgress == null) return child;
              return Container(
                height: 300,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.grey[100]!, Colors.grey[50]!],
                  ),
                ),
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
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.red[50]!, Colors.red[25]!],
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.broken_image_rounded,
                        size: 48, color: Colors.red[400]),
                    const SizedBox(height: 12),
                    Text(
                      'Failed to load image',
                      style: TextStyle(
                          color: Colors.red[600], fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  // *** UPDATED: Added fileSize display ***
  Widget buildInlineDocumentCard(Map<String, dynamic> post) {
    final String? pdfUrl = post['pdfUrl']?.toString();
    if (pdfUrl == null || pdfUrl.isEmpty) return const SizedBox.shrink();

    final String fileName =
        post['pdfName']?.toString() ?? getFileNameFromUrl(pdfUrl) ?? 'Document.pdf';
    final String fileSize = post['fileSize']?.toString() ?? ''; // ✅ Get fileSize

    final extension = getFileExtension(fileName);
    final fileIcon = getDocumentIcon(extension);
    final fileColor = getDocumentColor(extension);

    return GestureDetector(
      onTap: () => openDocument(pdfUrl, fileName),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              fileColor.withOpacity(0.1),
              fileColor.withOpacity(0.05),
            ],
          ),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: fileColor.withOpacity(0.3),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: fileColor.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    fileColor.withOpacity(0.2),
                    fileColor.withOpacity(0.1),
                  ],
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                fileIcon,
                color: fileColor,
                size: 28,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [fileColor, fileColor.withOpacity(0.8)],
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      extension.toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    fileName,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: Colors.black87,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  // ✅ FIXED: Display fileSize with file description
                  Text(
                    fileSize.isNotEmpty 
                        ? '${getFileDescription(extension)} • $fileSize'
                        : getFileDescription(extension),
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              color: Colors.grey[600],
              size: 14,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> openDocument(String documentUrl, String fileName) async {
    try {
      if (documentUrl.toLowerCase().contains('.pdf') ||
          fileName.toLowerCase().endsWith('.pdf')) {
        await openPDFViewer(documentUrl, fileName);
      } else {
        final Uri uri = Uri.parse(documentUrl);
        if (await canLaunchUrl(uri)) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        } else {
          showSnackBar('No app available to open this document', Colors.orange);
        }
      }
    } catch (e) {
      showSnackBar('Error opening document: $e', Colors.red);
      debugPrint('Error opening document: $e');
    }
  }

  Future<void> openPDFViewer(String pdfUrl, String fileName) async {
    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => Center(
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(
                    color: AppTheme.lightTheme.primaryColor),
                const SizedBox(height: 16),
                const Text('Loading PDF...'),
              ],
            ),
          ),
        ),
      );

      debugPrint('Attempting to download PDF from: $pdfUrl');

      final response = await http.get(
        Uri.parse(pdfUrl),
        headers: {
          'User-Agent': 'Mozilla/5.0',
        },
      );

      debugPrint('Response status: ${response.statusCode}');
      debugPrint('Response body length: ${response.bodyBytes.length}');

      if (response.statusCode == 401) {
        throw Exception(
            'Authentication required. The PDF URL may have expired or requires login. Please try uploading the file again.');
      }

      if (response.statusCode != 200) {
        throw Exception(
            'Failed to download PDF: HTTP ${response.statusCode}. The file may no longer be available.');
      }

      if (response.bodyBytes.isEmpty) {
        throw Exception(
            'The PDF file is empty. Please check the file and try uploading again.');
      }

      debugPrint('PDF downloaded successfully: ${response.bodyBytes.length} bytes');

      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/temp_pdf_${DateTime.now().millisecondsSinceEpoch}.pdf');
      await file.writeAsBytes(response.bodyBytes);

      if (!await file.exists() || await file.length() == 0) {
        throw Exception('Failed to save PDF to device storage');
      }

      debugPrint('PDF saved successfully: ${file.path}');

      if (mounted) {
        Navigator.pop(context);
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => PDFViewerScreen(
              filePath: file.path,
              title: fileName,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context);
        
        String errorMessage = 'Failed to load PDF';
        if (e.toString().contains('401')) {
          errorMessage = 'PDF access denied. The link may have expired. Please ask the uploader to share it again.';
        } else if (e.toString().contains('404')) {
          errorMessage = 'PDF not found. The file may have been deleted.';
        } else if (e.toString().contains('empty')) {
          errorMessage = 'The PDF file is empty or corrupted.';
        } else {
          errorMessage = 'Cannot open PDF: ${e.toString()}';
        }
        
        showSnackBar(errorMessage, Colors.red);
        
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.error_outline, color: Colors.red),
                SizedBox(width: 8),
                Text('PDF Error'),
              ],
            ),
            content: Text(errorMessage),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
      debugPrint('PDF Error: $e');
    }
  }

  void showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Widget buildPostHeader(
    String authorName,
    String role,
    String authorId,
    String timeAgo,
    String postId,
    String? currentUserId,
  ) {
    return Row(
      children: [
        FutureBuilder<DocumentSnapshot>(
          future: FirebaseFirestore.instance
              .collection('users')
              .doc(authorId)
              .get(),
          builder: (context, userSnapshot) {
            String? profilePictureUrl;
            if (userSnapshot.hasData && userSnapshot.data!.exists) {
              final userData =
                  userSnapshot.data!.data() as Map<String, dynamic>?;
              profilePictureUrl = userData?['profilePicture']?.toString();
            }

            return Stack(
              children: [
                Hero(
                  tag: 'avatar_$authorId',
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(25),
                      gradient: LinearGradient(
                        colors: getRoleGradient(role),
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: getRoleGradient(role)[0].withOpacity(0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: CircleAvatar(
                      radius: 25,
                      backgroundColor: Colors.transparent,
                      backgroundImage: profilePictureUrl != null &&
                              profilePictureUrl.isNotEmpty
                          ? NetworkImage(profilePictureUrl)
                          : null,
                      child: profilePictureUrl == null ||
                              profilePictureUrl.isEmpty
                          ? Text(
                              authorName.isNotEmpty
                                  ? authorName[0].toUpperCase()
                                  : 'A',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                            )
                          : null,
                    ),
                  ),
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      color: Colors.green,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      authorName,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: Colors.black87,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      gradient:
                          LinearGradient(colors: getRoleGradient(role)),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      role.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(Icons.access_time_rounded,
                      size: 14, color: Colors.grey[500]),
                  const SizedBox(width: 4),
                  Text(
                    timeAgo,
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (currentUserId == authorId || widget.role == 'authority') ...[
          PopupMenuButton<String>(
            icon: Icon(Icons.more_vert, color: Colors.grey[400], size: 20),
            onSelected: (value) {
              if (value == 'delete') {
                deletePost(postId);
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(Icons.delete, size: 16, color: Colors.red),
                    SizedBox(width: 8),
                    Text('Delete', style: TextStyle(color: Colors.red)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget buildVotingSection(
    String postId,
    int votesScore,
    int upvotes,
    int downvotes,
    int commentsCount,
    User? currentUser,
  ) {
    if (currentUser == null) {
      return buildSignInPromptRow(votesScore, commentsCount);
    }

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('posts')
          .doc(postId)
          .collection('votes')
          .doc(currentUser.uid)
          .snapshots(),
      builder: (context, voteSnapshot) {
        String? userVote;
        if (voteSnapshot.hasData && voteSnapshot.data!.exists) {
          final voteData = voteSnapshot.data!.data() as Map<String, dynamic>?;
          userVote = voteData?['vote']?.toString();
        }

        return Row(
          children: [
            buildVoteButton(
              icon: Icons.arrow_upward_rounded,
              count: upvotes,
              isActive: userVote == 'upvote',
              onTap: () => toggleVote(postId, 'upvote', userVote),
              activeColor: Colors.green[600]!,
            ),
            const SizedBox(width: 20),
            buildVoteButton(
              icon: Icons.arrow_downward_rounded,
              count: widget.role == 'authority' ? downvotes : null,
              isActive: userVote == 'downvote',
              onTap: () => toggleVote(postId, 'downvote', userVote),
              activeColor: Colors.red[600]!,
            ),
            const SizedBox(width: 20),
            buildActionButtonForVoting(
              icon: Icons.chat_bubble_outline_rounded,
              count: commentsCount,
              onTap: () => openComments(postId),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: votesScore >= 0
                      ? [Colors.green[100]!, Colors.green[50]!]
                      : [Colors.red[100]!, Colors.red[50]!],
                ),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Text(
                votesScore >= 0 ? '+$votesScore' : '$votesScore',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: votesScore >= 0 ? Colors.green[700] : Colors.red[700],
                  fontSize: 14,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget buildSignInPromptRow(int votesScore, int commentsCount) {
    return Row(
      children: [
        buildInactiveButton(Icons.arrow_upward_rounded),
        const SizedBox(width: 20),
        buildInactiveButton(Icons.arrow_downward_rounded),
        const SizedBox(width: 20),
        buildActionButtonForVoting(
          icon: Icons.chat_bubble_outline_rounded,
          count: commentsCount,
          onTap: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Please sign in to view comments')),
            );
          },
        ),
        const Spacer(),
        TextButton(
          onPressed: () {},
          child: const Text('Sign in to vote'),
        ),
      ],
    );
  }

  Widget buildVoteButton({
    required IconData icon,
    int? count,
    required bool isActive,
    required VoidCallback onTap,
    required Color activeColor,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? activeColor.withOpacity(0.1) : Colors.grey[100],
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isActive ? activeColor : Colors.grey[300]!,
            width: isActive ? 2 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 18,
              color: isActive ? activeColor : Colors.grey[600],
            ),
            if (count != null) ...[
              const SizedBox(width: 6),
              Text(
                count.toString(),
                style: TextStyle(
                  color: isActive ? activeColor : Colors.grey[600],
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget buildInactiveButton(IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Icon(
        icon,
        size: 18,
        color: Colors.grey[400],
      ),
    );
  }

  Widget buildActionButtonForVoting({
    required IconData icon,
    int? count,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.grey[300]!),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 18,
              color: Colors.grey[600],
            ),
            if (count != null) ...[
              const SizedBox(width: 6),
              Text(
                count.toString(),
                style: TextStyle(
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String? getFileNameFromUrl(String url) {
    try {
      final uri = Uri.parse(url);
      return uri.pathSegments.isNotEmpty ? uri.pathSegments.last : null;
    } catch (e) {
      return null;
    }
  }

  String getFileExtension(String fileName) {
    if (fileName.contains('.')) {
      return fileName.split('.').last.toLowerCase();
    }
    return 'pdf';
  }

  IconData getDocumentIcon(String extension) {
    switch (extension.toLowerCase()) {
      case 'pdf':
        return Icons.picture_as_pdf_rounded;
      case 'doc':
      case 'docx':
        return Icons.description_rounded;
      case 'ppt':
      case 'pptx':
        return Icons.slideshow_rounded;
      case 'xls':
      case 'xlsx':
        return Icons.table_chart_rounded;
      case 'txt':
        return Icons.text_snippet_rounded;
      default:
        return Icons.attach_file_rounded;
    }
  }

  Color getDocumentColor(String extension) {
    switch (extension.toLowerCase()) {
      case 'pdf':
        return Colors.red[600]!;
      case 'doc':
      case 'docx':
        return Colors.blue[600]!;
      case 'ppt':
      case 'pptx':
        return Colors.orange[600]!;
      case 'xls':
      case 'xlsx':
        return Colors.green[600]!;
      case 'txt':
        return Colors.grey[600]!;
      default:
        return Colors.purple[600]!;
    }
  }

  String getFileDescription(String extension) {
    switch (extension.toLowerCase()) {
      case 'pdf':
        return 'PDF Document';
      case 'doc':
      case 'docx':
        return 'Word Document';
      case 'ppt':
      case 'pptx':
        return 'PowerPoint';
      case 'xls':
      case 'xlsx':
        return 'Excel Sheet';
      case 'txt':
        return 'Text File';
      default:
        return 'Document';
    }
  }

  void showFullScreenImage(BuildContext context, String imageUrl) {
    Navigator.push(
      context,
      PageRouteBuilder(
        opaque: false,
        barrierColor: Colors.black87,
        pageBuilder: (context, animation, secondaryAnimation) => Scaffold(
          backgroundColor: Colors.transparent,
          body: GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Center(
              child: Hero(
                tag: imageUrl,
                child: InteractiveViewer(
                  child: Image.network(imageUrl),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> toggleVote(
      String postId, String voteType, String? currentVote) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      HapticFeedback.lightImpact();
      final voteRef = FirebaseFirestore.instance
          .collection('posts')
          .doc(postId)
          .collection('votes')
          .doc(user.uid);
      final postRef =
          FirebaseFirestore.instance.collection('posts').doc(postId);

      if (currentVote == voteType) {
        await voteRef.delete();
        if (voteType == 'upvote') {
          await postRef.update({
            'upvotes': FieldValue.increment(-1),
            'votesScore': FieldValue.increment(-1),
          });
        } else {
          await postRef.update({
            'downvotes': FieldValue.increment(-1),
            'votesScore': FieldValue.increment(1),
          });
        }
      } else {
        await voteRef.set({
          'vote': voteType,
          'timestamp': FieldValue.serverTimestamp(),
        });

        final Map<String, dynamic> updates = {};
        if (currentVote == null) {
          if (voteType == 'upvote') {
            updates['upvotes'] = FieldValue.increment(1);
            updates['votesScore'] = FieldValue.increment(1);
          } else {
            updates['downvotes'] = FieldValue.increment(1);
            updates['votesScore'] = FieldValue.increment(-1);
          }
        } else {
          if (currentVote == 'upvote' && voteType == 'downvote') {
            updates['upvotes'] = FieldValue.increment(-1);
            updates['downvotes'] = FieldValue.increment(1);
            updates['votesScore'] = FieldValue.increment(-2);
          } else if (currentVote == 'downvote' && voteType == 'upvote') {
            updates['downvotes'] = FieldValue.increment(-1);
            updates['upvotes'] = FieldValue.increment(1);
            updates['votesScore'] = FieldValue.increment(2);
          }
        }
        await postRef.update(updates);
      }
    } catch (e) {
      debugPrint('Error toggling vote: $e');
    }
  }

  void openComments(String postId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CommentScreen(
          postId: postId,
          userRole: widget.role,
        ),
      ),
    );
  }

  Future<void> deletePost(String postId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Post'),
        content: const Text('Are you sure you want to delete this post?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await FirebaseFirestore.instance
            .collection('posts')
            .doc(postId)
            .delete();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Post deleted successfully')),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error deleting post: $e')),
        );
      }
    }
  }

  Future<void> launchURL(String url) async {
    try {
      final Uri uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      debugPrint('Error launching URL: $e');
    }
  }

  List<Color> getRoleGradient(String role) {
    switch (role.toLowerCase()) {
      case 'authority':
        return [Colors.red[500]!, Colors.red[700]!];
      case 'moderator':
        return [Colors.orange[500]!, Colors.orange[700]!];
      case 'student':
        return [Colors.blue[500]!, Colors.blue[700]!];
      default:
        return [Colors.grey[500]!, Colors.grey[700]!];
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: Column(
        children: [
          buildEnhancedAppBar(),
          buildCompactFilterSection(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                _refreshAnimController.forward(from: 0);
                _postAnimController.reset();
                _postAnimController.forward();
                setState(() {});
                await Future.delayed(const Duration(milliseconds: 500));
                HapticFeedback.mediumImpact();
              },
              color: AppTheme.lightTheme.primaryColor,
              backgroundColor: Colors.white,
              child: StreamBuilder<QuerySnapshot>(
                stream: getFilteredPosts(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return buildLoadingState();
                  }

                  if (snapshot.hasError) {
                    debugPrint('Posts stream error: ${snapshot.error}');
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.error_outline,
                              size: 64, color: Colors.red[400]),
                          const SizedBox(height: 16),
                          const Text('Something went wrong'),
                          TextButton(
                            onPressed: () => setState(() {}),
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    );
                  }

                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return buildEmptyState();
                  }

                  var posts = snapshot.data!.docs;

                  if (searchController.text.isNotEmpty) {
                    final searchQuery = searchController.text.toLowerCase();
                    posts = posts.where((doc) {
                      final data = doc.data() as Map<String, dynamic>?;
                      if (data == null) return false;
                      final content = (data['content'] ?? '').toString().toLowerCase();
                      final authorName = (data['authorName'] ?? '').toString().toLowerCase();
                      return content.contains(searchQuery) ||
                          authorName.contains(searchQuery);
                    }).toList();
                  }

                  if (posts.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.search_off, size: 64, color: Colors.grey[400]),
                          const SizedBox(height: 16),
                          const Text('No posts found for your search'),
                          TextButton(
                            onPressed: () {
                              searchController.clear();
                              setState(() {});
                            },
                            child: const Text('Clear search'),
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: 20),
                    itemCount: posts.length,
                    itemBuilder: (context, index) {
                      return buildNewsCard(posts[index]);
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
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
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          widget.title,
          style: const TextStyle(
              color: Colors.white, fontWeight: FontWeight.bold),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          if (isReady)
            Container(
              margin: const EdgeInsets.all(8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.blue[600]!, Colors.blue[800]!],
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${(currentPage ?? 0) + 1}/${pages ?? 0}',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
        ],
      ),
      body: Stack(
        children: [
          PDFView(
            filePath: widget.filePath,
            enableSwipe: true,
            swipeHorizontal: true,
            autoSpacing: false,
            pageFling: true,
            pageSnap: true,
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
              child: Container(
                margin: const EdgeInsets.all(32),
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.white, Colors.red[50]!],
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.error_outline, size: 64, color: Colors.red[400]),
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
                      style: const TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ),
          if (!isReady && errorMessage.isEmpty)
            Center(
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.white, Colors.blue[50]!],
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(
                        color: AppTheme.lightTheme.primaryColor),
                    const SizedBox(height: 16),
                    const Text(
                      'Loading PDF...',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class FilterOption {
  final String key;
  final String label;
  final IconData icon;
  final List<Color> gradient;

  const FilterOption({
    required this.key,
    required this.label,
    required this.icon,
    required this.gradient,
  });
}
