import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/support_attachment_model.dart';
import '../services/support_attachment_service.dart';

final supportAttachmentServiceProvider =
Provider<SupportAttachmentService>(
      (ref) => SupportAttachmentService(),
);

final ticketAttachmentsProvider = StreamProvider.family<
    List<SupportAttachmentModel>,
    String>(
      (ref, ticketId) {
    return ref
        .read(supportAttachmentServiceProvider)
        .watchAttachments(ticketId);
  },
);

class AttachmentUploadController extends StateNotifier<AsyncValue<void>> {

  AttachmentUploadController(this._service,) : super(const AsyncData(null));

  final SupportAttachmentService _service;

  Future<void> upload({
    required String ticketId,
    required File file,
  }) async {
    state = const AsyncLoading();

    try {
      await _service.uploadAttachment(
        ticketId: ticketId,
        file: file,
      );

      state = const AsyncData(null);
    } catch (e, st) {
      state = AsyncError(
        e,
        st,
      );
    }
  }
}

final attachmentUploadControllerProvider =
StateNotifierProvider<
    AttachmentUploadController,
    AsyncValue<void>>(
      (ref) {
    return AttachmentUploadController(
      ref.read(
        supportAttachmentServiceProvider,
      ),
    );
  },
);

class AttachmentDeleteController extends StateNotifier<AsyncValue<void>> {

  AttachmentDeleteController(this._service,) : super(const AsyncData(null));

  final SupportAttachmentService _service;

  Future<void> delete({
    required String ticketId,
    required SupportAttachmentModel attachment,
  }) async {
    state = const AsyncLoading();

    try {
      await _service.deleteAttachment(
        ticketId: ticketId,
        attachment: attachment,
      );

      state = const AsyncData(null);
    } catch (e, st) {
      state = AsyncError(
        e,
        st,
      );
    }
  }
}

final attachmentDeleteControllerProvider =
StateNotifierProvider<
    AttachmentDeleteController,
    AsyncValue<void>>(
      (ref) {
    return AttachmentDeleteController(
      ref.read(
        supportAttachmentServiceProvider,
      ),
    );
  },
);