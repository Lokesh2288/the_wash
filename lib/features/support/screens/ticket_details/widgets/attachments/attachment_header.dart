import 'package:flutter/material.dart';
import 'package:the_wash/models/support_attachment_model.dart';

class AttachmentHeader extends StatelessWidget {
  final VoidCallback? onAddPressed;

  /// Hide add button in read-only mode
  final bool readOnly;

  /// Current uploaded file count
  final int attachmentCount;

  /// Maximum allowed files
  final int maxAttachments;

  const AttachmentHeader({
    super.key,
    this.onAddPressed,
    this.readOnly = false,
    this.attachmentCount = 0,
    this.maxAttachments = 5,
  });

  bool get canUpload => attachmentCount < maxAttachments;

  @override
  Widget build(BuildContext context) {
    const orange = Color(0xFFFF8A00);

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Attachments",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                "$attachmentCount of $maxAttachments uploaded",
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
        ),

        if (!readOnly)
          InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: canUpload ? onAddPressed : null,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF3E0),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(
                    Icons.add_rounded,
                    size: 16,
                    color: Color(0xFFFF5E00),
                  ),
                  SizedBox(width: 4),
                  Text(
                    "Add File",
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFFF5E00),
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 16),
      ],
    );
  }
}