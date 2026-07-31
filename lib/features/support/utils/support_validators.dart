import 'package:flutter/material.dart';

import 'package:the_wash/models/support_category_model.dart';

/// ============================================================================
/// Support Validators
/// ============================================================================

class SupportValidators {
  SupportValidators._();

  //----------------------------------------------------------------------------
  // Subject
  //----------------------------------------------------------------------------

  static String? validateSubject(String? value) {
    final text = value?.trim() ?? '';

    if (text.isEmpty) {
      return 'Please enter the subject.';
    }

    if (text.length < 5) {
      return 'Subject must be at least 5 characters.';
    }

    if (text.length > 100) {
      return 'Subject cannot exceed 100 characters.';
    }

    return null;
  }

  //----------------------------------------------------------------------------
  // Description
  //----------------------------------------------------------------------------

  static String? validateDescription(String? value) {
    final text = value?.trim() ?? '';

    if (text.isEmpty) {
      return 'Please describe your issue.';
    }

    if (text.length < 20) {
      return 'Description must be at least 20 characters.';
    }

    if (text.length > 1000) {
      return 'Description cannot exceed 1000 characters.';
    }

    return null;
  }

  //----------------------------------------------------------------------------
  // Category
  //----------------------------------------------------------------------------

  static String? validateCategory(SupportCategoryModel? category,) {
    if (category == null) {
      return 'Please select an issue category.';
    }

    return null;
  }

  //----------------------------------------------------------------------------
  // Booking (Optional)
  //----------------------------------------------------------------------------

  static String? validateBooking({
    required bool bookingRequired,
    String? bookingId,
  }) {
    if (bookingRequired &&
        (bookingId == null || bookingId.isEmpty)) {
      return 'Please select a booking.';
    }

    return null;
  }

  //----------------------------------------------------------------------------
  // Character Counters
  //----------------------------------------------------------------------------

  static bool isSubjectLimitExceeded(String value,) {
    return value
        .trim()
        .length > 100;
  }

  static bool isDescriptionLimitExceeded(String value,) {
    return value
        .trim()
        .length > 1000;
  }

  //----------------------------------------------------------------------------
  // Remaining Characters
  //----------------------------------------------------------------------------

  static int remainingSubjectCharacters(String value,) {
    return 100 - value
        .trim()
        .length;
  }

  static int remainingDescriptionCharacters(String value,) {
    return 1000 - value
        .trim()
        .length;
  }

  //----------------------------------------------------------------------------
  // Convenience Check
  //----------------------------------------------------------------------------

  static bool isFormValid({
    required String subject,
    required String description,
    required SupportCategoryModel? category,
    bool bookingRequired = false,
    String? bookingId,
  }) {
    return validateSubject(subject) == null &&
        validateDescription(description) == null &&
        validateCategory(category) == null &&
        validateBooking(
          bookingRequired: bookingRequired,
          bookingId: bookingId,
        ) ==
            null;
  }

  //----------------------------------------------------------------------------
  // Show Error
  //----------------------------------------------------------------------------

  static void showValidationError(BuildContext context,
      String message,) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.red.shade700,
        ),
      );
  }
}