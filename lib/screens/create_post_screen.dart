import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:aapno_college/app_theme.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path_provider/path_provider.dart';
import '../services/cloudinary_service.dart';
import 'dart:io';

class CreatePostScreen extends StatefulWidget {
  final String role;
  const CreatePostScreen({super.key, required this.role});

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> with TickerProviderStateMixin {
  final TextEditingController _contentController = TextEditingController();
  bool _isPosting = false;
  String? _userName;
  String? _userRole;
  bool _isLoading = true;
  
  // Media functionality variables
  String? _selectedImageUrl;
  String? _selectedPDFUrl;
  String? _selectedFileName;
  String? _selectedFileSize;
  String? _attachmentType;
  bool _isUploading = false;
  
  // Animation controllers
  late AnimationController _uploadAnimationController;
  late Animation<double> _uploadAnimation;

  @override
  void initState() {
    super.initState();
    _fetchUserData();
    _contentController.addListener(() {
      setState(() {});
    });
    
    // Initialize animation controller
    _uploadAnimationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _uploadAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _uploadAnimationController,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void dispose() {
    _contentController.dispose();
    _uploadAnimationController.dispose();
    super.dispose();
  }

  Future<void> _fetchUserData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() => _isLoading = false);
      return;
    }

    try {
      final userDoc = await FirebaseFirestore.instance
          .collection("users")
          .doc(user.uid)
          .get();
      
      if (userDoc.exists) {
        final data = userDoc.data() as Map<String, dynamic>;
        setState(() {
          _userName = data['name'] ?? user.displayName ?? "Anonymous";
          _userRole = data['role'] ?? widget.role ?? "student";
          _isLoading = false;
        });
      } else {
        await FirebaseFirestore.instance.collection("users").doc(user.uid).set({
          'uid': user.uid,
          'name': user.displayName ?? "Anonymous",
          'email': user.email ?? "",
          'role': "student",
          'college': "",
          'createdAt': FieldValue.serverTimestamp(),
          'profilePicture': "",
        });
        
        setState(() {
          _userName = user.displayName ?? "Anonymous";
          _userRole = "student";
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("Error fetching user data: $e");
      setState(() {
        _userName = FirebaseAuth.instance.currentUser?.displayName ?? "Anonymous";
        _userRole = widget.role;
        _isLoading = false;
      });
    }
  }

  // OPTIMIZED: Ultra-fast image upload with aggressive optimization
  Future<void> _pickImage(ImageSource source) async {
    if (_userRole != "student") return;

    setState(() {
      _isUploading = true;
      _attachmentType = 'image';
    });
    
    _uploadAnimationController.forward();

    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: source,
        maxWidth: 1280,
        maxHeight: 1280,
        imageQuality: 70,
        requestFullMetadata: false,
      );

      if (image == null) {
        setState(() {
          _isUploading = false;
          _attachmentType = null;
        });
        _uploadAnimationController.reset();
        return;
      }

      // OPTIMIZED: Parallel processing and smart compression
      XFile compressedImage = image;
      
      if (!kIsWeb) {
        // Mobile optimization: Aggressive compression
        final File originalFile = File(image.path);
        final int originalSize = await originalFile.length();
        
        debugPrint('Original image size: ${(originalSize / 1024 / 1024).toStringAsFixed(2)} MB');

        // Compress even smaller files for speed
        if (originalSize > 300 * 1024) {
          final dir = await getTemporaryDirectory();
          final targetPath = '${dir.path}/opt_${DateTime.now().millisecondsSinceEpoch}.jpg';
          
          // ULTRA-FAST compression settings
          final compressedBytes = await FlutterImageCompress.compressWithFile(
            image.path,
            minWidth: 720,
            minHeight: 720,
            quality: 60,
            format: CompressFormat.jpeg,
            keepExif: false,
            autoCorrectionAngle: false,
          );

          if (compressedBytes != null) {
            final compressedFile = File(targetPath);
            await compressedFile.writeAsBytes(compressedBytes);
            compressedImage = XFile(targetPath);
            
            final compressedSize = compressedBytes.length;
            debugPrint('Compressed image size: ${(compressedSize / 1024 / 1024).toStringAsFixed(2)} MB');
            debugPrint('Compression ratio: ${((originalSize - compressedSize) / originalSize * 100).toStringAsFixed(1)}%');
          }
        }
      } else {
        debugPrint('Web platform: using browser optimization');
      }

      // CORRECTED: Simple CloudinaryService call
      final imageUrl = await CloudinaryService.uploadImage(
        compressedImage, 
        folder: 'posts/images',
      );

      if (imageUrl != null) {
        setState(() {
          _selectedImageUrl = imageUrl;
          _selectedPDFUrl = null;
          _selectedFileName = null;
          _selectedFileSize = null;
          _isUploading = false;
        });

        _uploadAnimationController.reset();
        _showSnackBar("Image uploaded successfully!", Colors.green);
      } else {
        setState(() {
          _isUploading = false;
          _attachmentType = null;
        });
        _uploadAnimationController.reset();
        _showSnackBar("Failed to upload image. Please try again.", Colors.red);
      }
    } catch (e) {
      setState(() {
        _isUploading = false;
        _attachmentType = null;
      });
      _uploadAnimationController.reset();
      _showSnackBar("Error uploading image: $e", Colors.red);
      debugPrint("Image upload error: $e");
    }
  }

