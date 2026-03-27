import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:aapno_college/app_theme.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import '../services/cloudinary_service.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'package:flutter/foundation.dart';

class HomeScreen extends StatefulWidget {
  final String userRole;
  const HomeScreen({super.key, required this.userRole});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  late bool _isAuthority;
  late bool _isStudent;
  late bool _isModerator;
  String _selectedFilter = 'All';
  late AnimationController _refreshAnimController;
  late AnimationController _createNewsAnimController;
  bool _showAllFilters = false;

  // News dialog controllers
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _contentController = TextEditingController();
  String _selectedCategory = 'academic';
  bool _isImportant = false;
  bool _isUrgent = false;
  
  // Media functionality variables
  String? _selectedImageUrl;
  String? _selectedPDFUrl;
  String? _selectedFileName;
  String? _selectedFileSize;
  String? _attachmentType;
  bool _isUploading = false;
  
  // NEW: Local file reference for preview
  File? _localImageFile;
  String? _localPDFFileName;

  // Enhanced filter system for NEWS
  final Map<String, FilterOption> filterOptions = {
    'All': const FilterOption(
      key: 'All',
      label: 'All',
      icon: Icons.feed_rounded,
      color: Color(0xFF6366F1),
    ),
    'Recent': const FilterOption(
      key: 'Recent',
      label: 'Recent',
      icon: Icons.schedule_rounded,
      color: Color(0xFF10B981),
    ),
    'important': const FilterOption(
      key: 'important',
      label: 'Important',
      icon: Icons.priority_high_rounded,
      color: Color(0xFFEF4444),
    ),
    'urgent': const FilterOption(
      key: 'urgent',
      label: 'Urgent',
      icon: Icons.warning_rounded,
      color: Color(0xFFDC2626),
    ),
    'academic': const FilterOption(
      key: 'academic',
      label: 'Academic',
      icon: Icons.school_rounded,
      color: Color(0xFF8B5CF6),
    ),
    'general': const FilterOption(
      key: 'general',
      label: 'General',
      icon: Icons.info_rounded,
      color: Color(0xFF06B6D4),
    ),
    'events': const FilterOption(
      key: 'events',
      label: 'Events',
      icon: Icons.event_rounded,
      color: Color(0xFFF59E0B),
    ),
    'internship': const FilterOption(
      key: 'internship',
      label: 'Internship',
      icon: Icons.work_rounded,
      color: Color(0xFF059669),
    ),
    'announcement': const FilterOption(
      key: 'announcement',
      label: 'Announcements',
      icon: Icons.campaign_rounded,
      color: Color(0xFFDB2777),
    ),
  };

  final List<String> _categories = [
    'academic',
    'general',
    'events',
    'internship',
    'announcement'
  ];

  @override
  void initState() {
    super.initState();
    _isAuthority = widget.userRole == "authority";
    _isStudent = widget.userRole == "student";
    _isModerator = widget.userRole == "moderator";
    
    _refreshAnimController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    
    _createNewsAnimController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
  }

