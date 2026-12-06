import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/promo_code.dart';

class PromoService {
  final FirebaseFirestore firestore = FirebaseFirestore.instance;

  Stream<List<PromoCode>> getPromoCodes() {
    return firestore
        .collection('promoCodes')
        .snapshots()
        .map((snapshot) {
      debugPrint(
        'PROMO DEBUG: Total documents: ${snapshot.docs.length}',
      );

      final List<PromoCode> promos = [];

      for (final doc in snapshot.docs) {
        try {
          final data = doc.data();

          debugPrint(
            'PROMO DEBUG: ${doc.id} | '
                'code: ${data['code']} | '
                'isActive: ${data['isActive']} | '
                'expiryDate: ${data['expiryDate']}',
          );

          // Exclude only documents explicitly marked inactive.
          if (data['isActive'] == false) {
            continue;
          }

          promos.add(PromoCode.fromFirestore(doc));
        } catch (e, stackTrace) {
          debugPrint('PROMO PARSING ERROR [${doc.id}]: $e');
          debugPrintStack(stackTrace: stackTrace);
        }
      }

      promos.sort(
            (a, b) => a.expiryDate.compareTo(b.expiryDate),
      );

      debugPrint(
        'PROMO DEBUG: Successfully loaded ${promos.length} promo codes',
      );

      return promos;
    });
  }
}