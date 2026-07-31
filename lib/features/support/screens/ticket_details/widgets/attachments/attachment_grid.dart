import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_wash/models/support_attachment_model.dart';
import 'package:the_wash/providers/support_attachment_provider.dart';

import 'attachment_empty.dart';
import 'attachment_tile.dart';

class AttachmentGrid extends ConsumerWidget {
  final String ticketId;

  final bool readOnly;

  final VoidCallback? onAddPressed;

  final ValueChanged<SupportAttachmentModel>? onOpen;

  const AttachmentGrid({
    super.key,
    required this.ticketId,
    this.readOnly = false,
    this.onAddPressed,
    this.onOpen,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final attachmentsAsync = ref.watch(
      ticketAttachmentsProvider(ticketId),
    );

    return attachmentsAsync.when(
      loading: () =>
      const Padding(
        padding: EdgeInsets.symmetric(
          vertical: 32,
        ),
        child: Center(
          child: CircularProgressIndicator(),
        ),
      ),

      error: (e, _) =>
          Container(
            padding: const EdgeInsets.all(24),
            alignment: Alignment.center,
            child: Text(
              e.toString(),
              style: const TextStyle(
                color: Colors.red,
              ),
            ),
          ),

      data: (attachments) {
        if (attachments.isEmpty) {
          return AttachmentEmpty(
            readOnly: readOnly,
            onAddPressed: onAddPressed,
          );
        }

        return ListView.separated(
          shrinkWrap: true,
          physics:
          const NeverScrollableScrollPhysics(),
          itemCount: attachments.length,

          separatorBuilder: (_, __) =>
          const SizedBox(height: 12),

          itemBuilder: (_, index) {
            final attachment =
            attachments[index];

            return AttachmentTile(
              attachment: attachment,

              readOnly: readOnly,

              onOpen: () {
                if (onOpen != null) {
                  onOpen!(attachment);
                }
              },

              onDelete: readOnly
                  ? null
                  : () {
                _deleteAttachment(
                  context,
                  ref,
                  attachment,
                );
              },
            );
          },
        );
      },
    );
  }

  Future<void> _deleteAttachment(BuildContext context,
      WidgetRef ref,
      SupportAttachmentModel attachment,) async {
    final confirmed =
        await showDialog<bool>(
          context: context,
          builder: (_) =>
              AlertDialog(
                title: const Text(
                  "Delete Attachment",
                ),
                content: Text(
                  "Delete ${attachment.fileName} ?",
                ),
                actions: [

                  TextButton(
                    onPressed: () {
                      Navigator.pop(
                        context,
                        false,
                      );
                    },
                    child: const Text(
                      "Cancel",
                    ),
                  ),

                  FilledButton(
                    onPressed: () {
                      Navigator.pop(
                        context,
                        true,
                      );
                    },
                    child:
                    const Text("Delete"),
                  ),
                ],
              ),
        ) ??
            false;

    if (!confirmed) {
      return;
    }

    await ref
        .read(
      attachmentDeleteControllerProvider
          .notifier,
    )
        .delete(
      ticketId: ticketId,
      attachment: attachment,
    );
  }
}