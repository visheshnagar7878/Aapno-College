import 'package:cloudinary_public/cloudinary_public.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

class CloudinaryService {
  static const String _cloudName = 'diypkufue'; // Replace with your actual cloud name
  static const String _uploadPreset = 'aapno_college_images'; // Replace with your actual preset
  
  static final CloudinaryPublic _cloudinary = CloudinaryPublic(_cloudName, _uploadPreset, cache: false);
  
  // ✅ FIXED: Upload Image (works on both mobile and web)
  static Future<String?> uploadImage(XFile imageFile, {String folder = 'posts/images'}) async {
    try {
      CloudinaryResponse response;
      
      if (kIsWeb) {
        // ✅ For Web: Use bytes instead of file path
        final bytes = await imageFile.readAsBytes();
        response = await _cloudinary.uploadFile(
          CloudinaryFile.fromBytesData(
            bytes,
            identifier: imageFile.name,
            folder: folder,
            resourceType: CloudinaryResourceType.Image,
          ),
        );
      } else {
        // ✅ For Mobile: Use file path
        response = await _cloudinary.uploadFile(
          CloudinaryFile.fromFile(
            imageFile.path,
            folder: folder,
            resourceType: CloudinaryResourceType.Image,
          ),
        );
      }
      
      return response.secureUrl;
    } catch (e) {
      print('Error uploading image: $e');
      return null;
    }
  }
  
  // ✅ FIXED: Upload Document (works on both mobile and web)
  static Future<Map<String, String>?> uploadDocument(PlatformFile file, {String folder = 'documents'}) async {
    try {
      CloudinaryResponse response;
      
      if (kIsWeb || file.bytes != null) {
        // ✅ For Web or when bytes are available
        if (file.bytes == null) {
          print('File bytes are null');
          return null;
        }
        
        response = await _cloudinary.uploadFile(
          CloudinaryFile.fromBytesData(
            file.bytes!,
            identifier: file.name,
            folder: folder,
            resourceType: CloudinaryResourceType.Raw,
            publicId: '${DateTime.now().millisecondsSinceEpoch}_${_sanitizeFileName(file.name)}',
          ),
        );
      } else {
        // ✅ For Mobile: Use file path
        if (file.path == null) {
          print('File path is null');
          return null;
        }
        
        response = await _cloudinary.uploadFile(
          CloudinaryFile.fromFile(
            file.path!,
            folder: folder,
            resourceType: CloudinaryResourceType.Raw,
            publicId: '${DateTime.now().millisecondsSinceEpoch}_${_sanitizeFileName(file.name)}',
          ),
        );
      }
      
      return {
        'url': response.secureUrl,
        'publicId': response.publicId,
        'originalFilename': file.name,
        'bytes': file.size.toString(),
        'format': file.extension ?? 'unknown',
      };
    } catch (e) {
      print('Error uploading document: $e');
      return null;
    }
  }
  
  // Helper to clean filename for Cloudinary
  static String _sanitizeFileName(String fileName) {
    String nameWithoutExt = fileName.contains('.') 
        ? fileName.substring(0, fileName.lastIndexOf('.'))
        : fileName;
    return nameWithoutExt.replaceAll(RegExp(r'[^\w\-_]'), '_');
  }
  
  // ✅ Get file info (optional utility method)
  static String getPublicIdFromUrl(String cloudinaryUrl) {
    try {
      final uri = Uri.parse(cloudinaryUrl);
      final pathSegments = uri.pathSegments;
      if (pathSegments.length >= 2) {
        final publicIdWithExtension = pathSegments.last;
        final publicId = publicIdWithExtension.contains('.')
            ? publicIdWithExtension.substring(0, publicIdWithExtension.lastIndexOf('.'))
            : publicIdWithExtension;
        return publicId;
      }
      return '';
    } catch (e) {
      print('Error extracting public ID: $e');
      return '';
    }
  }
}
      