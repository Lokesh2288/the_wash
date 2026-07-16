import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // 🔥 BANNERS
  Stream<List<Map<String, dynamic>>> getBanners() {
    return _db
        .collection('banners')
        .where('is_active', isEqualTo: true)
    // .orderBy('priority')
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();

        return {
          "title": data['title'] ?? '',
          "subtitle": data['subtitle'] ?? '',
          "image_url": data['image_url'] ?? '',
          "type": data['type'] ?? 'service',
          "service_id": data['service_id'] ?? '',
          "color": data['color'] ?? '#000000',
        };
      }).toList();
    });
  }

  // 🔥 SERVICES (THIS WAS MISSING ❗)
  Stream<List<Map<String, dynamic>>> getServices() {
    return _db
        .collection('services')
        .where("isActive", isEqualTo: true)
        .orderBy("sortOrder")
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();

        return {
          "id": doc.id,
          "name": data['name'] ?? '',
          "price": data['basePrice'] ?? 199,
          "duration": data['durationMinutes'] ?? 30,
          "rating": (data['rating'] ?? 4.5).toDouble(),
        };
      }).toList();
    });
  }
}