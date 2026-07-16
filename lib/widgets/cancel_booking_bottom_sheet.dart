import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class CancelBookingBottomSheet {
  static Future<void> show({
    required BuildContext context,
    required String bookingId,
    required DateTime serviceDate,
    required Timestamp? bookingDate,
    required String status,
    required Future<void> Function(
        BuildContext context,
        String bookingId,
        DateTime serviceDate,
        Timestamp? bookingDate,
        String status,
        String reason,
        ) onCancel,
  }) async {
    final parentContext = context;
    String reason = "I booked by accident";

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
              ),
              padding: EdgeInsets.only(
                top: 12,
                left: 24,
                right: 24,
                bottom:
                MediaQuery
                    .of(context)
                    .viewInsets
                    .bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [

                  /// Drag Handle
                  Center(
                    child: Container(
                      width: 48,
                      height: 5,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius:
                        BorderRadius.circular(10),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  /// Header
                  Row(
                    mainAxisAlignment:
                    MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "Cancel Booking",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight:
                          FontWeight.w600,
                          color: Colors.black,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.close,
                          color: Colors.grey,
                        ),
                        onPressed: () =>
                            Navigator.pop(context),
                        padding: EdgeInsets.zero,
                        constraints:
                        const BoxConstraints(),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  /// Reason Title
                  const Text(
                    "Reason for cancelling",
                    style: TextStyle(
                      fontWeight:
                      FontWeight.w600,
                      fontSize: 15,
                      color: Colors.black87,
                    ),
                  ),

                  const SizedBox(height: 10),

                  /// Dropdown
                  DropdownButtonFormField<String>(
                    value: reason,
                    dropdownColor: Colors.white,
                    style: const TextStyle(
                      fontSize: 15,
                      color: Colors.black87,
                    ),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor:
                      const Color(0xFFF8F9FA),
                      contentPadding:
                      const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius:
                        BorderRadius.circular(14),
                        borderSide:
                        BorderSide.none,
                      ),
                      focusedBorder:
                      OutlineInputBorder(
                        borderRadius:
                        BorderRadius.circular(14),
                        borderSide:
                        const BorderSide(
                          color:
                          Color(0xFFFF8A00),
                          width: 1.5,
                        ),
                      ),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value:
                        "I booked by accident",
                        child: Text(
                            "I booked by accident"),
                      ),
                      DropdownMenuItem(
                        value:
                        "Changed my plans",
                        child:
                        Text("Changed my plans"),
                      ),
                      DropdownMenuItem(
                        value:
                        "Booked wrong service",
                        child: Text(
                            "Booked wrong service"),
                      ),
                      DropdownMenuItem(
                        value:
                        "Not available at home",
                        child: Text(
                            "Not available at home"),
                      ),
                      DropdownMenuItem(
                        value: "Agent delay",
                        child:
                        Text("Agent delay"),
                      ),
                      DropdownMenuItem(
                        value: "Other",
                        child: Text("Other"),
                      ),
                    ],
                    onChanged: (value) {
                      setState(() {
                        reason = value!;
                      });
                    },
                  ),

                  const SizedBox(height: 20),

                  /// Info Box
                  Container(
                    padding:
                    const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color:
                      const Color(0xFFE8F3FF),
                      borderRadius:
                      BorderRadius.circular(
                          16),
                    ),
                    child: Row(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.info_outline,
                          color:
                          Color(0xFF1565C0),
                          size: 20,
                        ),
                        const SizedBox(
                            width: 12),
                        Expanded(
                          child: Text(
                            "No cancellation fee accrued. You can reschedule your booking without penalty while your booking is pending provider confirmation.",
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors
                                  .blue.shade900,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 28),

                  /// Cancel Button
                  Container(
                    width: double.infinity,
                    height: 50,
                    decoration: BoxDecoration(
                      gradient:
                      const LinearGradient(
                        colors: [
                          Color(0xFFFF8A00),
                          Color(0xFFFF5E00),
                        ],
                      ),
                      borderRadius:
                      BorderRadius.circular(
                          30),
                    ),
                    child: ElevatedButton(
                      style:
                      ElevatedButton.styleFrom(
                        backgroundColor:
                        Colors.transparent,
                        shadowColor:
                        Colors.transparent,
                        shape:
                        RoundedRectangleBorder(
                          borderRadius:
                          BorderRadius
                              .circular(
                              30),
                        ),
                      ),
                      onPressed: () async {
                        Navigator.pop(
                            sheetContext);

                        await onCancel(
                          parentContext,
                          bookingId,
                          serviceDate,
                          bookingDate,
                          status,
                          reason,
                        );
                      },
                      child: const Text(
                        "Cancel Booking",
                        style: TextStyle(
                          color:
                          Colors.white,
                          fontSize: 16,
                          fontWeight:
                          FontWeight
                              .w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}