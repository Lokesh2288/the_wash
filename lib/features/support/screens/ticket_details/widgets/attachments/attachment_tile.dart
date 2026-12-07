import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:the_wash/models/support_attachment_model.dart';

class AttachmentTile extends StatelessWidget {
  final SupportAttachmentModel attachment;

  final VoidCallback? onOpen;
  final VoidCallback? onDelete;

  final bool readOnly;

  const AttachmentTile({
    super.key,
    required this.attachment,
    this.onOpen,
    this.onDelete,
    this.readOnly = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onOpen,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: Colors.grey.shade200,
          ),
        ),
        child: Row(
          children: [

            _Thumbnail(
              attachment: attachment,
            ),

            const SizedBox(width: 12),

            Expanded(
              child: Column(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [

                  Text(
                    attachment.fileName,
                    maxLines: 1,
                    overflow:
                    TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(
                      fontWeight:
                      FontWeight.w600,
                    ),
                  ),

                  const SizedBox(height: 4),

                  Text(
                    _fileSize(
                      attachment.fileSize,
                    ),
                    style:
                    theme.textTheme.bodySmall,
                  ),

                  if (attachment.uploadedAt != null)
                    Padding(
                      padding:
                      const EdgeInsets.only(
                        top: 2,
                      ),
                      child: Text(
                        DateFormat(
                          "dd MMM yyyy • hh:mm a",
                        ).format(
                          attachment
                              .uploadedAt!
                              .toDate(),
                        ),
                        style: theme
                            .textTheme.bodySmall
                            ?.copyWith(
                          color: Colors.grey,
                        ),
                      ),
                    ),
                ],
              ),
            ),

            if (!readOnly)
              PopupMenuButton<String>(
                onSelected: (value) {
                  switch (value) {
                    case "open":
                      onOpen?.call();
                      break;

                    case "delete":
                      onDelete?.call();
                      break;
                  }
                },
                itemBuilder: (_) =>
                const [

                  PopupMenuItem(
                    value: "open",
                    child: Row(
                      children: [
                        Icon(Icons.open_in_new),
                        SizedBox(width: 8),
                        Text("Open"),
                      ],
                    ),
                  ),

                  PopupMenuItem(
                    value: "delete",
                    child: Row(
                      children: [
                        Icon(
                          Icons.delete_outline,
                          color: Colors.red,
                        ),
                        SizedBox(width: 8),
                        Text(
                          "Delete",
                          style: TextStyle(
                            color: Colors.red,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              )
            else
              IconButton(
                onPressed: onOpen,
                icon: const Icon(
                  Icons.open_in_new,
                ),
              ),
          ],
        ),
      ),
    );
  }

  static String _fileSize(int bytes) {
    if (bytes < 1024) {
      return "$bytes B";
    }

    if (bytes < 1024 * 1024) {
      return "${(bytes / 1024).toStringAsFixed(1)} KB";
    }

    return "${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB";
  }
}

class _Thumbnail extends StatelessWidget {

  final SupportAttachmentModel attachment;

  const _Thumbnail({
    required this.attachment,
  });

  @override
  Widget build(BuildContext context) {
    if (attachment.type ==
        SupportAttachmentType.image) {
      return ClipRRect(
        borderRadius:
        BorderRadius.circular(10),
        child: Image.network(
          attachment.fileUrl,
          width: 58,
          height: 58,
          fit: BoxFit.cover,
          errorBuilder:
              (_, __, ___) => _icon(),
        ),
      );
    }

    return _icon();
  }

  Widget _icon() {
    IconData icon;

    Color color;

    switch (attachment.type) {
      case SupportAttachmentType.image:
        icon = Icons.image_rounded;
        color = Colors.blue;
        break;

      case SupportAttachmentType.pdf:
        icon = Icons.picture_as_pdf;
        color = Colors.red;
        break;

      case SupportAttachmentType.document:
        icon = Icons.description;
        color = Colors.indigo;
        break;

      case SupportAttachmentType.video:
        icon = Icons.videocam;
        color = Colors.deepPurple;
        break;

      default:
        icon = Icons.insert_drive_file;
        color = Colors.grey;
    }

    return Container(
      width: 58,
      height: 58,
      decoration: BoxDecoration(
        color: color.withOpacity(.08),
        borderRadius:
        BorderRadius.circular(10),
      ),
      child: Icon(
        icon,
        color: color,
      ),
    );
  }
}