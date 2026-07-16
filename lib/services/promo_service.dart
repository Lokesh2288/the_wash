import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/promo_code.dart';

class PromoService {
  final FirebaseFirestore firestore = FirebaseFirestore.instance;

  Stream<List<PromoCode>> getPromoCodes() {
    return firestore
        .collection('promoCodes')
        .where('isActive', isEqualTo: true)
        .orderBy('expiryDate')
        .snapshots()
        .map(
          (snapshot) =>
          snapshot.docs
              .map((doc) => PromoCode.fromFirestore(doc))
              .toList(),
    );
  }
}