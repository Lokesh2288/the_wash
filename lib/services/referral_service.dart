import 'package:shared_preferences/shared_preferences.dart';

class ReferralService {

  static Future<void> saveReferralCode(String code) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(
      "pending_referral_code",
      code,
    );
  }

  static Future<String?> getReferralCode() async {
    final prefs = await SharedPreferences.getInstance();

    return prefs.getString(
      "pending_referral_code",
    );
  }

  static Future<void> clearReferralCode() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.remove(
      "pending_referral_code",
    );
  }
}