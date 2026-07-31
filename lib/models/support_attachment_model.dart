import 'package:cloud_firestore/cloud_firestore.dart';

enum SupportAttachmentType {
  image,
  pdf,
  document,
  video,
  other,
}

class SupportAttachmentModel {
  final String id;
  final String ticketId;

  final String fileName;
  final String fileUrl;

  final String mimeType;

  final int fileSize;

  final SupportAttachmentType type;

  final String uploadedBy;

  final Timestamp? uploadedAt;

  const SupportAttachmentModel({
    required this.id,
    required this.ticketId,
    required this.fileName,
    required this.fileUrl,
    required this.mimeType,
    required this.fileSize,
    required this.type,
    required this.uploadedBy,
    this.uploadedAt,
  });

  factory SupportAttachmentModel.fromDocument(
      DocumentSnapshot<Map<String, dynamic>> doc,) {
    return SupportAttachmentModel.fromMap(
      doc.data()!,
      id: doc.id,
    );
  }

  factory SupportAttachmentModel.fromMap(Map<String, dynamic> map, {
    String id = '',
  }) {
    return SupportAttachmentModel(
      id: id,
      ticketId: map['ticketId'] ?? '',
      fileName: map['fileName'] ?? '',
      fileUrl: map['fileUrl'] ?? '',
      mimeType: map['mimeType'] ?? '',
      fileSize: map['fileSize'] ?? 0,
      uploadedBy: map['uploadedBy'] ?? '',
      uploadedAt: map['uploadedAt'] as Timestamp?,
      type: _typeFromString(
        map['type'],
      ),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'ticketId': ticketId,
      'fileName': fileName,
      'fileUrl': fileUrl,
      'mimeType': mimeType,
      'fileSize': fileSize,
      'uploadedBy': uploadedBy,
      'uploadedAt': uploadedAt ?? FieldValue.serverTimestamp(),
      'type': type.name,
    };
  }

  static SupportAttachmentType _typeFromString(dynamic value,) {
    return SupportAttachmentType.values.firstWhere(
          (e) => e.name == value,
      orElse: () => SupportAttachmentType.other,
    );
  }
}