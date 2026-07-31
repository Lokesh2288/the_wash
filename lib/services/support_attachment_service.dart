import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:path/path.dart' as path;

import '../models/support_attachment_model.dart';

class SupportAttachmentService {
  SupportAttachmentService();

  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  final FirebaseStorage _storage =
      FirebaseStorage.instance;

  final FirebaseAuth _auth =
      FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>>
  _attachmentCollection(String ticketId) {
    return _firestore
        .collection('supportTickets')
        .doc(ticketId)
        .collection('attachments');
  }

  Stream<List<SupportAttachmentModel>>
  watchAttachments(String ticketId,) {
    return _attachmentCollection(ticketId)
        .orderBy(
      'uploadedAt',
      descending: true,
    )
        .snapshots()
        .map(
          (snapshot) =>
          snapshot.docs
              .map(
                (doc) =>
                SupportAttachmentModel.fromDocument(
                  doc,
                ),
          )
              .toList(),
    );
  }

  Future<void> uploadAttachment({
    required String ticketId,
    required File file,
  }) async {
    final attachmentId =
        _attachmentCollection(ticketId)
            .doc()
            .id;

    final extension =
    path.extension(file.path);

    final fileName =
    path.basename(file.path);

    final storageRef = _storage
        .ref()
        .child("support")
        .child(ticketId)
        .child("$attachmentId$extension");

    await storageRef.putFile(file);

    final url =
    await storageRef.getDownloadURL();

    final attachment =
    SupportAttachmentModel(
      id: attachmentId,
      ticketId: ticketId,
      fileName: fileName,
      fileUrl: url,
      mimeType: _mimeType(extension),
      fileSize: await file.length(),
      uploadedBy:
      _auth.currentUser!.uid,
      uploadedAt: Timestamp.now(),
      type: _attachmentType(
        extension,
      ),
    );

    await _attachmentCollection(ticketId)
        .doc(attachmentId)
        .set(
      attachment.toMap(),
    );
  }

  Future<void> deleteAttachment({
    required String ticketId,
    required SupportAttachmentModel attachment,
  }) async {
    try {
      await _storage
          .refFromURL(
        attachment.fileUrl,
      )
          .delete();
    } catch (_) {}

    await _attachmentCollection(ticketId)
        .doc(attachment.id)
        .delete();
  }

  String _mimeType(String extension,) {
    switch (extension.toLowerCase()) {
      case ".jpg":
      case ".jpeg":
        return "image/jpeg";

      case ".png":
        return "image/png";

      case ".pdf":
        return "application/pdf";

      default:
        return "application/octet-stream";
    }
  }

  SupportAttachmentType _attachmentType(String extension,) {
    switch (extension.toLowerCase()) {
      case ".jpg":
      case ".jpeg":
      case ".png":
        return SupportAttachmentType.image;

      case ".pdf":
        return SupportAttachmentType.pdf;

      default:
        return SupportAttachmentType.other;
    }
  }
}