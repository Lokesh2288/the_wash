import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'otp_verification_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {

  final TextEditingController _phoneController = TextEditingController();
  final FirebaseAuth _auth = FirebaseAuth.instance;
  bool _isLoading = false;

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    String phone = _phoneController.text.trim();

    if (phone.isEmpty || phone.length < 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Enter valid mobile number")),
      );
      return;
    }

    setState(() => _isLoading = true);

    await _auth.verifyPhoneNumber(
      phoneNumber: "+91$phone",
      verificationCompleted: (PhoneAuthCredential credential) async {
        debugPrint('AUTO VERIFICATION COMPLETED');
        debugPrint('CREDENTIAL RECEIVED');
      },
      verificationFailed: (FirebaseAuthException e) {
        if (!mounted) return;
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message ?? "Verification Failed")),
        );
      },
      codeSent: (String verificationId, int? resendToken) {
        if (!mounted) return;
        setState(() => _isLoading = false);

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) =>
                OtpVerificationScreen(
                  verificationId: verificationId,
                  phoneNumber: phone,
                  resendToken: resendToken,
                ),
          ),
        );
      },
      codeAutoRetrievalTimeout: (String verificationId) {},
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [

          /// BACKGROUND IMAGE
          Positioned.fill(
            child: Image.asset(
              "assets/images/login_bg.png",
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
              alignment: Alignment.topCenter,
            ),
          ),

          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  /// 🔥 FIXED LOGO SPACING (NOT STICK TO TOP)
                  const SizedBox(height: 55),

                  Image.asset(
                    "assets/images/logo.png",
                    height: 36,
                  ),

                  const SizedBox(height: 32),

                  Text(
                    "Welcome to\nThe Wash Family!",
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w500,
                      height: 1.2,
                      letterSpacing: -0.3,
                      color: Color(0xFF2E2E2E),
                    ),
                  ),

                  const SizedBox(height: 16),

                  Text(
                    "To explore our cleaning services, please sign in or create an account with us.\nWe are happy to help!",
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w400,
                      height: 1.6,
                      letterSpacing: 0.1,
                      color: Color(0xFF2E2E2E),
                      // shadows: [
                      //   Shadow(
                      //     offset: Offset(0, 1),
                      //     blurRadius: 4,
                      //     color: Colors.black.withOpacity(0.15),
                      //   ),
                      // ],
                    ),
                  ),

                  /// PUSH INPUT TO BOTTOM
                  const Spacer(),

                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(0, 20, 0, 0),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [
                          Colors.white.withOpacity(0.95),
                          // strong at bottom
                          Colors.white.withOpacity(0.75),
                          Colors.white.withOpacity(0.4),
                          Colors.white.withOpacity(0.0),
                          // fully transparent top
                        ],
                        stops: const [0.0, 0.3, 0.6, 1.0],
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [

                        Text(
                          "You will receive a 6 digit code for phone number verification.",
                          style: TextStyle(
                            fontSize: 16,
                            color: Color(0xFF2E2E2E),
                            // shadows: [
                            //   Shadow(
                            //     offset: Offset(0, 1),
                            //     blurRadius: 3,
                            //     color: Colors.black.withOpacity(0.25),
                            //   ),
                            // ],
                          ),
                        ),

                        const SizedBox(height: 12),

                        /// INPUT (UNCHANGED)
                        Container(
                          decoration: BoxDecoration(
                            color: const Color(0xFFF2F2F2),
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: Row(
                            children: [
                              const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 16),
                                child: Text(
                                  "+91",
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              Container(
                                height: 24,
                                width: 1,
                                color: Colors.grey,
                              ),
                              Expanded(
                                child: TextField(
                                  controller: _phoneController,
                                  keyboardType: TextInputType.phone,
                                  decoration: const InputDecoration(
                                    hintText: "Mobile Number",
                                    border: InputBorder.none,
                                    contentPadding:
                                    EdgeInsets.symmetric(
                                        horizontal: 16, vertical: 18),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 18),

                        /// BUTTON (UNCHANGED)
                        SizedBox(
                          width: double.infinity,
                          height: 55,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              elevation: 0,
                              padding: EdgeInsets.zero,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(30),
                              ),
                            ),
                            onPressed: _isLoading ? null : _sendOtp,
                            child: Ink(
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    Color(0xFFFF5E00),
                                    Color(0xFFFF5E00),
                                  ],
                                ),
                                borderRadius: BorderRadius.all(
                                    Radius.circular(30)),
                              ),
                              child: Container(
                                alignment: Alignment.center,
                                child: _isLoading
                                    ? const CircularProgressIndicator(
                                  color: Colors.white,
                                )
                                    : const Text(
                                  "Continue to verify",
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w500,
                                    letterSpacing: -0.3,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 28),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}