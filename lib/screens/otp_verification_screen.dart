import 'dart:ui';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:sms_autofill/sms_autofill.dart';
import 'package:flutter/services.dart';
import 'home_screen.dart';
import 'update_user_info_screen.dart';
import '../services/notification_service.dart';
import '../services/settings_service.dart';

class OtpVerificationScreen extends StatefulWidget {
  String verificationId;
  final String phoneNumber;
  final int? resendToken;

  OtpVerificationScreen({
    super.key,
    required this.verificationId,
    required this.phoneNumber,
    this.resendToken,
  });

  @override
  State<OtpVerificationScreen> createState() =>
      _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen>
    with TickerProviderStateMixin, CodeAutoFill {

  static const int otpLength = 6;

  final FirebaseAuth _auth = FirebaseAuth.instance;

  late List<TextEditingController> _controllers;
  late List<FocusNode> _focusNodes;

  bool _isLoading = false;

  // Resend
  int _secondsRemaining = 30;
  bool _canResend = false;
  int? _resendToken;
  Timer? _timer;
  Timer? _autoVerifyTimer;
  bool _autoVerifyScheduled = false;
  int _resendAttempts = 0;
  static const int _maxResendAttempts = 3;

  // Animations
  late AnimationController _shakeController;
  late Animation<double> _shakeAnimation;
  late AnimationController _successController;

  @override
  void initState() {
    super.initState();

    _controllers =
        List.generate(otpLength, (_) => TextEditingController());
    _focusNodes =
        List.generate(otpLength, (_) => FocusNode());

    _resendToken = widget.resendToken;
    _startTimer();
    listenForCode(); // Android SMS Retriever autofill
    _initAnimations();
  }

  void _initAnimations() {
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );

    _shakeAnimation =
        Tween<double>(begin: 0, end: 12).animate(
          CurvedAnimation(
              parent: _shakeController, curve: Curves.elasticIn),
        );

    _successController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
  }

