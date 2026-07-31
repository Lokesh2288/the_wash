import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/support_settings_model.dart';

class SupportSettingsService {

  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  Stream<SupportSettingsModel> watchSettings() {
    return _firestore
        .collection("supportSettings")
        .doc("config")
        .snapshots()
        .map(
          (doc) =>
          SupportSettingsModel.fromMap(
            doc.data(),
          ),
    );
  }
}