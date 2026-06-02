import 'dart:io' as io;
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:typed_data';

class StorageService {
  final SupabaseClient _supabase = Supabase.instance.client;
  final String _bucketName = 'uploads';

  Future<String> uploadFile(String path, dynamic file) async {
    try {
      // Validate file
      if (file == null) {
        throw Exception('File is null');
      }
      
      String fileUrl;
      
      if (kIsWeb) {
        // Web: file is Uint8List
        final bytes = file as Uint8List;
        if (bytes.isEmpty) {
          throw Exception('File bytes are empty');
        }
        print('Uploading web file: $path, size: ${bytes.length} bytes');
        await _supabase.storage
            .from(_bucketName)
            .uploadBinary(path, bytes);
        fileUrl = _supabase.storage.from(_bucketName).getPublicUrl(path);
      } else {
        // Mobile: file is io.File
        final io.File fileObj = file as io.File;
        if (!await fileObj.exists()) {
          throw Exception('File does not exist: ${fileObj.path}');
        }
        print('Uploading mobile file: $path, path: ${fileObj.path}');
        await _supabase.storage
            .from(_bucketName)
            .upload(path, fileObj);
        fileUrl = _supabase.storage.from(_bucketName).getPublicUrl(path);
      }
      
      print('Upload successful: $fileUrl');
      return fileUrl;
    } catch (e) {
      print('Upload error: $e');
      throw Exception('Failed to upload file: $e');
    }
  }

  Future<String> uploadPdf(String path, dynamic file) async {
    return uploadFile(path, file);
  }

  Future<void> deleteFile(String fileUrl) async {
    try {
      // Extract path from URL
      final uri = Uri.parse(fileUrl);
      final pathSegments = uri.pathSegments;
      
      // Find the bucket and file path
      final bucketIndex = pathSegments.indexOf(_bucketName);
      if (bucketIndex != -1 && bucketIndex + 1 < pathSegments.length) {
        final filePath = pathSegments.sublist(bucketIndex + 1).join('/');
        await _supabase.storage.from(_bucketName).remove([filePath]);
      }
    } catch (e) {
      throw Exception('Failed to delete file: $e');
    }
  }

  Future<String> uploadImages(List<dynamic> imageFiles, String folder) async {
    try {
      final List<String> imageUrls = [];
      
      for (int i = 0; i < imageFiles.length; i++) {
        final timestamp = DateTime.now().millisecondsSinceEpoch;
        final path = '$folder/${timestamp}_$i.jpg';
        
        String url;
        if (kIsWeb) {
          // Web: imageFiles contains Uint8List
          final bytes = imageFiles[i] as Uint8List;
          await _supabase.storage.from(_bucketName).uploadBinary(path, bytes);
          url = _supabase.storage.from(_bucketName).getPublicUrl(path);
        } else {
          // Mobile: imageFiles contains io.File
          final file = imageFiles[i] as io.File;
          await _supabase.storage.from(_bucketName).upload(path, file);
          url = _supabase.storage.from(_bucketName).getPublicUrl(path);
        }
        
        imageUrls.add(url);
      }
      
      // Return the first image URL as primary
      return imageUrls.isNotEmpty ? imageUrls.first : '';
    } catch (e) {
      throw Exception('Failed to upload images: $e');
    }
  }

  Future<List<String>> uploadMultipleImages(List<dynamic> imageFiles, String folder) async {
    try {
      final List<String> imageUrls = [];
      
      for (int i = 0; i < imageFiles.length; i++) {
        final timestamp = DateTime.now().millisecondsSinceEpoch;
        final path = '$folder/${timestamp}_$i.jpg';
        
        String url;
        if (kIsWeb) {
          // Web: imageFiles contains Uint8List
          final bytes = imageFiles[i] as Uint8List;
          await _supabase.storage.from(_bucketName).uploadBinary(path, bytes);
          url = _supabase.storage.from(_bucketName).getPublicUrl(path);
        } else {
          // Mobile: imageFiles contains io.File
          final file = imageFiles[i] as io.File;
          await _supabase.storage.from(_bucketName).upload(path, file);
          url = _supabase.storage.from(_bucketName).getPublicUrl(path);
        }
        
        imageUrls.add(url);
      }
      
      return imageUrls;
    } catch (e) {
      throw Exception('Failed to upload images: $e');
    }
  }
}