  @override
  void dispose() {
    cancel();
    _timer?.cancel();
    _autoVerifyTimer?.cancel();
    _shakeController.dispose();
    _successController.dispose();
    for (var c in _controllers) {
      c.dispose();
    }
    for (var f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  // Android SMS Retriever autofill.
  @override
  void codeUpdated() {
    final receivedCode = (code ?? '').replaceAll(RegExp(r'\D'), '');

    if (receivedCode.length != otpLength || _isLoading) return;

    _autoVerifyTimer?.cancel();

    setState(() {
      for (int i = 0; i < otpLength; i++) {
        _controllers[i].text = receivedCode[i];
      }
    });

    _scheduleAutoVerification();
  }

  void _scheduleAutoVerification() {
    if (_isLoading || _getOtp().length != otpLength) return;

    _autoVerifyTimer?.cancel();
    _autoVerifyScheduled = true;

    // A short delay allows all six fields to finish updating before Firebase
    // receives the credential. The Verify button remains available as fallback.
    _autoVerifyTimer = Timer(const Duration(milliseconds: 400), () {
      if (mounted && !_isLoading && _autoVerifyScheduled) {
        _verifyOtp();
      }
    });
  }

  void _startTimer() {
    _secondsRemaining = 30;
    _canResend = false;
    _timer?.cancel();

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsRemaining > 0) {
        setState(() => _secondsRemaining--);
      } else {
        if (_resendAttempts < _maxResendAttempts) {
          setState(() => _canResend = true);
        }
        timer.cancel();
      }
    });
  }

  Future<void> _resendOtp() async {
    if (!_canResend) return;

    if (_resendAttempts >= _maxResendAttempts) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Resend limit reached")),
      );
      return;
    }

    _resendAttempts++;
    _autoVerifyTimer?.cancel();
    _autoVerifyScheduled = false;
    cancel();
    listenForCode();

    await _auth.verifyPhoneNumber(
      phoneNumber: "+91${widget.phoneNumber}",
      forceResendingToken: _resendToken,
      verificationCompleted: (_) {},
      verificationFailed: (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message ?? "Resend Failed")),
        );
      },
      codeSent: (verificationId, resendToken) {
        if (!mounted) return;
        widget.verificationId = verificationId;
        _resendToken = resendToken;
        for (final controller in _controllers) {
          controller.clear();
        }
        _startTimer();

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(
                  "OTP Resent ($_resendAttempts/$_maxResendAttempts)")),
        );
      },
      codeAutoRetrievalTimeout: (_) {},
    );
  }

  String _getOtp() =>
      _controllers.map((c) => c.text).join();

  Future<void> _verifyOtp() async {
    if (_isLoading) return;

    final otp = _getOtp().trim();

    if (otp.length != otpLength) return;

    _autoVerifyTimer?.cancel();
    _autoVerifyScheduled = false;
    setState(() => _isLoading = true);

    String stage = 'OTP verification';

    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: widget.verificationId,
        smsCode: otp,
      );

      // STEP 1: Firebase Authentication
      final userCredential = await _auth.signInWithCredential(credential);

      final user = userCredential.user;

      if (user == null) {
        throw Exception('Firebase authentication returned no user.');
      }

      debugPrint('AUTHENTICATION SUCCESS');
      debugPrint('USER UID: ${user.uid}');
      debugPrint('PHONE: ${user.phoneNumber}');

      stage = 'Notification settings';

      // STEP 2: Create default notification settings
      await SettingsService.createDefaultSettings(user.uid);

      stage = 'Loading user profile';

      // STEP 3: Fetch user profile
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      if (!mounted) return;

      await _successController.forward();

      if (!mounted) return;

      // STEP 4: Navigation
      if (!doc.exists || doc.data()?['name'] == null) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (_) => const UpdateUserInfoScreen(),
          ),
              (route) => false,
        );
      } else {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (_) => const HomeScreen(),
          ),
              (route) => false,
        );
      }
    } on FirebaseAuthException catch (e) {
      debugPrint('FIREBASE AUTH ERROR: ${e.code}');
      debugPrint('FIREBASE AUTH MESSAGE: ${e.message}');

      if (!mounted) return;

      String message;

      switch (e.code) {
        case 'invalid-verification-code':
          message = 'Invalid OTP. Please check the verification code.';
          break;

        case 'session-expired':
          message = 'OTP expired. Please request a new code.';
          break;

        case 'invalid-verification-id':
          message = 'Verification session invalid. Please try again.';
          break;

        case 'credential-already-in-use':
          message =
          'This phone number is already associated with another account.';
          break;

        default:
          message = e.message ?? 'Authentication failed.';
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } catch (e, stackTrace) {
      debugPrint('ERROR STAGE: $stage');
      debugPrint('ERROR DETAILS: $e');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            stage == 'OTP verification'
                ? 'Unable to verify OTP. Please try again.'
                : 'Login successful, but $stage failed. Please try again.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Widget _otpBox(int index) {
    return AnimatedBuilder(
      animation: _shakeController,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(_shakeAnimation.value, 0),
          child: child,
        );
      },

      child: SizedBox(
        width: 50,
        height: 60,

        child: RawKeyboardListener(
          focusNode: FocusNode(),

          onKey: (event) {

            /// BACKSPACE ON EMPTY FIELD
            if (event is RawKeyDownEvent &&
                event.logicalKey == LogicalKeyboardKey.backspace) {
              if (_controllers[index].text.isEmpty &&
                  index > 0) {

                /// MOVE TO PREVIOUS
                FocusScope.of(context)
                    .requestFocus(_focusNodes[index - 1]);

                /// DELETE PREVIOUS VALUE
                _controllers[index - 1].clear();
              }
            }
          },

          child: TextField(
            controller: _controllers[index],
            focusNode: _focusNodes[index],
            keyboardType: TextInputType.number,
            autofillHints: const [AutofillHints.oneTimeCode],
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            textInputAction: TextInputAction.next,
            textAlign: TextAlign.center,
            maxLength: 1,

            onChanged: (value) {

              /// FORWARD
              if (value.isNotEmpty) {

                /// KEEP ONLY LAST CHAR
                if (value.length > 1) {
                  _controllers[index].text =
                      value.substring(value.length - 1);

                  _controllers[index].selection =
                  const TextSelection.collapsed(offset: 1);
                }

                /// NEXT FIELD
                if (index < otpLength - 1) {
                  FocusScope.of(context)
                      .requestFocus(_focusNodes[index + 1]);
                }
              }

              /// AUTO VERIFY WHEN ALL SIX DIGITS ARE ENTERED.
              if (_getOtp().length == otpLength && !_isLoading) {
                _scheduleAutoVerification();
              } else {
                _autoVerifyTimer?.cancel();
                _autoVerifyScheduled = false;
              }
            },

            decoration: InputDecoration(
              counterText: "",
              filled: true,
              fillColor: const Color(0xFFF2F2F2),

              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _maskedPhone() {
    final phone = widget.phoneNumber;
    return "${phone.substring(0, 3)} *** ${phone.substring(phone.length - 4)}";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [

          /// BACKGROUND IMAGE (SAME AS LOGIN)
          Positioned.fill(
            child: Image.asset(
              "assets/images/login_bg.png",
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
            ),
          ),

          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  const SizedBox(height: 55),

                  /// LOGO (OPTIONAL - REMOVE IF NOT NEEDED)
                  Image.asset(
                    "assets/images/logo.png",
                    height: 36,
                  ),

                  const SizedBox(height: 32),

                  /// TITLE
                  Text(
                    "Enter verification code",
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w500,
                      height: 1.2,
                      letterSpacing: -0.3,
                      color: Color(0xFF2E2E2E),
                    ),
                  ),

                  const SizedBox(height: 16),

                  /// SUBTEXT
                  Text(
                    "We have sent a 6 digit verification code to \n+91 ${_maskedPhone()}",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w400,
                      height: 1.6,
                      // letterSpacing: 0.1,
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

                  const Spacer(),

                  /// BOTTOM GRADIENT AREA (SAME AS LOGIN)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(0, 20, 0, 0),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [
                          Colors.white.withOpacity(0.95),
                          Colors.white.withOpacity(0.75),
                          Colors.white.withOpacity(0.4),
                          Colors.white.withOpacity(0.0),
                        ],
                        stops: const [0.0, 0.3, 0.6, 1.0],
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [

                        /// OTP BOXES
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: List.generate(6, _otpBox),
                        ),

                        const SizedBox(height: 25),

                        /// BUTTON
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
                            onPressed: _isLoading ? null : _verifyOtp,
                            child: Ink(
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    Color(0xFFFF5E00),
                                    Color(0xFFFF5E00),
                                  ],
                                ),
                                borderRadius:
                                BorderRadius.all(Radius.circular(30)),
                              ),
                              child: Container(
                                alignment: Alignment.center,
                                child: _isLoading
                                    ? const CircularProgressIndicator(
                                    color: Colors.white)
                                    : const Text(
                                  "Verify Code",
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

                        const SizedBox(height: 20),

                        /// RESEND
                        Center(
                          child: GestureDetector(
                            onTap: _canResend ? _resendOtp : null,
                            child: Text(
                              _resendAttempts >= _maxResendAttempts
                                  ? "Resend limit reached"
                                  : _canResend
                                  ? "Resend Code"
                                  : "Resend Code in $_secondsRemaining s",
                              style: TextStyle(
                                decoration: TextDecoration.underline,
                                color: _canResend
                                    ? Colors.black
                                    : Colors.grey,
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