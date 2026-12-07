import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class AttachmentBottomSheet {
  AttachmentBottomSheet._();

  static Future<File?> show(BuildContext context,) async {
    return showModalBottomSheet<File>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),
      builder: (_) => const _AttachmentSheet(),
    );
  }
}

class _AttachmentSheet extends StatelessWidget {
  const _AttachmentSheet();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          20,
          16,
          20,
          24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [

            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(100),
              ),
            ),

            const SizedBox(height: 20),

            const Text(
              "Upload Attachment",
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 18,
              ),
            ),

            const SizedBox(height: 24),

            _Tile(
              icon: Icons.photo_camera_rounded,
              title: "Take Photo",
              onTap: () async {
                final image =
                await ImagePicker().pickImage(
                  source: ImageSource.camera,
                  imageQuality: 85,
                );

                if (!context.mounted) return;

                Navigator.pop(
                  context,
                  image == null
                      ? null
                      : File(image.path),
                );
              },
            ),

            _Tile(
              icon: Icons.photo_library_rounded,
              title: "Choose from Gallery",
              onTap: () async {
                final image =
                await ImagePicker().pickImage(
                  source: ImageSource.gallery,
                  imageQuality: 85,
                );

                if (!context.mounted) return;

                Navigator.pop(
                  context,
                  image == null
                      ? null
                      : File(image.path),
                );
              },
            ),

            _Tile(
              icon: Icons.description_rounded,
              title: "Browse Files",
              onTap: () async {
                final result =
                await FilePicker.platform.pickFiles(
                  allowMultiple: false,
                  type: FileType.custom,
                  allowedExtensions: [
                    "jpg",
                    "jpeg",
                    "png",
                    "pdf",
                  ],
                );

                if (!context.mounted) return;

                if (result == null) {
                  Navigator.pop(context);
                  return;
                }

                Navigator.pop(
                  context,
                  File(result.files.single.path!),
                );
              },
            ),

            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _Tile({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,

      leading: CircleAvatar(
        radius: 22,
        backgroundColor:
        const Color(0xFFFFF3E0),
        child: Icon(
          icon,
          color: const Color(0xFFFF8A00),
        ),
      ),

      title: Text(
        title,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
        ),
      ),

      trailing: const Icon(
        Icons.chevron_right,
      ),
    );
  }
}