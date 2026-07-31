import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/support_ticket_model.dart';

class SupportTicketService {
  SupportTicketService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })
      : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  static const String _collection = "supportTickets";

  CollectionReference<Map<String, dynamic>> get _ticketCollection =>
      _firestore.collection(_collection);

  Stream<List<SupportTicketModel>> watchUserTickets() {
    final user = _auth.currentUser;

    if (user == null) {
      return Stream.value([]);
    }

    return _ticketCollection
        .where('userId', isEqualTo: user.uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
          snapshot.docs.map(SupportTicketModel.fromDocument).toList(),
    );
  }

  Stream<SupportTicketModel?> watchTicket(String ticketId,) {
    return _ticketCollection.doc(ticketId).snapshots().map((doc) {
      if (!doc.exists) return null;

      return SupportTicketModel.fromDocument(doc);
    });
  }

  Future<SupportTicketModel?> getTicket(String ticketId,) async {
    final doc = await _ticketCollection.doc(ticketId).get();

    if (!doc.exists) return null;

    return SupportTicketModel.fromDocument(doc);
  }

  Future<void> updateTicketStatus({
    required String ticketId,
    required SupportTicketStatus status,
  }) async {
    final data = <String, dynamic>{
      'status': status.name,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (status == SupportTicketStatus.closed) {
      data['closedAt'] = FieldValue.serverTimestamp();
    }

    await _ticketCollection.doc(ticketId).update(data);
  }

  Future<void> assignTicket({
    required String ticketId,
    required String agentUid,
    String? agentName,
    String? agentPhone,
  }) async {
    await _ticketCollection.doc(ticketId).update({
      'assignedTo': agentUid,
      'assignedAgentName': agentName,
      'assignedAgentPhone': agentPhone,
      'status': SupportTicketStatus.assigned.name,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteTicket(String ticketId,) async {
    await _ticketCollection.doc(ticketId).delete();
  }

  Future<List<SupportTicketModel>> getTicketsByStatus(
      SupportTicketStatus status,) async {
    final snapshot = await _ticketCollection
        .where('status', isEqualTo: status.name)
        .orderBy('createdAt', descending: true)
        .get();

    return snapshot.docs.map(SupportTicketModel.fromDocument).toList();
  }

  Stream<List<SupportTicketModel>> watchAssignedTickets(String agentUid,) {
    return _ticketCollection
        .where('assignedTo', isEqualTo: agentUid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
          snapshot.docs.map(SupportTicketModel.fromDocument).toList(),
    );
  }

  Future<int> getOpenTicketCount() async {
    final snapshot = await _ticketCollection
        .where(
      'status',
      isEqualTo: SupportTicketStatus.open.name,
    )
        .count()
        .get();

    return snapshot.count ?? 0;
  }

  Future<bool> ticketExists(String ticketId,) async {
    final doc = await _ticketCollection.doc(ticketId).get();

    return doc.exists;
  }

  Future<String> generateTicketNumber() async {
    final counterRef = _firestore.collection('counters').doc('supportTickets');

    return _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(counterRef);

      int sequence = 1;

      if (snapshot.exists) {
        sequence = (snapshot.data()?['lastSequence'] ?? 0) + 1;
      }

      transaction.set(
        counterRef,
        {
          'lastSequence': sequence,
        },
        SetOptions(merge: true),
      );

      return "TW${sequence.toString().padLeft(6, '0')}";
    });
  }

  Future<String> createTicket({
    required SupportTicketModel ticket,
  }) async {
    if (ticket.bookingId != null) {
      final existing = await getActiveTicketForBooking(
        bookingId: ticket.bookingId!,
      );

      if (existing != null) {
        throw Exception(
          "You already have an active support ticket for this booking.",
        );
      }
    }

    final user = _auth.currentUser;

    if (user == null) {
      throw Exception("User not logged in.");
    }

    final ticketNumber = await generateTicketNumber();

    final doc = _ticketCollection.doc();

    final newTicket = ticket.copyWith(
      id: doc.id,
      ticketNumber: ticketNumber,
      userId: user.uid,
      status: SupportTicketStatus.open,
      createdAt: Timestamp.now(),
      updatedAt: Timestamp.now(),
    );

    await doc.set(
      newTicket.toMap(),
    );

    return doc.id;
  }

  Future<void> closeTicket(String ticketId) async {
    await FirebaseFirestore.instance
        .collection('supportTickets')
        .doc(ticketId)
        .update({
      'status': SupportTicketStatus.closed.name,
      'isClosed': true,
      'closedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    await addSupportUpdate(
      ticketId,
      message: 'Ticket closed by customer.',
    );
  }

  Future<void> reopenTicket(String ticketId) async {
    await FirebaseFirestore.instance
        .collection('supportTickets')
        .doc(ticketId)
        .update({
      'status': SupportTicketStatus.open.name,
      'isClosed': false,
      'closedAt': null,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    await addSupportUpdate(
      ticketId,
      message: 'Ticket reopened by customer.',
    );
  }

  Future<void> addSupportUpdate(String ticketId, {
    required String message,
  }) async {
    await FirebaseFirestore.instance
        .collection('supportTickets')
        .doc(ticketId)
        .collection('updates')
        .add({

      'message': message,

      'createdBy': 'system',

      'createdAt':
      FieldValue.serverTimestamp(),

    });
  }

  Stream<QuerySnapshot<Map<String, dynamic>>>
  watchUpdates(String ticketId) {
    return FirebaseFirestore.instance
        .collection('supportTickets')
        .doc(ticketId)
        .collection('updates')
        .orderBy(
      'createdAt',
      descending: true,
    )
        .snapshots();
  }

  Future<SupportTicketModel?> getActiveTicketForBooking({
    required String bookingId,
  }) async {
    final userId = FirebaseAuth.instance.currentUser!.uid;

    final snapshot = await _ticketCollection
        .where('userId', isEqualTo: userId)
        .where('bookingId', isEqualTo: bookingId)
        .where(
      'status',
      whereIn: [
        'open',
        'assigned',
        'inProgress',
        'waitingForCustomer',
      ],
    )
        .limit(1)
        .get();

    if (snapshot.docs.isEmpty) {
      return null;
    }

    return SupportTicketModel.fromDocument(
      snapshot.docs.first,
    );
  }
}
