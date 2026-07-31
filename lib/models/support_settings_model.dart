import 'package:cloud_firestore/cloud_firestore.dart';

class SupportSettingsModel {
  final String supportTitle;

  final String supportDescription;

  final String workingHours;

  final String responseTime;

  final String phone;

  final String whatsapp;

  final String email;

  final bool callEnabled;

  final bool whatsappEnabled;

  final bool emailEnabled;

  final bool faqEnabled;

  final bool ticketEnabled;

  final bool isSupportOnline;

  final Timestamp? updatedAt;

  const SupportSettingsModel({
    required this.supportTitle,
    required this.supportDescription,
    required this.workingHours,
    required this.responseTime,
    required this.phone,
    required this.whatsapp,
    required this.email,
    required this.callEnabled,
    required this.whatsappEnabled,
    required this.emailEnabled,
    required this.faqEnabled,
    required this.ticketEnabled,
    required this.isSupportOnline,
    this.updatedAt,
  });

  factory SupportSettingsModel.empty() {
    return const SupportSettingsModel(
      supportTitle: "Support",
      supportDescription: "",
      workingHours: "",
      responseTime: "",
      phone: "",
      whatsapp: "",
      email: "",
      callEnabled: true,
      whatsappEnabled: true,
      emailEnabled: true,
      faqEnabled: true,
      ticketEnabled: true,
      isSupportOnline: false,
    );
  }

  factory SupportSettingsModel.fromMap(Map<String, dynamic>? map) {
    if (map == null) {
      return SupportSettingsModel.empty();
    }

    return SupportSettingsModel(
      supportTitle:
      map["supportTitle"] ?? "Support",

      supportDescription:
      map["supportDescription"] ?? "",

      workingHours:
      map["workingHours"] ?? "",

      responseTime:
      map["responseTime"] ?? "",

      phone:
      map["phone"]?.toString() ?? "",

      whatsapp:
      map["whatsapp"]?.toString() ?? "",

      email:
      map["email"] ?? "",

      callEnabled:
      map["callEnabled"] ?? true,

      whatsappEnabled:
      map["whatsappEnabled"] ?? true,

      emailEnabled:
      map["emailEnabled"] ?? true,

      faqEnabled:
      map["faqEnabled"] ?? true,

      ticketEnabled:
      map["ticketEnabled"] ?? true,

      isSupportOnline:
      map["isSupportOnline"] ?? false,

      updatedAt:
      map["updatedAt"],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      "supportTitle": supportTitle,
      "supportDescription": supportDescription,
      "workingHours": workingHours,
      "responseTime": responseTime,
      "phone": phone,
      "whatsapp": whatsapp,
      "email": email,
      "callEnabled": callEnabled,
      "whatsappEnabled": whatsappEnabled,
      "emailEnabled": emailEnabled,
      "faqEnabled": faqEnabled,
      "ticketEnabled": ticketEnabled,
      "isSupportOnline": isSupportOnline,
      "updatedAt": updatedAt,
    };
  }
}