  @override
  void dispose() {
    _refreshAnimController.dispose();
    _createNewsAnimController.dispose();
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  // Enhanced filter section with animations
  Widget _buildFilterSection() {
    final mainFilters = ['All', 'Recent'];
    final otherFilters = filterOptions.keys.where((key) => !mainFilters.contains(key)).toList();
    
    final visibleFilters = _showAllFilters 
        ? filterOptions.keys.toList()
        : mainFilters;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.filter_list_rounded,
                    size: 20,
                    color: AppTheme.lightTheme.primaryColor,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Filter: $_selectedFilter',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey[800],
                    ),
                  ),
                ],
              ),
              if (otherFilters.isNotEmpty)
                TextButton.icon(
                  onPressed: () {
                    setState(() {
                      _showAllFilters = !_showAllFilters;
                    });
                    HapticFeedback.lightImpact();
                  },
                  icon: AnimatedRotation(
                    turns: _showAllFilters ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      Icons.expand_more_rounded,
                      size: 20,
                      color: AppTheme.lightTheme.primaryColor,
                    ),
                  ),
                  label: Text(
                    _showAllFilters ? 'Less' : 'More',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.lightTheme.primaryColor,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              children: visibleFilters.map((filterKey) {
                final filter = filterOptions[filterKey]!;
                final isSelected = _selectedFilter == filterKey;
                
                return Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(25),
                    onTap: () {
                      setState(() {
                        _selectedFilter = filterKey;
                      });
                      HapticFeedback.mediumImpact();
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: isSelected ? filter.color : Colors.transparent,
                        borderRadius: BorderRadius.circular(25),
                        border: Border.all(
                          color: isSelected ? filter.color : Colors.grey[300]!,
                          width: isSelected ? 2 : 1,
                        ),
                        boxShadow: isSelected ? [
                          BoxShadow(
                            color: filter.color.withOpacity(0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ] : null,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            filter.icon,
                            size: 16,
                            color: isSelected ? Colors.white : filter.color,
                          ),
                          const SizedBox(width: 6),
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
        ],
      ),
    );
  }

  // Filter system that avoids compound query errors
  Stream<QuerySnapshot> _getFilteredNewsStream() {
    CollectionReference newsRef = FirebaseFirestore.instance.collection("news");
    
    try {
      switch (_selectedFilter) {
        case 'All':
          return newsRef.orderBy("createdAt", descending: true).snapshots();
          
        case 'Recent':
          return newsRef.orderBy("createdAt", descending: true).snapshots();
          
        case 'important':
        case 'urgent':  
        case 'academic':
        case 'general':
        case 'events':
        case 'internship':
        case 'announcement':
          String fieldToQuery = '';
          dynamic valueToQuery = '';
          
          if (_selectedFilter == 'important') {
            fieldToQuery = 'isImportant';
            valueToQuery = true;
          } else if (_selectedFilter == 'urgent') {
            fieldToQuery = 'isUrgent';
            valueToQuery = true;
          } else {
            fieldToQuery = 'category';
            valueToQuery = _selectedFilter;
          }
          
          return newsRef
              .where(fieldToQuery, isEqualTo: valueToQuery)
              .snapshots();
          
        default:
          return newsRef.orderBy("createdAt", descending: true).snapshots();
      }
    } catch (e) {
      debugPrint('Filter error: $e');
      return newsRef.orderBy("createdAt", descending: true).snapshots();
    }
  }

  // ENHANCED: Image upload with loading state preview
  Future<void> _pickImage(ImageSource source) async {
    try {
      setState(() {
        _isUploading = true;
        _attachmentType = 'image';
        _localImageFile = null;
      });

      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: source,
        maxWidth: 1440,
        maxHeight: 1440,
        imageQuality: 78,
        requestFullMetadata: false,
      );

      if (image == null) {
        setState(() {
          _isUploading = false;
          _attachmentType = null;
        });
        return;
      }

      // Show local preview immediately
      if (!kIsWeb) {
        setState(() {
          _localImageFile = File(image.path);
        });
      }

      _showEnhancedSnackBar(
        "📸 Processing image...",
        Colors.blue,
        icon: Icons.image_rounded,
        duration: 2,
      );

      // Smart compression for faster uploads
      XFile compressedImage = image;
      
      if (!kIsWeb) {
        final File originalFile = File(image.path);
        final int originalSize = await originalFile.length();
        
        if (originalSize > 500 * 1024) {
          final dir = await getTemporaryDirectory();
          final targetPath = '${dir.path}/opt_${DateTime.now().millisecondsSinceEpoch}.jpg';
          
          final compressedBytes = await FlutterImageCompress.compressWithFile(
            image.path,
            minWidth: 900,
            minHeight: 900,
            quality: 75,
            format: CompressFormat.jpeg,
            keepExif: false,
            autoCorrectionAngle: false,
          );

          if (compressedBytes != null) {
            final compressedFile = File(targetPath);
            await compressedFile.writeAsBytes(compressedBytes);
            compressedImage = XFile(targetPath);
          }
        }
      }

      final imageUrl = await CloudinaryService.uploadImage(
        compressedImage, 
        folder: 'news/images'
      );

      if (imageUrl != null) {
        setState(() {
          _selectedImageUrl = imageUrl;
          _selectedPDFUrl = null;
          _selectedFileName = null;
          _selectedFileSize = null;
          _isUploading = false;
          _localPDFFileName = null;
        });
        
        _createNewsAnimController.forward().then((_) {
          _createNewsAnimController.reverse();
        });
        
        _showEnhancedSnackBar(
          "🎉 Image attached successfully! Ready to publish.",
          Colors.green,
          icon: Icons.check_circle_rounded,
          duration: 3,
        );
        
        HapticFeedback.mediumImpact();
      } else {
        setState(() {
          _isUploading = false;
          _attachmentType = null;
          _localImageFile = null;
        });
        _showEnhancedSnackBar(
          "❌ Failed to upload image. Please try again.",
          Colors.red,
          icon: Icons.error_rounded,
        );
      }
    } catch (e) {
      setState(() {
        _isUploading = false;
        _attachmentType = null;
        _localImageFile = null;
      });
      _showEnhancedSnackBar(
        "⚠️ Error uploading image: ${e.toString()}",
        Colors.red,
        icon: Icons.error_rounded,
      );
      debugPrint('News image upload error: $e');
    }
  }

  // ENHANCED: Document upload with loading state preview
  Future<void> _pickPDFFile() async {
    try {
      setState(() {
        _isUploading = true;
        _attachmentType = 'pdf';
        _localPDFFileName = null;
      });

      _showEnhancedSnackBar(
        "📄 Selecting document...",
        Colors.blue,
        icon: Icons.folder_rounded,
        duration: 2,
      );

      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'doc', 'docx', 'txt', 'ppt', 'pptx', 'xlsx', 'xls'],
        allowMultiple: false,
        withData: true,
        compressionQuality: 30,
      );

      if (result != null && result.files.isNotEmpty) {
        PlatformFile file = result.files.first;
        
        // Show local file info immediately
        setState(() {
          _localPDFFileName = file.name;
          _selectedFileSize = _formatFileSize(file.size);
        });
        
        if (file.size > 25 * 1024 * 1024) {
          setState(() {
            _isUploading = false;
            _attachmentType = null;
            _localPDFFileName = null;
            _selectedFileSize = null;
          });
          _showEnhancedSnackBar(
            "⚠️ File size must be less than 25MB for faster uploads",
            Colors.orange,
            icon: Icons.warning_rounded,
          );
          return;
        }

        _showEnhancedSnackBar(
          "⬆️ Uploading ${file.name}...",
          Colors.blue,
          icon: Icons.cloud_upload_rounded,
          duration: 3,
        );

        final documentData = await CloudinaryService.uploadDocument(
          file,
          folder: 'news/documents'
        );
        
        if (documentData != null && documentData['url'] != null) {
          setState(() {
            _selectedPDFUrl = documentData['url']!;
            _selectedFileName = documentData['originalFilename'] ?? file.name;
            _selectedFileSize = _formatFileSize(file.size);
            _selectedImageUrl = null;
            _isUploading = false;
            _localImageFile = null;
          });

          _createNewsAnimController.forward().then((_) {
            _createNewsAnimController.reverse();
          });

          _showEnhancedSnackBar(
            "🎉 Document attached successfully! Ready to publish.",
            Colors.green,
            icon: Icons.check_circle_rounded,
            duration: 3,
          );
          
          HapticFeedback.mediumImpact();
        } else {
          setState(() {
            _isUploading = false;
            _attachmentType = null;
            _localPDFFileName = null;
            _selectedFileSize = null;
          });
          _showEnhancedSnackBar(
            "❌ Failed to upload document. Please try again.",
            Colors.red,
            icon: Icons.error_rounded,
          );
        }
      } else {
        setState(() {
          _isUploading = false;
          _attachmentType = null;
          _localPDFFileName = null;
        });
      }
    } catch (e) {
      setState(() {
        _isUploading = false;
        _attachmentType = null;
        _localPDFFileName = null;
        _selectedFileSize = null;
      });
      _showEnhancedSnackBar(
        "⚠️ Error uploading document: ${e.toString()}",
        Colors.red,
        icon: Icons.error_rounded,
      );
      debugPrint('Document upload error: $e');
    }
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  void _removeAttachment() {
    setState(() {
      _selectedImageUrl = null;
      _selectedPDFUrl = null;
      _selectedFileName = null;
      _selectedFileSize = null;
      _attachmentType = null;
      _localImageFile = null;
      _localPDFFileName = null;
    });
    
    _showEnhancedSnackBar(
      "🗑️ Attachment removed",
      Colors.orange,
      icon: Icons.delete_rounded,
    );
  }

  // Enhanced snackbar functionality
  void _showEnhancedSnackBar(
    String message,
    Color backgroundColor, {
    IconData? icon,
    int duration = 3,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            if (icon != null) ...[
              Icon(icon, color: Colors.white, size: 20),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: backgroundColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        margin: const EdgeInsets.all(16),
        duration: Duration(seconds: duration),
        elevation: 6,
      ),
    );
  }

  // Build empty state
  Widget _buildEmptyState() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.blue.withOpacity(0.1),
                    Colors.blue.withOpacity(0.05),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(100),
              ),
              child: Icon(
                Icons.newspaper_outlined,
                size: 64,
                color: Colors.blue[400],
              ),
            ),
            const SizedBox(height: 24),
            Text(
              "No News Available",
              style: AppTheme.lightTheme.textTheme.headlineSmall?.copyWith(
                color: Colors.grey[800],
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                "There are currently no news articles available. Check back later for updates from the college administration.",
                style: AppTheme.lightTheme.textTheme.bodyLarge?.copyWith(
                  color: Colors.grey[600],
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 24),
            if (_isAuthority) ...[
              ElevatedButton.icon(
                onPressed: _addNewsDialog,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text("Create First News"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue[400],
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25),
                  ),
                  elevation: 4,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // **ENHANCED**: Build news card with INLINE PDF/document display
  Widget _buildNewsCard(QueryDocumentSnapshot newsDoc) {
    final news = newsDoc.data() as Map<String, dynamic>;
    final newsAuthorName = news['authorName'] ?? 'Authority';
    final createdAt = news['createdAt'];
    final category = news['category'] ?? 'General';
    final isImportant = news['isImportant'] ?? false;
    final isUrgent = news['isUrgent'] ?? false;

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
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        elevation: isUrgent || isImportant ? 4 : 2,
        shadowColor: isUrgent 
            ? Colors.red.withOpacity(0.3)
            : isImportant 
                ? Colors.orange.withOpacity(0.3)
                : Colors.black.withOpacity(0.1),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _showNewsDetail(news, newsDoc.id),
          child: Container(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header with category and time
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
                    if (isUrgent) ...[ 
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
                    if (isImportant) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.orange,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'IMPORTANT',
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
                
                // Content section with media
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
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    
                    // Show images in sidebar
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
                                    child: SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        color: AppTheme.lightTheme.primaryColor,
                                        strokeWidth: 2,
                                      ),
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
                    ],
                  ],
                ),
                
                // **NEW**: INLINE PDF/Document Display (like WhatsApp)
                if (news['pdfUrl'] != null && news['pdfUrl'].toString().isNotEmpty) ...[
                  const SizedBox(height: 16),
                  _buildInlineDocumentCard(news),
                ],
                
                const SizedBox(height: 16),
                
                // Author info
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
      ),
    );
  }

  // **NEW**: WhatsApp-style inline document card
  Widget _buildInlineDocumentCard(Map<String, dynamic> news) {
    final pdfUrl = news['pdfUrl']?.toString() ?? '';
    final fileName = news['pdfName']?.toString() ?? 'Document.pdf';
    final fileSize = news['fileSize']?.toString() ?? '';
    
    // Get file extension for proper icon and color
    final extension = _getFileExtension(fileName);
    final fileIcon = _getDocumentIcon(extension);
    final fileColor = _getDocumentColor(extension);
    
    return GestureDetector(
      onTap: () => _openDocument(pdfUrl),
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
            // Document icon with background
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [fileColor.withOpacity(0.2), fileColor.withOpacity(0.1)],
                ),
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: fileColor.withOpacity(0.2),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Icon(
                fileIcon,
                color: fileColor,
                size: 28,
              ),
            ),
            
            const SizedBox(width: 16),
            
            // Document details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // File type badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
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
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 8),
                  
                  // File name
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
                  
                  // File description and size
                  Text(
                    '${_getFileDescription(extension)}${fileSize.isNotEmpty ? ' • $fileSize' : ''}',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                  
                  const SizedBox(height: 10),
                  
                  // Action buttons row
                  Row(
                    children: [
                      // View button
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Colors.blue[100]!, Colors.blue[50]!],
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.visibility_rounded, size: 12, color: Colors.blue[600]),
                            const SizedBox(width: 4),
                            Text(
                              'View',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.blue[600],
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      
                      const SizedBox(width: 8),
                      
                      // Download button
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Colors.green[100]!, Colors.green[50]!],
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.download_rounded, size: 12, color: Colors.green[600]),
                            const SizedBox(width: 4),
                            Text(
                              'Download',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.green[600],
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            
            // Arrow indicator
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(15),
              ),
              child: Icon(
                Icons.arrow_forward_ios_rounded,
                color: Colors.grey[600],
                size: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Helper methods for document handling
  String _getFileExtension(String fileName) {
    if (fileName.contains('.')) {
      return fileName.split('.').last.toLowerCase();
    }
    return 'pdf'; // Default
  }

  IconData _getDocumentIcon(String extension) {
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

  Color _getDocumentColor(String extension) {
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

  String _getFileDescription(String extension) {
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

  // Open document in external app
  Future<void> _openDocument(String documentUrl) async {
    try {
      final Uri uri = Uri.parse(documentUrl);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        _showEnhancedSnackBar(
          "❌ Unable to open document",
          Colors.red,
          icon: Icons.error_rounded,
        );
      }
    } catch (e) {
      _showEnhancedSnackBar(
        "⚠️ Error opening document: $e",
        Colors.red,
        icon: Icons.error_rounded,
      );
    }
  }

  // News detail modal 
  void _showNewsDetail(Map<String, dynamic> news, String newsId) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.8,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppTheme.lightTheme.primaryColor, Colors.blue[600]!],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.article_rounded, color: Colors.white, size: 24),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        "News Details",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded, color: Colors.white, size: 24),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        news['title'] ?? "News",
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        news['content'] ?? "",
                        style: const TextStyle(
                          fontSize: 16, 
                          height: 1.6,
                          color: Colors.black87,
                        ),
                      ),
                      if (news['imageUrl'] != null) ...[
                        const SizedBox(height: 20),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.network(
                            news['imageUrl'],
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                height: 200,
                                color: Colors.grey[200],
                                child: const Center(
                                  child: Text("Failed to load image"),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                      if (news['pdfUrl'] != null) ...[
                        const SizedBox(height: 20),
                        _buildInlineDocumentCard(news),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _getCategoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'academic':
        return Icons.school_rounded;
      case 'general':
        return Icons.info_rounded;
      case 'events':
        return Icons.event_rounded;
      case 'internship':
        return Icons.work_rounded;
      case 'announcement':
        return Icons.campaign_rounded;
      default:
        return Icons.article_rounded;
    }
  }

  Color _getCategoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'academic':
        return Colors.indigo[600]!;
      case 'general':
        return Colors.blue[600]!;
      case 'events':
        return Colors.purple[600]!;
      case 'internship':
        return Colors.green[600]!;
      case 'announcement':
        return Colors.red[600]!;
      default:
        return Colors.blue[600]!;
    }
  }

  // COMPLETE: Create news dialog with ALL media functions
  void _addNewsDialog() {
    _titleController.clear();
    _contentController.clear();
    _selectedCategory = 'academic';
    _isImportant = false;
    _isUrgent = false;
    _removeAttachment();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: StatefulBuilder(
          builder: (context, setDialogState) => AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.9,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.2),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Enhanced Header with gradient
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppTheme.lightTheme.primaryColor,
                        AppTheme.lightTheme.primaryColor.withOpacity(0.8),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(24),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(
                          Icons.create_rounded,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              "Create News",
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              "Share important updates with everyone",
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.white.withOpacity(0.8),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: () => Navigator.pop(context),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            child: const Icon(
                              Icons.close_rounded,
                              color: Colors.white,
                              size: 24,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                
                // Content with enhanced styling
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildEnhancedInputField(
                          controller: _titleController,
                          label: "News Title",
                          hint: "Enter a compelling headline that grabs attention...",
                          icon: Icons.title_rounded,
                          maxLines: 2,
                        ),
                        const SizedBox(height: 24),
                        
                        _buildEnhancedInputField(
                          controller: _contentController,
                          label: "News Content",
                          hint: "Write detailed news content. Include all important information...",
                          icon: Icons.article_rounded,
                          maxLines: 6,
                        ),
                        const SizedBox(height: 24),
                        
                        _buildEnhancedCategorySelector(setDialogState),
                        const SizedBox(height: 24),

                        _buildEnhancedPriorityTags(setDialogState),
                        const SizedBox(height: 24),
                        
                        _buildEnhancedAttachmentSection(setDialogState),
                      ],
                    ),
                  ),
                ),
                
                // Enhanced Action Buttons
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.grey[50],
                    border: Border(
                      top: BorderSide(color: Colors.grey[200]!),
                    ),
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(24),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.cancel_outlined, size: 18),
                          label: const Text("Cancel"),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            side: BorderSide(color: Colors.grey[300]!),
                            foregroundColor: Colors.grey[700],
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        flex: 2,
                        child: ScaleTransition(
                          scale: Tween<double>(begin: 1.0, end: 0.95).animate(
                            CurvedAnimation(
                              parent: _createNewsAnimController,
                              curve: Curves.easeInOut,
                            ),
                          ),
                          child: ElevatedButton.icon(
                            onPressed: _canPublish() && !_isUploading
                                ? () async {
                                    await _addNews();
                                    if (mounted) Navigator.pop(context);
                                  }
                                : null,
                            icon: _isUploading
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                    ),
                                  )
                                : const Icon(Icons.publish_rounded, size: 18),
                            label: Text(
                              _isUploading ? "Publishing..." : "Publish News",
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.lightTheme.primaryColor,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              elevation: 4,
                              shadowColor: AppTheme.lightTheme.primaryColor.withOpacity(0.3),
                            ),
                          ),
                        ),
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

  Widget _buildEnhancedInputField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.lightTheme.primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                icon,
                size: 20,
                color: AppTheme.lightTheme.primaryColor,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[800],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: TextField(
            controller: controller,
            maxLines: maxLines,
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: TextStyle(
                color: Colors.grey[400],
                fontSize: 15,
              ),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: Colors.grey[200]!),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: Colors.grey[200]!),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(
                  color: AppTheme.lightTheme.primaryColor,
                  width: 2,
                ),
              ),
              contentPadding: const EdgeInsets.all(20),
            ),
            style: const TextStyle(fontSize: 16),
          ),
        ),
      ],
    );
  }

  Widget _buildEnhancedCategorySelector(StateSetter setDialogState) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.category_rounded,
                size: 20,
                color: Colors.blue[600],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                "Category",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[800],
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.blue[100],
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                "Default: Academic",
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue[800],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey[200]!),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _selectedCategory,
              isExpanded: true,
              icon: Icon(
                Icons.keyboard_arrow_down_rounded,
                color: AppTheme.lightTheme.primaryColor,
                size: 24,
              ),
              items: _categories.map((category) {
                return DropdownMenuItem(
                  value: category,
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: _getCategoryColor(category).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          _getCategoryIcon(category),
                          size: 18,
                          color: _getCategoryColor(category),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          category.toUpperCase(),
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: category == 'academic' && _selectedCategory == 'academic' 
                                ? Colors.blue[700] 
                                : Colors.black87,
                          ),
                        ),
                      ),
                      if (category == 'academic') ...[
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.blue[100],
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'DEFAULT',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color: Colors.blue[800],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              }).toList(),
              onChanged: (value) {
                setDialogState(() {
                  _selectedCategory = value!;
                });
                HapticFeedback.lightImpact();
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEnhancedPriorityTags(StateSetter setDialogState) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.flag_rounded,
                size: 20,
                color: Colors.orange[600],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              "Priority Tags",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey[800],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: () {
                  setDialogState(() {
                    _isImportant = !_isImportant;
                  });
                  HapticFeedback.lightImpact();
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: _isImportant ? Colors.orange[50] : Colors.grey[50],
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: _isImportant ? Colors.orange[300]! : Colors.grey[200]!,
                      width: _isImportant ? 2 : 1,
                    ),
                    boxShadow: _isImportant ? [
                      BoxShadow(
                        color: Colors.orange.withOpacity(0.2),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ] : null,
                  ),
                  child: Column(
                    children: [
                      Icon(
                        _isImportant ? Icons.priority_high_rounded : Icons.priority_high_outlined,
                        color: _isImportant ? Colors.orange[600] : Colors.grey[500],
                        size: 28,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        "Important",
                        style: TextStyle(
                          color: _isImportant ? Colors.orange[700] : Colors.grey[600],
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Icon(
                        _isImportant ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
                        color: _isImportant ? Colors.orange[600] : Colors.grey[400],
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: GestureDetector(
                onTap: () {
                  setDialogState(() {
                    _isUrgent = !_isUrgent;
                  });
                  HapticFeedback.lightImpact();
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: _isUrgent ? Colors.red[50] : Colors.grey[50],
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: _isUrgent ? Colors.red[300]! : Colors.grey[200]!,
                      width: _isUrgent ? 2 : 1,
                    ),
                    boxShadow: _isUrgent ? [
                      BoxShadow(
                        color: Colors.red.withOpacity(0.2),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ] : null,
                  ),
                  child: Column(
                    children: [
                      Icon(
                        _isUrgent ? Icons.warning_rounded : Icons.warning_outlined,
                        color: _isUrgent ? Colors.red[600] : Colors.grey[500],
                        size: 28,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        "Urgent",
                        style: TextStyle(
                          color: _isUrgent ? Colors.red[700] : Colors.grey[600],
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Icon(
                        _isUrgent ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
                        color: _isUrgent ? Colors.red[600] : Colors.grey[400],
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ENHANCED: COMPLETE ATTACHMENT SECTION WITH LOADING STATES
  Widget _buildEnhancedAttachmentSection(StateSetter setDialogState) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.purple.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.attach_file_rounded,
                size: 20,
                color: Colors.purple[600],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                "Media Attachments",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[800],
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                "Optional",
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey[600],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        
        // Show successfully attached image
        if (_selectedImageUrl != null) ...[ 
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.green[300]!, width: 2),
              boxShadow: [
                BoxShadow(
                  color: Colors.green.withOpacity(0.1),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.network(
                    _selectedImageUrl!,
                    width: double.infinity,
                    height: 200,
                    fit: BoxFit.cover,
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return Container(
                        height: 200,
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
                        height: 200,
                        color: Colors.red[50],
                        child: const Center(
                          child: Text("Failed to load image"),
                        ),
                      );
                    },
                  ),
                ),
                Positioned(
                  top: 12,
                  right: 12,
                  child: GestureDetector(
                    onTap: () {
                      setDialogState(() => _removeAttachment());
                      HapticFeedback.mediumImpact();
                    },
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.7),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Icon(Icons.close_rounded, color: Colors.white, size: 18),
                    ),
                  ),
                ),
                Positioned(
                  top: 12,
                  left: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.green[600],
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.check_circle_rounded, color: Colors.white, size: 16),
                        SizedBox(width: 6),
                        Text(
                          "Image Attached",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ] 
        // Show successfully attached document
        else if (_selectedPDFUrl != null) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.green[50],
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.green[300]!, width: 2),
              boxShadow: [
                BoxShadow(
                  color: Colors.green.withOpacity(0.1),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.green[100],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    _getDocumentIcon(_getFileExtension(_selectedFileName ?? '')),
                    color: Colors.green[600],
                    size: 32,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.check_circle_rounded, color: Colors.green[600], size: 18),
                          const SizedBox(width: 8),
                          Text(
                            "Document Attached",
                            style: TextStyle(
                              color: Colors.green[700],
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _selectedFileName ?? 'Document',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: Colors.black87,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Document${_selectedFileSize != null ? ' • $_selectedFileSize' : ''}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () {
                    setDialogState(() => _removeAttachment());
                    HapticFeedback.mediumImpact();
                  },
                  icon: Icon(Icons.close_rounded, color: Colors.green[600]),
                ),
              ],
            ),
          ),
        ] 
        // Show loading state with preview
        else if (_isUploading) ...[
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.blue[50],
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.blue[200]!, width: 2),
            ),
            child: Column(
              children: [
                // Show image preview while uploading
                if (_attachmentType == 'image' && _localImageFile != null && !kIsWeb) ...[
                  Stack(
                    children: [
                      ClipRRect(
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
                        child: Image.file(
                          _localImageFile!,
                          width: double.infinity,
                          height: 200,
                          fit: BoxFit.cover,
                        ),
                      ),
                      // Overlay with loading indicator
                      Positioned.fill(
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.4),
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const SizedBox(
                                width: 50,
                                height: 50,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 4,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.6),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Text(
                                  "Uploading image...",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ]
                // Show document info while uploading
                else if (_attachmentType == 'pdf' && _localPDFFileName != null) ...[
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.blue[100],
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            _getDocumentIcon(_getFileExtension(_localPDFFileName!)),
                            color: Colors.blue[600],
                            size: 32,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _localPDFFileName!,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: Colors.black87,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _selectedFileSize ?? 'Calculating...',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(
                          width: 30,
                          height: 30,
                          child: CircularProgressIndicator(
                            color: Colors.blue[600],
                            strokeWidth: 3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ] 
                // Generic loading state
                else ...[
                  Padding(
                    padding: const EdgeInsets.all(40),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 50,
                          height: 50,
                          child: CircularProgressIndicator(
                            color: AppTheme.lightTheme.primaryColor,
                            strokeWidth: 4,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _attachmentType == 'image' 
                              ? "Uploading image..." 
                              : "Uploading document...",
                          style: TextStyle(
                            color: Colors.blue[700],
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "Please wait",
                          style: TextStyle(
                            color: Colors.blue[500],
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ] 
        // Show attachment options
        else ...[
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _pickImage(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt_rounded, size: 20),
                  label: const Text("Camera"),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    side: BorderSide(color: Colors.grey[300]!),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _pickImage(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_rounded, size: 20),
                  label: const Text("Gallery"),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    side: BorderSide(color: Colors.grey[300]!),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _pickPDFFile,
              icon: const Icon(Icons.attach_file_rounded, size: 20),
              label: const Text("Attach Document"),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                side: BorderSide(color: Colors.grey[300]!),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _addNews() async {
    if (!_canPublish()) return;

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      _showEnhancedSnackBar(
        "📤 Publishing news...",
        Colors.blue,
        icon: Icons.cloud_upload_rounded,
        duration: 2,
      );

      final newsData = <String, dynamic>{
        'title': _titleController.text.trim(),
        'content': _contentController.text.trim(),
        'category': _selectedCategory,
        'isImportant': _isImportant,
        'isUrgent': _isUrgent,
        'authorId': user.uid,
        'authorName': user.displayName ?? 'Authority',
        'createdAt': FieldValue.serverTimestamp(),
      };

      if (_selectedImageUrl != null && _selectedImageUrl!.isNotEmpty) {
        newsData['imageUrl'] = _selectedImageUrl!;
      }
      
      if (_selectedPDFUrl != null && _selectedPDFUrl!.isNotEmpty) {
        newsData['pdfUrl'] = _selectedPDFUrl!;
        if (_selectedFileName != null) newsData['pdfName'] = _selectedFileName!;
        if (_selectedFileSize != null) newsData['fileSize'] = _selectedFileSize!;
      }

      await FirebaseFirestore.instance.collection('news').add(newsData);
      
      _showEnhancedSnackBar(
        "🎉 News published successfully!",
        Colors.green,
        icon: Icons.publish_rounded,
        duration: 3,
      );
      
      _titleController.clear();
      _contentController.clear();
      _removeAttachment();
      
      HapticFeedback.heavyImpact();
      
    } catch (e) {
      _showEnhancedSnackBar(
        "❌ Error publishing news: ${e.toString()}",
        Colors.red,
        icon: Icons.error_rounded,
        duration: 4,
      );
      debugPrint('Error adding news: $e');
    }
  }

  bool _canPublish() {
    return _titleController.text.trim().isNotEmpty && 
           _contentController.text.trim().isNotEmpty;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Row(
          children: [
            Text(
              "📰 College News",
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppTheme.lightTheme.primaryColor,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () {
              _refreshAnimController.forward(from: 0);
              setState(() {});
              HapticFeedback.mediumImpact();
            },
            icon: RotationTransition(
              turns: _refreshAnimController,
              child: Icon(
                Icons.refresh_rounded,
                color: AppTheme.lightTheme.primaryColor,
              ),
            ),
            tooltip: 'Refresh news',
          ),
        ],
      ),
      body: Column(
        children: [
          _buildFilterSection(),
          
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                _refreshAnimController.forward(from: 0);
                setState(() {});
                await Future.delayed(const Duration(milliseconds: 300));
                HapticFeedback.mediumImpact();
              },
              color: AppTheme.lightTheme.primaryColor,
              backgroundColor: Colors.white,
              child: StreamBuilder<QuerySnapshot>(
                stream: _getFilteredNewsStream(),
                builder: (ctx, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 50,
                            height: 50,
                            child: CircularProgressIndicator(
                              color: AppTheme.lightTheme.primaryColor,
                              strokeWidth: 3,
                            ),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            "Loading news...",
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  if (snapshot.hasError) {
                    debugPrint('News stream error: ${snapshot.error}');
                    return _buildEmptyState();
                  }

                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return _buildEmptyState();
                  }

                  var newsDocs = snapshot.data!.docs;
                  
                  // Client-side filtering for Recent filter
                  if (_selectedFilter == 'Recent') {
                    final sevenDaysAgo = DateTime.now().subtract(const Duration(days: 7));
                    newsDocs = newsDocs.where((doc) {
                      final data = doc.data() as Map<String, dynamic>;
                      final createdAt = data['createdAt'];
                      if (createdAt is Timestamp) {
                        return createdAt.toDate().isAfter(sevenDaysAgo);
                      }
                      return false;
                    }).toList();
                    
                    if (newsDocs.isEmpty) {
                      return _buildEmptyState();
                    }
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: newsDocs.length,
                    itemBuilder: (ctx, index) {
                      return _buildNewsCard(newsDocs[index]);
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: _isAuthority
          ? FloatingActionButton(
              backgroundColor: AppTheme.lightTheme.primaryColor,
              foregroundColor: Colors.white,
              onPressed: _addNewsDialog,
              elevation: 8,
              child: const Icon(Icons.add_rounded, size: 28),
            )
          : null,
    );
  }
}

class FilterOption {
  final String key;
  final String label;
  final IconData icon;
  final Color color;

  const FilterOption({
    required this.key,
    required this.label,
    required this.icon,
    required this.color,
  });
}
