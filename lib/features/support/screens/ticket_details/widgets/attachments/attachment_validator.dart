import 'dart:io';
import 'package:path/path.dart' as path;

class AttachmentValidator {
  AttachmentValidator._();

  static const int maxFileSize = 20 * 1024 * 1024; // 20 MB

  static const allowedExtensions = [
    "jpg",
    "jpeg",
    "png",
    "pdf",
  ];

  static String? validate(File file) {
    final extension =
    path.extension(file.path).replaceFirst(".", "").toLowerCase();

    if (!allowedExtensions.contains(extension)) {
      return "Only JPG, PNG and PDF files are allowed.";
    }

    if (file.lengthSync() > maxFileSize) {
      return "Maximum file size is 20 MB.";
    }

    return null;
  }
}