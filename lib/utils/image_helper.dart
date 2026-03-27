import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

class ImageHelper {
  static final ImagePicker _picker = ImagePicker();
  
  // ✅ Enhanced image picking with better parameters
  static Future<File?> pickImage({
    required ImageSource source,
    int maxWidth = 1920,
    int maxHeight = 1920,
    int imageQuality = 85,
  }) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        maxWidth: maxWidth.toDouble(),
        maxHeight: maxHeight.toDouble(),
        imageQuality: imageQuality,
      );
      
      if (image != null) {
        return File(image.path);
      }
      return null;
    } catch (e) {
      debugPrint('Error picking image: $e');
      return null;
    }
  }
  
  // ✅ FIXED: Enhanced compression with proper directory handling
  static Future<File?> compressImage(
    File file, {
    int quality = 60,
    int minWidth = 800,
    int minHeight = 800,
    CompressFormat format = CompressFormat.jpeg,
  }) async {
    try {
      // ✅ FIXED: Use getTemporaryDirectory() for better path handling
      final Directory tempDir = await getTemporaryDirectory();
      final String fileName = path.basenameWithoutExtension(file.path);
      final String extension = format == CompressFormat.jpeg ? 'jpg' : 'png';
      final String targetPath = path.join(
        tempDir.path,
        '${fileName}_compressed_${DateTime.now().millisecondsSinceEpoch}.$extension'
      );
      
      // ✅ FIXED: Use compressWithFile for better compatibility
      final Uint8List? compressedBytes = await FlutterImageCompress.compressWithFile(
        file.absolute.path,
        minWidth: minWidth,
        minHeight: minHeight,
        quality: quality,
        format: format,
      );
      
      if (compressedBytes != null) {
        // ✅ FIXED: Create file from bytes instead of using compressAndGetFile
        final File compressedFile = File(targetPath);
        await compressedFile.writeAsBytes(compressedBytes);
        
        // Log compression results
        final int originalSize = await file.length();
        final int compressedSize = compressedBytes.length;
        final double compressionRatio = ((originalSize - compressedSize) / originalSize) * 100;
        
        debugPrint('Image compressed successfully:');
        debugPrint('Original size: ${(originalSize / 1024 / 1024).toStringAsFixed(2)} MB');
        debugPrint('Compressed size: ${(compressedSize / 1024 / 1024).toStringAsFixed(2)} MB');
        debugPrint('Compression ratio: ${compressionRatio.toStringAsFixed(1)}%');
        
        return compressedFile;
      }
      
      return null;
    } catch (e) {
      debugPrint('Error compressing image: $e');
      return null;
    }
  }
  
  // ✅ FIXED: Enhanced upload with better error handling
  static Future<String?> uploadImage(
    File file, 
    String folder, {
    String? customFileName,
    Function(double)? onProgress,
  }) async {
    try {
      // ✅ Check if file exists
      if (!await file.exists()) {
        debugPrint('Error: File does not exist at path: ${file.path}');
        return null;
      }
      
      // Generate unique filename
      final String fileName = customFileName ?? 
          '${DateTime.now().millisecondsSinceEpoch}_${path.basename(file.path)}';
      
      // ✅ FIXED: Clean filename (remove special characters)
      final String cleanFileName = fileName.replaceAll(RegExp(r'[^\w\-_.]+'), '_');
      
      // Create Firebase Storage reference
      final Reference ref = FirebaseStorage.instance
          .ref()
          .child(folder)
          .child(cleanFileName);
      
      // ✅ FIXED: Add metadata for better file handling
      final SettableMetadata metadata = SettableMetadata(
        contentType: 'image/jpeg',
        cacheControl: 'max-age=3600',
      );
      
      // Create upload task with metadata
      final UploadTask uploadTask = ref.putFile(file, metadata);
      
      // Track upload progress
      if (onProgress != null) {
        uploadTask.snapshotEvents.listen(
          (TaskSnapshot snapshot) {
            final double progress = snapshot.bytesTransferred / snapshot.totalBytes;
            onProgress(progress);
          },
          onError: (error) {
            debugPrint('Upload progress error: $error');
          },
        );
      }
      
      // Wait for upload completion
      final TaskSnapshot snapshot = await uploadTask;
      
      // Get download URL
      final String downloadUrl = await snapshot.ref.getDownloadURL();
      
      debugPrint('Image uploaded successfully: $downloadUrl');
      return downloadUrl;
      
    } catch (e) {
      debugPrint('Error uploading image: $e');
      return null;
    }
  }
  
  // ✅ FIXED: Complete process with better error handling
  static Future<String?> pickCompressAndUpload({
    required ImageSource source,
    String folder = 'images',
    int quality = 70, // ✅ FIXED: Increased default quality for better results
    int minWidth = 800,
    int minHeight = 800,
    int maxWidth = 1920,
    int maxHeight = 1920,
    int imageQuality = 85,
    CompressFormat format = CompressFormat.jpeg,
    String? customFileName,
    Function(String)? onStatusUpdate,
    Function(double)? onProgress,
  }) async {
    File? originalImage;
    File? compressedImage;
    
    try {
      // Step 1: Pick image
      onStatusUpdate?.call('Selecting image...');
      originalImage = await pickImage(
        source: source,
        maxWidth: maxWidth,
        maxHeight: maxHeight,
        imageQuality: imageQuality,
      );
      
      if (originalImage == null) {
        onStatusUpdate?.call('No image selected');
        return null;
      }
      
      // ✅ FIXED: Validate file exists and has content
      if (!await originalImage.exists()) {
        onStatusUpdate?.call('Selected file does not exist');
        return null;
      }
      
      final int originalSize = await originalImage.length();
      if (originalSize == 0) {
        onStatusUpdate?.call('Selected file is empty');
        return null;
      }
      
      debugPrint('Original image size: ${(originalSize / 1024 / 1024).toStringAsFixed(2)} MB');
      
      // Step 2: Compress image (skip compression for small images)
      if (originalSize > 500 * 1024) { // Only compress if > 500KB
        onStatusUpdate?.call('Compressing image...');
        compressedImage = await compressImage(
          originalImage,
          quality: quality,
          minWidth: minWidth,
          minHeight: minHeight,
          format: format,
        );
        
        if (compressedImage == null) {
          onStatusUpdate?.call('Using original image (compression failed)');
          compressedImage = originalImage;
        }
      } else {
        onStatusUpdate?.call('Using original image (small file)');
        compressedImage = originalImage;
      }
      
      // Step 3: Upload image
      onStatusUpdate?.call('Uploading image...');
      String? imageUrl = await uploadImage(
        compressedImage,
        folder,
        customFileName: customFileName,
        onProgress: onProgress,
      );
      
      if (imageUrl != null) {
        onStatusUpdate?.call('Upload completed successfully!');
      } else {
        onStatusUpdate?.call('Upload failed');
      }
      
      return imageUrl;
      
    } catch (e) {
      debugPrint('Error in pickCompressAndUpload: $e');
      onStatusUpdate?.call('Error: $e');
      return null;
    } finally {
      // ✅ FIXED: Better cleanup logic
      try {
        if (originalImage != null && compressedImage != originalImage) {
          await originalImage.delete();
          debugPrint('Original image cleaned up');
        }
        
        if (compressedImage != null && compressedImage != originalImage) {
          await compressedImage.delete();
          debugPrint('Compressed image cleaned up');
        }
      } catch (e) {
        debugPrint('Error cleaning up temporary files: $e');
      }
    }
  }
  
  // ✅ Utility method to get image file size
  static Future<String> getImageSizeString(File file) async {
    try {
      final int bytes = await file.length();
      if (bytes < 1024) {
        return '$bytes B';
      } else if (bytes < 1024 * 1024) {
        return '${(bytes / 1024).toStringAsFixed(1)} KB';
      } else {
        return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
      }
    } catch (e) {
      return 'Unknown size';
    }
  }
  
  // ✅ Utility method to check if file is an image
  static bool isImageFile(File file) {
    final String extension = path.extension(file.path).toLowerCase();
    return ['.jpg', '.jpeg', '.png', '.gif', '.bmp', '.webp'].contains(extension);
  }
  
  // ✅ FIXED: Multiple images upload with better error handling
  static Future<List<String>> pickCompressAndUploadMultiple({
    String folder = 'images',
    int quality = 70,
    int minWidth = 800,
    int minHeight = 800,
    CompressFormat format = CompressFormat.jpeg,
    Function(String)? onStatusUpdate,
    Function(double)? onProgress,
    int maxImages = 5, // ✅ Add limit for multiple selection
  }) async {
    try {
      onStatusUpdate?.call('Selecting multiple images...');
      
      // Pick multiple images
      final List<XFile> images = await _picker.pickMultiImage(
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 85,
      );
      
      if (images.isEmpty) {
        onStatusUpdate?.call('No images selected');
        return [];
      }
      
      // ✅ Limit number of images
      final List<XFile> limitedImages = images.take(maxImages).toList();
      if (images.length > maxImages) {
        onStatusUpdate?.call('Limited to first $maxImages images');
      }
      
      List<String> uploadedUrls = [];
      List<File> tempFiles = [];
      
      try {
        for (int i = 0; i < limitedImages.length; i++) {
          final XFile image = limitedImages[i];
          onStatusUpdate?.call('Processing image ${i + 1}/${limitedImages.length}...');
          
          // Convert XFile to File
          final File imageFile = File(image.path);
          tempFiles.add(imageFile);
          
          // Compress image if needed
          File? compressedImage;
          final int fileSize = await imageFile.length();
          
          if (fileSize > 500 * 1024) { // Only compress if > 500KB
            compressedImage = await compressImage(
              imageFile,
              quality: quality,
              minWidth: minWidth,
              minHeight: minHeight,
              format: format,
            );
            
            if (compressedImage != null) {
              tempFiles.add(compressedImage);
            }
          }
          
          final File fileToUpload = compressedImage ?? imageFile;
          
          // Upload image
          String? imageUrl = await uploadImage(
            fileToUpload,
            folder,
            onProgress: (progress) {
              final double totalProgress = (i + progress) / limitedImages.length;
              onProgress?.call(totalProgress);
            },
          );
          
          if (imageUrl != null) {
            uploadedUrls.add(imageUrl);
          }
        }
        
        onStatusUpdate?.call('Uploaded ${uploadedUrls.length}/${limitedImages.length} images');
        return uploadedUrls;
        
      } finally {
        // Clean up all temp files
        for (File tempFile in tempFiles) {
          try {
            if (await tempFile.exists()) {
              await tempFile.delete();
            }
          } catch (e) {
            debugPrint('Error deleting temporary file: $e');
          }
        }
      }
      
    } catch (e) {
      debugPrint('Error in pickCompressAndUploadMultiple: $e');
      onStatusUpdate?.call('Error: $e');
      return [];
    }
  }
}