  // OPTIMIZED: Ultra-fast document upload
  Future<void> _pickPDFFile() async {
    if (_userRole != "student") return;

    try {
      setState(() {
        _isUploading = true;
        _attachmentType = 'pdf';
      });
      
      _uploadAnimationController.forward();

      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'doc', 'docx', 'txt', 'ppt', 'pptx', 'xlsx', 'xls'],
        allowMultiple: false,
        withData: true,
        compressionQuality: 30,
      );

      if (result != null && result.files.isNotEmpty) {
        PlatformFile file = result.files.first;
        
        // OPTIMIZED: Reduced file size limit for faster uploads
        if (file.size > 25 * 1024 * 1024) {
          setState(() {
            _isUploading = false;
            _attachmentType = null;
          });
          _uploadAnimationController.reset();
          _showSnackBar("File size must be less than 25MB for faster uploads", Colors.red);
          return;
        }

        // CORRECTED: Simple CloudinaryService call
        final documentData = await CloudinaryService.uploadDocument(
          file,
          folder: 'posts/documents',
        );
        
        if (documentData != null && documentData['url'] != null) {
          setState(() {
            _selectedPDFUrl = documentData['url']!;
            _selectedFileName = documentData['originalFilename'] ?? file.name;
            _selectedFileSize = _formatFileSize(file.size);
            _selectedImageUrl = null;
            _isUploading = false;
          });

          _uploadAnimationController.reset();
          _showSnackBar("Document uploaded successfully!", Colors.green);
        } else {
          setState(() {
            _isUploading = false;
            _attachmentType = null;
          });
          _uploadAnimationController.reset();
          _showSnackBar("Failed to upload document. Please try again.", Colors.red);
        }
      } else {
        setState(() {
          _isUploading = false;
          _attachmentType = null;
        });
        _uploadAnimationController.reset();
      }
    } catch (e) {
      setState(() {
        _isUploading = false;
        _attachmentType = null;
      });
      _uploadAnimationController.reset();
      _showSnackBar("Error uploading document: $e", Colors.red);
      debugPrint("Document upload error: $e");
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
    });
    _uploadAnimationController.reset();
  }

  void _showAttachmentPicker() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.all(20),
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.6,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle bar
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            
            Text(
              "Add Attachment",
              style: AppTheme.lightTheme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "Choose how you want to add media to your post",
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            
            // Image options
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildAttachmentButton(
                  icon: Icons.camera_alt_rounded,
                  label: "Camera",
                  subtitle: "Take a photo",
                  color: Colors.blue,
                  onTap: () {
                    Navigator.pop(context);
                    _pickImage(ImageSource.camera);
                  },
                ),
                _buildAttachmentButton(
                  icon: Icons.photo_library_rounded,
                  label: "Gallery",
                  subtitle: "Choose photo",
                  color: Colors.green,
                  onTap: () {
                    Navigator.pop(context);
                    _pickImage(ImageSource.gallery);
                  },
                ),
              ],
            ),
            
            const SizedBox(height: 20),
            
            // Document option
            GestureDetector(
              onTap: () {
                Navigator.pop(context);
                _pickPDFFile();
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.purple.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.purple.withOpacity(0.2),
                    width: 1.5,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.purple.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.attach_file_rounded,
                        size: 24,
                        color: Colors.purple,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Attach Document",
                            style: TextStyle(
                              color: Colors.purple,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            "PDF, DOC, PPT, XLS (max 25MB)",
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.arrow_forward_ios,
                      color: Colors.purple,
                      size: 16,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAttachmentButton({
    required IconData icon,
    required String label,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 120,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: color.withOpacity(0.2),
            width: 1.5,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                size: 24,
                color: color,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 11,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  // OPTIMIZED: Fast post creation with minimal validation
  Future<void> _createPost() async {
    final user = FirebaseAuth.instance.currentUser;
    final content = _contentController.text.trim();

    // Quick validation
    if (user == null || content.isEmpty || _userRole != "student") {
      _showSnackBar(
        user == null ? "You must be logged in to post!" :
        content.isEmpty ? "Please enter some content!" :
        "Only students can create posts.",
        Colors.red
      );
      return;
    }

    if (content.length > 5000) {
      _showSnackBar("Post content is too long (max 5000 characters)", Colors.red);
      return;
    }

    setState(() => _isPosting = true);

    try {
      final postData = <String, dynamic>{
        'content': content,
        'authorId': user.uid,
        'authorName': _userName ?? user.displayName ?? "Anonymous",
        'timestamp': FieldValue.serverTimestamp(),
        'likesCount': 0,
        'commentsCount': 0,
        'role': _userRole ?? "student",
        'upvotes': 0,
        'downvotes': 0,
        'netVotes': 0,
        'totalVotes': 0,
        'createdAt': DateTime.now().toIso8601String(),
        'lastModified': FieldValue.serverTimestamp(),
        'version': 1,
      };

      // Optimized attachment handling
      if (_selectedImageUrl != null && _selectedImageUrl!.isNotEmpty) {
        postData['imageUrl'] = _selectedImageUrl!;
        postData['attachmentType'] = 'image';
      } else if (_selectedPDFUrl != null && _selectedPDFUrl!.isNotEmpty) {
        postData['pdfUrl'] = _selectedPDFUrl!;
        postData['attachmentType'] = 'document';
        
        if (_selectedFileName != null && _selectedFileName!.isNotEmpty) {
          postData['pdfName'] = _selectedFileName!;
        }
        
        if (_selectedFileSize != null && _selectedFileSize!.isNotEmpty) {
          postData['fileSize'] = _selectedFileSize!;
        }
      }

      // OPTIMIZED: Single batch write
      await FirebaseFirestore.instance.collection('posts').add(postData);
      
      _contentController.clear();
      _removeAttachment();
      
      if (mounted) {
        _showSnackBar("Post created successfully!", Colors.green);
        Navigator.pop(context, true);
      }
    } catch (e) {
      debugPrint("Error creating post: $e");
      if (mounted) {
        _showSnackBar("Failed to create post. Please try again.", Colors.red);
      }
    } finally {
      if (mounted) setState(() => _isPosting = false);
    }
  }

  void _showSnackBar(String message, Color backgroundColor) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              backgroundColor == Colors.green ? Icons.check_circle : Icons.error,
              color: Colors.white,
              size: 20,
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: backgroundColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 2),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  // Helper method to get file icon based on extension
  IconData _getFileIcon(String fileName) {
    final extension = fileName.toLowerCase().split('.').last;
    switch (extension) {
      case 'pdf':
        return Icons.picture_as_pdf;
      case 'doc':
      case 'docx':
        return Icons.description;
      case 'ppt':
      case 'pptx':
        return Icons.slideshow;
      case 'xls':
      case 'xlsx':
        return Icons.table_chart;
      case 'txt':
        return Icons.text_snippet;
      default:
        return Icons.attach_file;
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final isStudent = _userRole == "student";

    if (_isLoading) {
      return Scaffold(
        backgroundColor: AppTheme.lightTheme.scaffoldBackgroundColor,
        appBar: AppBar(
          backgroundColor: AppTheme.lightTheme.appBarTheme.backgroundColor,
          elevation: 0,
          title: const Text("Create Post"),
          centerTitle: true,
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.lightTheme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: AppTheme.lightTheme.appBarTheme.backgroundColor,
        elevation: 0,
        title: const Text(
          "Create Post",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        actions: [
          if (isStudent)
            TextButton(
              onPressed: (_isPosting || _contentController.text.trim().isEmpty || _isUploading)
                  ? null
                  : _createPost,
              child: Text(
                _isPosting ? "Posting..." : "Post",
                style: TextStyle(
                  color: (_contentController.text.trim().isNotEmpty && !_isUploading && !_isPosting)
                      ? AppTheme.lightTheme.primaryColor
                      : Colors.grey,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // User info section
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: AppTheme.lightTheme.primaryColor,
                          child: Text(
                            (_userName?.substring(0, 1).toUpperCase() ??
                                user?.displayName?.substring(0, 1).toUpperCase() ??
                                "U"),
                            style: const TextStyle(
                              color: Colors.white, 
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _userName ?? user?.displayName ?? "Anonymous",
                                style: AppTheme.lightTheme.textTheme.bodyLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: isStudent ? Colors.blue[100] : Colors.orange[100],
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  (_userRole ?? widget.role).toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: isStudent ? Colors.blue[800] : Colors.orange[800],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    
                    // Non-student warning
                    if (!isStudent)
                      Container(
                        padding: const EdgeInsets.all(16),
                        margin: const EdgeInsets.only(bottom: 20),
                        decoration: BoxDecoration(
                          color: Colors.orange[50],
                          border: Border.all(color: Colors.orange[200]!),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.info_outline, color: Colors.orange[700], size: 22),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                "Only students can create posts in the social feed.",
                                style: TextStyle(
                                  color: Colors.orange[700], 
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    
                    // Content input section
                    Container(
                      decoration: BoxDecoration(
                        color: isStudent 
                          ? Colors.white 
                          : Colors.grey[100],
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: isStudent ? [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 2),
                          ),
                        ] : null,
                        border: Border.all(
                          color: isStudent ? Colors.grey[200]! : Colors.grey[300]!,
                        ),
                      ),
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TextField(
                            controller: _contentController,
                            enabled: isStudent,
                            maxLines: null,
                            minLines: 6,
                            maxLength: 5000,
                            style: AppTheme.lightTheme.textTheme.bodyLarge?.copyWith(
                              color: isStudent ? Colors.black87 : Colors.grey[600],
                              height: 1.5,
                            ),
                            decoration: InputDecoration(
                              border: InputBorder.none,
                              hintText: isStudent
                                  ? "What's on your mind? Share your thoughts, experiences, or ask questions to your college community..."
                                  : "Posting is restricted to students only",
                              hintStyle: TextStyle(
                                color: Colors.grey[500],
                                fontSize: 16,
                              ),
                              counterStyle: TextStyle(
                                color: Colors.grey[500],
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    
                    const SizedBox(height: 20),
                    
                    // OPTIMIZED: Enhanced attachment display section with loading preview
                    if (isStudent) ...[ 
                      // Selected Image Display
                      if (_selectedImageUrl != null) ...[ 
                        Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.grey[300]!),
                          ),
                          child: Stack(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(15),
                                child: Image.network(
                                  _selectedImageUrl!,
                                  width: double.infinity,
                                  height: 250,
                                  fit: BoxFit.cover,
                                  loadingBuilder: (context, child, loadingProgress) {
                                    if (loadingProgress == null) return child;
                                    return Container(
                                      height: 250,
                                      color: Colors.grey[100],
                                      child: Center(
                                        child: Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            CircularProgressIndicator(
                                              color: AppTheme.lightTheme.primaryColor,
                                              strokeWidth: 2,
                                            ),
                                            const SizedBox(height: 8),
                                            Text(
                                              "Loading optimized image...",
                                              style: TextStyle(
                                                color: Colors.grey[600],
                                                fontSize: 12,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                  errorBuilder: (context, error, stackTrace) {
                                    return Container(
                                      height: 250,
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
                                  onTap: _removeAttachment,
                                  child: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withOpacity(0.6),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: const Icon(
                                      Icons.close,
                                      color: Colors.white,
                                      size: 18,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ] 
                      // Selected Document Display
                      else if (_selectedPDFUrl != null) ...[ 
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.purple[50],
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.purple[200]!),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.purple[100],
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(
                                  _getFileIcon(_selectedFileName ?? ''),
                                  color: Colors.purple[600],
                                  size: 32,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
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
                                onPressed: _removeAttachment,
                                icon: Icon(Icons.close, color: Colors.purple[600]),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ]
                      // OPTIMIZED: Faster uploading state
                      else if (_isUploading) ...[ 
                        Container(
                          width: double.infinity,
                          height: 120,
                          decoration: BoxDecoration(
                            color: Colors.grey[50],
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.grey[300]!),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Stack(
                                alignment: Alignment.center,
                                children: [
                                  SizedBox(
                                    width: 50,
                                    height: 50,
                                    child: CircularProgressIndicator(
                                      color: AppTheme.lightTheme.primaryColor,
                                      strokeWidth: 2.5,
                                    ),
                                  ),
                                  Icon(
                                    _attachmentType == 'image' ? Icons.image : Icons.attach_file,
                                    color: AppTheme.lightTheme.primaryColor,
                                    size: 22,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Text(
                                _attachmentType == 'image' 
                                    ? "Optimizing & Uploading..." 
                                    : "Uploading Document...",
                                style: TextStyle(
                                  color: Colors.grey[700],
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                "Fast upload in progress",
                                style: TextStyle(
                                  color: Colors.grey[500],
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                    ],
                  ],
                ),
              ),
            ),
            
            // Bottom section with attachment button and post button
            if (isStudent)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border(
                    top: BorderSide(color: Colors.grey[200]!),
                  ),
                ),
                child: Row(
                  children: [
                    // Add Attachment Button
                    if (_selectedImageUrl == null && _selectedPDFUrl == null && !_isUploading)
                      GestureDetector(
                        onTap: _showAttachmentPicker,
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppTheme.lightTheme.primaryColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppTheme.lightTheme.primaryColor.withOpacity(0.3),
                            ),
                          ),
                          child: Icon(
                            Icons.attach_file_rounded,
                            color: AppTheme.lightTheme.primaryColor,
                            size: 24,
                          ),
                        ),
                      ),
                    
                    const Spacer(),
                    
                    // Character count
                    Text(
                      "${_contentController.text.length}/5000",
                      style: TextStyle(
                        color: _contentController.text.length > 4500 
                            ? Colors.red[600]
                            : Colors.grey[500],
                        fontSize: 12,
                      ),
                    ),
                    
                    const SizedBox(width: 16),
                    
                    // Post Button
                    ElevatedButton(
                      onPressed: (_isPosting || _contentController.text.trim().isEmpty || _isUploading)
                          ? null
                          : _createPost,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: (_contentController.text.trim().isNotEmpty && !_isUploading && !_isPosting)
                            ? AppTheme.lightTheme.primaryColor
                            : Colors.grey[400],
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 2,
                      ),
                      child: _isPosting
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  _selectedImageUrl != null ? Icons.image : 
                                  _selectedPDFUrl != null ? Icons.attach_file : Icons.send,
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  _isUploading ? "Uploading..." : "Post",
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
