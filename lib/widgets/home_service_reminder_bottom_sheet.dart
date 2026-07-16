import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../screens/service_detail_page.dart';

class ServiceReminderBottomSheet extends StatelessWidget {

  final QueryDocumentSnapshot
  reminderDoc;

  final Map<String, dynamic>
  reminderData;

  const ServiceReminderBottomSheet({

    super.key,

    required this.reminderDoc,

    required this.reminderData,
  });

  @override
  Widget build(BuildContext context) {
    return Container(

      padding:
      const EdgeInsets.fromLTRB(
        22,
        14,
        22,
        28,
      ),

      decoration: const BoxDecoration(

        color: Colors.white,

        borderRadius:
        BorderRadius.vertical(
          top: Radius.circular(32),
        ),
      ),

      child: Column(

        mainAxisSize:
        MainAxisSize.min,

        children: [

          /// HANDLE
          Container(
            width: 46,
            height: 5,

            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius:
              BorderRadius.circular(20),
            ),
          ),

          const SizedBox(height: 24),

          /// ICON
          Container(
            height: 84,
            width: 84,

            child: Image.asset(
              "assets/images/icons/service_reminder_icon.png",
            ),
          ),

          const SizedBox(height: 22),

          /// TITLE
          const Text(

            "Time for your next service",

            textAlign: TextAlign.center,

            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1A1A1A),
            ),
          ),

          const SizedBox(height: 10),

          /// SERVICE
          Text(

            reminderData["serviceName"],

            textAlign: TextAlign.center,

            style: TextStyle(
              fontSize: 18,
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w400,
            ),
          ),

          const SizedBox(height: 14),

          /// DESCRIPTION
          Text(

            "Your previous service was completed a while ago. Book again to keep everything clean and professionally maintained.",

            textAlign: TextAlign.center,

            style: TextStyle(
              fontSize: 14,
              height: 1.6,
              color: Colors.grey,
            ),
          ),

          const SizedBox(height: 28),

          /// BUTTONS
          Row(
            children: [

              /// LATER
              Expanded(
                child: TextButton(

                  style:
                  TextButton.styleFrom(

                    padding:
                    const EdgeInsets.symmetric(
                      vertical: 16,
                    ),

                    shape:
                    RoundedRectangleBorder(
                      borderRadius:
                      BorderRadius.circular(40),
                    ),

                    backgroundColor:
                    Colors.grey.shade100,
                  ),

                  onPressed: () async {
                    await reminderDoc.reference
                        .update({

                      "nextReminderDate":
                      Timestamp.fromDate(

                        DateTime.now().add(
                          const Duration(days: 7),
                        ),
                      ),

                      "updatedAt":
                      FieldValue.serverTimestamp(),
                    });

                    Navigator.pop(context);
                  },

                  child: Text(

                    "Later",

                    style: TextStyle(
                      color: Colors.grey.shade800,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 14),

              /// BOOK AGAIN
              Expanded(
                flex: 2,

                child: Container(

                  height: 54,

                  decoration: BoxDecoration(

                    borderRadius:
                    BorderRadius.circular(40),

                    gradient:
                    const LinearGradient(

                      colors: [
                        Color(0xFFFF8A00),
                        Color(0xFFFF5E00),
                      ],
                    ),

                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.08),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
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
                        BorderRadius.circular(40),
                      ),
                    ),

                    onPressed: () {
                      Navigator.pop(context);

                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              ServiceDetailPage(
                                serviceId:
                                reminderData["serviceId"],
                              ),
                        ),
                      );
                    },

                    child: const Row(

                      mainAxisAlignment:
                      MainAxisAlignment.center,

                      children: [

                        Text(
                          "Book Again",

                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),

                        SizedBox(width: 8),

                        Icon(
                          Icons.arrow_forward_rounded,
                          color: Colors.white,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}