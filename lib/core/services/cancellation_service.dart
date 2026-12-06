import 'package:cloud_firestore/cloud_firestore.dart';
import 'app_settings_service.dart';

class CancellationResult {
  final bool success;
  final String message;
  final double cancellationFee;
  final double refundAmount;
  const CancellationResult({required this.success, required this.message,
    this.cancellationFee = 0, this.refundAmount = 0});
}

/// Customer cancellation policy reader and request writer.
/// Financial refunds are recorded as pending; a trusted payment backend/webhook
/// must execute and confirm the actual gateway refund.
class CancellationService {
  CancellationService._();
  static final CancellationService instance = CancellationService._();
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<Map<String, dynamic>> getPolicy({bool forceRefresh = false}) async {
    try {
      return await AppSettingsService.instance.getGroup('cancellation', forceRefresh: forceRefresh);
    } catch (_) {
      // Backward-compatible default: existing business rule allows cancellation
      // until two hours before the scheduled service time, with no fee.
      return <String, dynamic>{};
    }
  }

  Future<CancellationResult> cancelBooking({required String bookingId,
    required DateTime serviceDate, required String reason}) async {
    final policy = await getPolicy();
    final enabled = policy['cancellationEnabled'] != false;
    if (!enabled) return const CancellationResult(success: false, message: 'Booking cancellation is currently unavailable.');

    final minHours = _number(policy['minimumHoursBeforeService'], fallback: 2).clamp(0, 720).toDouble();
    final freeCancellationHours = _number(policy['freeCancellationHours'], fallback: 2).clamp(0, 720).toDouble();
    final feeType = (policy['cancellationFeeType'] ?? policy['feeType'] ?? 'none').toString().toLowerCase();
    final feeValue = _number(policy['cancellationFee'] ?? policy['feeValue'], fallback: 0).clamp(0, 1000000).toDouble();
    final refundProcessingDays = _number(policy['refundProcessingDays'], fallback: 7).clamp(0, 90).toInt();
    final now = DateTime.now();
    final hoursUntilService = serviceDate.difference(now).inMinutes / 60.0;
    if (hoursUntilService < Duration(minutes: (minHours * 60).round()).inMinutes / 60.0) {
      return CancellationResult(success: false, message: minHours == 2
        ? 'Cancellation is allowed at least 2 hours before the service.'
        : 'Cancellation is allowed at least ${_formatHours(minHours)} before the service.');
    }

    final bookingRef = _db.collection('bookings').doc(bookingId);
    final cancellationRef = _db.collection('bookingCancellations').doc();
    try {
      return await _db.runTransaction((tx) async {
        final snap = await tx.get(bookingRef);
        if (!snap.exists) return const CancellationResult(success: false, message: 'Booking not found.');
        final booking = snap.data() ?? <String, dynamic>{};
        final status = (booking['status'] ?? 'pending').toString().toLowerCase();
        const allowed = {'pending', 'searching_agent', 'searching-agent', 'assigned'};
        if (!allowed.contains(status)) {
          return const CancellationResult(success: false, message: 'This booking cannot be cancelled at its current stage.');
        }
        final paymentStatus = (booking['paymentStatus'] ?? 'pending').toString().toLowerCase();
        final paid = paymentStatus == 'paid' || paymentStatus == 'success';
        final amount = _number(booking['totalAmount'] ?? booking['finalAmount'] ?? booking['amount'], fallback: 0).clamp(0, 100000000).toDouble();
        double fee = 0;
        final withinFreeWindow = hoursUntilService < freeCancellationHours;
        if (withinFreeWindow && (feeType == 'percentage' || feeType == 'percent')) fee = amount * feeValue / 100;
        if (withinFreeWindow && feeType == 'fixed') fee = feeValue;
        if (fee > amount) fee = amount;
        final refund = paid && policy['refundEnabled'] != false ? (amount - fee).clamp(0, amount).toDouble() : 0.0;
        final refundStatus = !paid || refund <= 0 ? 'not_required' : 'pending';
        final cancellationData = <String, dynamic>{
          'bookingId': bookingId,
          'reason': reason,
          'status': 'accepted',
          'paymentStatusAtCancellation': paymentStatus,
          'paidAmount': paid ? amount : 0,
          'cancellationFee': paid ? fee : 0,
          'refundAmount': refund,
          'refundStatus': refundStatus,
          'refundProcessingDays': refundProcessingDays,
          'refundExpectedBy': paid && refund > 0 ? Timestamp.fromDate(now.add(Duration(days: refundProcessingDays))) : null,
          'policySnapshot': {
            'minimumHoursBeforeService': minHours,
            'freeCancellationHours': freeCancellationHours,
            'feeType': feeType,
            'feeValue': feeValue,
            'refundProcessingDays': refundProcessingDays,
            'refundEnabled': policy['refundEnabled'] != false,
          },
          'createdAt': FieldValue.serverTimestamp(),
        };
        tx.update(bookingRef, {
          'status': 'cancelled',
          'isActive': false,
          'cancelReason': reason,
          'cancelledAt': FieldValue.serverTimestamp(),
          'cancellationFee': paid ? fee : 0,
          'refundAmount': refund,
          'refundStatus': refundStatus,
          'refundProcessingDays': refundProcessingDays,
          'refundExpectedBy': paid && refund > 0 ? Timestamp.fromDate(now.add(Duration(days: refundProcessingDays))) : null,
          'cancellationPolicySnapshot': cancellationData['policySnapshot'],
          'cancellationId': cancellationRef.id,
        });
        tx.set(cancellationRef, cancellationData);
        return CancellationResult(success: true, message: 'Booking cancelled successfully.', cancellationFee: paid ? fee : 0, refundAmount: refund);
      });
    } on FirebaseException catch (e) {
      return CancellationResult(success: false, message: e.message ?? 'Unable to cancel booking. Please try again.');
    } catch (_) {
      return const CancellationResult(success: false, message: 'Unable to cancel booking. Please try again.');
    }
  }

  double _number(dynamic value, {required double fallback}) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? fallback;
  }
  String _formatHours(double hours) => hours == hours.roundToDouble()
      ? '${hours.toInt()} hours' : '$hours hours';
}
