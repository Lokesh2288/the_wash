import 'package:cloud_firestore/cloud_firestore.dart';
import 'app_settings_service.dart';

class CancellationResult {
  final bool success;
  final String message;
  final double cancellationFee;
  final double refundAmount;

  const CancellationResult({
    required this.success,
    required this.message,
    this.cancellationFee = 0,
    this.refundAmount = 0,
  });
}

class CancellationService {
  CancellationService._();

  static final CancellationService instance = CancellationService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<Map<String, dynamic>> getPolicy({
    bool forceRefresh = false,
  }) {
    return AppSettingsService.instance.getCancellationSettings(
      forceRefresh: forceRefresh,
    );
  }

  /// Combines the service date and time slot.
  DateTime _getActualServiceDateTime({
    required DateTime serviceDate,
    required String timeSlot,
  }) {
    final match = RegExp(
      r'^(\d{1,2}):(\d{2})\s*(AM|PM)$',
      caseSensitive: false,
    ).firstMatch(timeSlot.trim());

    if (match == null) {
      throw FormatException('Invalid service time: $timeSlot');
    }

    var hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    final period = match.group(3)!.toUpperCase();

    if (hour < 1 || hour > 12 || minute < 0 || minute > 59) {
      throw FormatException('Invalid service time: $timeSlot');
    }

    if (period == 'PM' && hour != 12) {
      hour += 12;
    } else if (period == 'AM' && hour == 12) {
      hour = 0;
    }

    return DateTime(
      serviceDate.year,
      serviceDate.month,
      serviceDate.day,
      hour,
      minute,
    );
  }

  Future<CancellationResult> cancelBooking({
    required String bookingId,
    required DateTime serviceDate,
    required String timeSlot,
    required String reason,
  }) async {
    // 1. Load cancellation settings.
    late final Map<String, dynamic> policy;

    try {
      policy = await getPolicy(forceRefresh: true);
    } catch (e) {
      return const CancellationResult(
        success: false,
        message: 'Unable to load cancellation policy. Please try again.',
      );
    }

    // 2. Check whether cancellation is enabled.
    if (policy['cancellationEnabled'] == false) {
      return const CancellationResult(
        success: false,
        message: 'Booking cancellation is currently unavailable.',
      );
    }

    // 3. Read cancellation policy.
    final freeCancellationHours = _number(
      policy['freeCancellationHours'],
      fallback: 2,
    ).clamp(0, 720).toDouble();

    final feeType = (policy['cancellationFeeType'] ?? 'fixed')
        .toString()
        .toLowerCase();

    final feeValue = _number(
      policy['cancellationFee'],
      fallback: 0,
    ).clamp(0, feeType == 'percent' ? 100 : 1000000).toDouble();

    final refundEnabled = policy['refundEnabled'] != false;

    final refundProcessingDays = _number(
      policy['refundProcessingDays'],
      fallback: 7,
    ).clamp(0, 90).toInt();

    // 4. Calculate actual service date and time.
    late final DateTime actualServiceDateTime;

    try {
      actualServiceDateTime = _getActualServiceDateTime(
        serviceDate: serviceDate,
        timeSlot: timeSlot,
      );
    } on FormatException {
      return const CancellationResult(
        success: false,
        message:
        'Unable to determine the scheduled service time. Please contact support.',
      );
    }

    final now = DateTime.now();

    final hoursUntilService =
        actualServiceDateTime
            .difference(now)
            .inMinutes / 60.0;

    // 5. Create Firestore references.
    final bookingRef = _db.collection('bookings').doc(bookingId);

    final cancellationRef =
    _db.collection('bookingCancellations').doc();

    try {
      return await _db.runTransaction((tx) async {
        final snap = await tx.get(bookingRef);

        if (!snap.exists) {
          return const CancellationResult(
            success: false,
            message: 'Booking not found.',
          );
        }

        final booking = snap.data() ?? <String, dynamic>{};

        final status = (booking['status'] ?? 'pending')
            .toString()
            .toLowerCase();

        const allowedStatuses = {
          'pending',
          'searching_agent',
          'searching-agent',
          'assigned',
        };

        if (!allowedStatuses.contains(status)) {
          return const CancellationResult(
            success: false,
            message:
            'This booking cannot be cancelled at its current stage.',
          );
        }

        // 6. Determine payment status.
        final paymentStatus = (booking['paymentStatus'] ?? 'pending')
            .toString()
            .toLowerCase();

        final paid =
            paymentStatus == 'paid' || paymentStatus == 'success';

        final amount = _number(
          booking['totalAmount'] ??
              booking['finalAmount'] ??
              booking['amount'],
          fallback: 0,
        ).clamp(0, 100000000).toDouble();

        // 7. Calculate cancellation fee.
        // Cancellation is free outside the configured free window.
        // A fee applies only inside that window.
        double fee = 0;

        final withinFreeWindow =
            hoursUntilService < freeCancellationHours;

        if (withinFreeWindow) {
          if (feeType == 'percent') {
            fee = amount * feeValue / 100;
          } else if (feeType == 'fixed') {
            fee = feeValue;
          }
        }

        // A fee cannot exceed the booking amount.
        fee = fee.clamp(0, amount).toDouble();

        // 8. Calculate refund.
        final refund = paid && refundEnabled
            ? (amount - fee).clamp(0, amount).toDouble()
            : 0.0;

        final refundStatus =
        !paid || !refundEnabled || refund <= 0
            ? 'not_required'
            : 'pending';

        final expectedRefundDate =
        refundStatus == 'pending'
            ? Timestamp.fromDate(
          now.add(
            Duration(days: refundProcessingDays),
          ),
        )
            : null;

        // 9. Save policy snapshot.
        final policySnapshot = <String, dynamic>{
          'cancellationEnabled': true,
          'freeCancellationHours': freeCancellationHours,
          'cancellationFeeType': feeType,
          'cancellationFee': feeValue,
          'refundEnabled': refundEnabled,
          'refundProcessingDays': refundProcessingDays,
        };

        // 10. Save cancellation record.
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
          'refundExpectedBy': expectedRefundDate,
          'policySnapshot': policySnapshot,
          'createdAt': FieldValue.serverTimestamp(),
        };

        // 11. Update booking.
        tx.update(bookingRef, {
          'status': 'cancelled',
          'isActive': false,
          'cancelReason': reason,
          'cancelledAt': FieldValue.serverTimestamp(),
          'cancellationFee': paid ? fee : 0,
          'refundAmount': refund,
          'refundStatus': refundStatus,
          'refundProcessingDays': refundProcessingDays,
          'refundExpectedBy': expectedRefundDate,
          'cancellationPolicySnapshot': policySnapshot,
          'cancellationId': cancellationRef.id,
        });

        tx.set(cancellationRef, cancellationData);

        return CancellationResult(
          success: true,
          message: 'Booking cancelled successfully.',
          cancellationFee: paid ? fee : 0,
          refundAmount: refund,
        );
      });
    } on FirebaseException catch (e) {
      return CancellationResult(
        success: false,
        message: e.message ?? 'Unable to cancel booking. Please try again.',
      );
    } catch (e) {
      return const CancellationResult(
        success: false,
        message: 'Unable to cancel booking. Please try again.',
      );
    }
  }

  double _number(dynamic value, {
    required double fallback,
  }) {
    if (value is num) {
      return value.toDouble();
    }

    return double.tryParse(value?.toString() ?? '') ?? fallback;
  }
}