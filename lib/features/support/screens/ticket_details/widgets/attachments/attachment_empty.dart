import 'package:flutter/material.dart';

class AttachmentEmpty extends StatelessWidget {
  final bool readOnly;
  final VoidCallback? onAddPressed;

  const AttachmentEmpty({
    super.key,
    this.readOnly = false,
    this.onAddPressed,
  });

  @override
  Widget build(BuildContext context) {
    const orange = Color(0xFFFF8A00);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 24,
        vertical: 30,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F9FA),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.grey.shade300,
        ),
      ),
      child: Column(
        children: [

          Container(
            height: 60,
            width: 60,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(.03),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Icon(
              Icons.attach_file_rounded,
              color: Colors.grey.shade600,
              size: 28,
            ),
          ),

          const SizedBox(height: 18),

          const Text(
            "No attachments yet",
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 15,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            readOnly
                ? "No files have been uploaded for this ticket."
                : "Upload photos, screenshots or PDF receipts to help our support team resolve your issue faster.",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              height: 1.45,
              color: Colors.grey.shade600,
            ),
          ),

          if (!readOnly) ...[

            const SizedBox(height: 22),

            OutlinedButton.icon(
              onPressed: onAddPressed,
              icon: const Icon(Icons.upload_file_rounded),
              label: const Text("Upload Attachment"),
              style: OutlinedButton.styleFrom(
                foregroundColor: orange,
                side: const BorderSide(
                  color: orange,
                ),
                minimumSize: const Size(
                  180,
                  46,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius:
                  BorderRadius.circular(24),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}