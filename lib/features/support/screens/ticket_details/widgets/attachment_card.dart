import 'package:flutter/material.dart';

import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:the_wash/providers/support_attachment_provider.dart';
import 'attachments/attachment_bottom_sheet.dart';

import 'attachments/attachment_header.dart';
import 'attachments/attachment_tile.dart';
import 'attachments/attachment_grid.dart';
import 'attachments/attachment_empty.dart';
import 'attachments/attachment_validator.dart';
import 'attachments/attachment_upload_overlay.dart';

import 'package:flutter/material.dart';

class AttachmentCard extends ConsumerWidget {
  final String ticketId;
  final VoidCallback? onAddAttachment;

  const AttachmentCard({
    super.key,
    required this.ticketId,
    this.onAddAttachment,
  });

  @override
  Widget build(BuildContext context,
      WidgetRef ref,) {
    final theme = Theme.of(context);
    final uploadState =
    ref.watch(
      attachmentUploadControllerProvider,
    );
    final attachmentsAsync =
    ref.watch(ticketAttachmentsProvider(ticketId));

    return attachmentsAsync.when(
      loading: () =>
      const Center(
        child: CircularProgressIndicator(),
      ),

      error: (error, stack) =>
          Center(
            child: Text(error.toString()),
          ),

      data: (attachments) {
        return Stack(
          children: [
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
                border: Border.all(
                  color: Colors.grey.shade200,
                  width: 1,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AttachmentHeader(
                      attachmentCount: attachments.length,
                      maxAttachments: 5,
                      onAddPressed: () => _pickAndUpload(context, ref),
                    ),

                    const SizedBox(height: 16),

                    AttachmentGrid(
                      ticketId: ticketId,
                      onAddPressed: () => _pickAndUpload(context, ref),
                    ),
                  ],
                ),
              ),
            ),

            if (uploadState.isLoading)
              const AttachmentUploadOverlay(),
          ],
        );
      },
    );
  }

  Future<void> _pickAndUpload(BuildContext context,
      WidgetRef ref,) async {
    final file = await AttachmentBottomSheet.show(context);

    if (file == null) return;

    final error = AttachmentValidator.validate(file);

    if (error != null) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error)),
        );
      }
      return;
    }

    try {
      await ref
          .read(
        attachmentUploadControllerProvider.notifier,
      )
          .upload(
        ticketId: ticketId,
        file: file,
      );

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Attachment uploaded successfully."),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e.toString().replaceFirst("Exception: ", ""),
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}