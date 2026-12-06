import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../services/referral_service.dart';

class UpdateUserInfoScreen extends StatefulWidget {
  const UpdateUserInfoScreen({super.key});

  @override
  State<UpdateUserInfoScreen> createState() => _UpdateUserInfoScreenState();
}

class _UpdateUserInfoScreenState extends State<UpdateUserInfoScreen> {
  static const Color _accentColor = Color(0xFFFF5E00);
  static const Color _accentLightColor = Color(0xFFFF8A00);
  static const Color _textPrimary = Color(0xFF1F2937);

  final _formKey = GlobalKey<FormState>();
  final User? user = FirebaseAuth.instance.currentUser;

  final TextEditingController nameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final referralController = TextEditingController();

  bool isLoading = false;
  bool isFirstTimeUser = false;
  String originalPhone = "";
  String? _verificationId;
  String? myReferralCode;

  File? profileImage;
  String? profileImageUrl;
  bool isUploadingImage = false;

  @override
  void initState() {
    super.initState();
    loadUser();
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    referralController.dispose();
    super.dispose();
  }

  // ================= LOGIC FUNCTIONS =================

  String generateReferralCode(String uid) {
    return "TW${uid.substring(0, 5).toUpperCase()}";
  }

  String normalizePhone(String input) {
    String phone = input.trim().replaceAll(" ", "");
    if (phone.startsWith("+")) {
      return phone;
    } else if (phone.startsWith("0")) {
      return "+91${phone.substring(1)}";
    } else {
      return "+91$phone";
    }
  }

  Future<void> loadUser() async {
    if (user == null) return;
    setState(() => isLoading = true);

    final doc = await FirebaseFirestore.instance
        .collection("users")
        .doc(user!.uid)
        .get();

    final pendingReferral = await ReferralService.getReferralCode();

    if (pendingReferral != null && referralController.text.isEmpty) {
      referralController.text = pendingReferral;
    }

    if (doc.exists) {
      final data = doc.data()!;
      nameController.text = data["name"] ?? "";
      emailController.text = data["email"] ?? "";
      myReferralCode = data["referralCode"];

      profileImageUrl = data["profileImage"];

      String phone = data["phone"] ?? user!.phoneNumber ?? "";
      phoneController.text = phone.replaceAll("+91", "");
      originalPhone = normalizePhone(phone);
      isFirstTimeUser = data["profileCompleted"] != true;
    } else {
      String phone = user!.phoneNumber ?? "";
      phoneController.text = phone.replaceAll("+91", "");
      originalPhone = normalizePhone(phone);
      isFirstTimeUser = true;
    }

    if (mounted) setState(() => isLoading = false);
  }

  Future<void> saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    String newFormatted = normalizePhone(phoneController.text);

    if (newFormatted != originalPhone) {
      await sendOtp(newFormatted);
      return;
    }

    await updateProfileData();
  }

  Future<void> updateProfileData() async {
    if (user == null) return;

    setState(() => isLoading = true);

    try {
      String uid = user!.uid;
      final userRef = FirebaseFirestore.instance.collection("users").doc(uid);
      final userDoc = await userRef.get();

      String referralCode =
      (userDoc.exists && userDoc.data()?["referralCode"] != null)
          ? userDoc["referralCode"]
          : generateReferralCode(uid);

      String enteredReferral = referralController.text.trim();

      if (enteredReferral.isEmpty) {
        final autoReferral = await ReferralService.getReferralCode();

        if (autoReferral != null) {
          enteredReferral = autoReferral;
        }
      }
      String? referredByUid;

      if (enteredReferral.isNotEmpty) {
        final refDoc = await FirebaseFirestore.instance
            .collection("referralCodes")
            .doc(enteredReferral)
            .get();

        if (refDoc.exists) {
          referredByUid = refDoc["uid"] as String;

          if (referredByUid == uid) {
            _showSnackBar("You cannot use your own referral code");
            return;
          }
        } else {
          _showSnackBar("Invalid referral code");
          return;
        }
      }
      await userRef.set({
        "name": nameController.text.trim(),
        "email": emailController.text.trim(),
        "phone": phoneController.text.trim(),
        "profileImage": profileImageUrl,
        "referralCode": referralCode,
        "referredBy": referredByUid,
        "profileCompleted": true,
        "updatedAt": FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      await FirebaseFirestore.instance
          .collection("referralCodes")
          .doc(referralCode)
          .set({
        "uid": uid,
        "createdAt": FieldValue.serverTimestamp(),
      });

      if (referredByUid != null) {
        await ReferralService.clearReferralCode();
      }

      if (mounted) {
        Navigator.pop(context);
      }
    } catch (e, st) {
      debugPrint("updateProfileData error: $e");
      debugPrintStack(stackTrace: st);
      _showSnackBar(e.toString());
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  Future<void> sendOtp(String formattedPhone) async {
    if (user == null) return;
    try {
      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: formattedPhone,
        verificationCompleted: (credential) async {
          await user!.updatePhoneNumber(credential);
          originalPhone = formattedPhone;
          await updateProfileData();
        },
        verificationFailed: (e) =>
            _showSnackBar(e.message ?? "Verification failed"),
        codeSent: (verificationId, _) {
          _verificationId = verificationId;
          showOtpDialog(formattedPhone);
        },
        codeAutoRetrievalTimeout: (vId) => _verificationId = vId,
      );
    } catch (e) {
      _showSnackBar("Something went wrong");
    }
  }

  Future<void> pickProfileImage() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 70,
      );

      if (picked == null) return;

      setState(() => isUploadingImage = true);

      final dir = await getTemporaryDirectory();

      final targetPath =
          "${dir.path}/${DateTime
          .now()
          .millisecondsSinceEpoch}.jpg";

      final compressed = await FlutterImageCompress.compressAndGetFile(
        picked.path,
        targetPath,
        quality: 35,
        minWidth: 400,
        minHeight: 400,
      );

      if (compressed == null) {
        setState(() => isUploadingImage = false);
        return;
      }

      final file = File(compressed.path);

      final fileSize = await file.length();

      // 15KB max size
      if (fileSize > 25 * 1024) {
        _showSnackBar(
          "Image must be smaller than 15KB. Please choose another image.",
        );
        setState(() => isUploadingImage = false);
        return;
      }

      profileImage = file;

      await uploadProfileImage();

      setState(() => isUploadingImage = false);
    } catch (e) {
      setState(() => isUploadingImage = false);
      _showSnackBar("Failed to pick image");
    }
  }

  Future<void> uploadProfileImage() async {
    if (profileImage == null || user == null) return;

    try {
      final ref = FirebaseStorage.instance
          .ref()
          .child("users")
          .child(user!.uid)
          .child("profile.jpg");

      await ref.putFile(profileImage!);

      final url = await ref.getDownloadURL();

      profileImageUrl = url;

      await FirebaseFirestore.instance
          .collection("users")
          .doc(user!.uid)
          .set({
        "profileImage": url,
      }, SetOptions(merge: true));

      setState(() {});

      _showSnackBar("Profile image updated");
    } catch (e) {
      debugPrint("UPLOAD ERROR: $e");
      _showSnackBar(e.toString());
    }
  }

  Future<void> updateFromGoogle() async {
    try {
      final GoogleSignIn googleSignIn = GoogleSignIn.instance;

      await googleSignIn.initialize();

      final GoogleSignInAccount googleUser = await googleSignIn.authenticate();

      final googleAuth = googleUser.authentication;

      final currentUser = FirebaseAuth.instance.currentUser;

      if (currentUser == null) return;

      // CHECK IF GOOGLE ALREADY LINKED
      bool alreadyLinked = currentUser.providerData.any(
            (provider) => provider.providerId == "google.com",
      );

      // LINK ONLY FIRST TIME
      if (!alreadyLinked) {
        final credential = GoogleAuthProvider.credential(
          idToken: googleAuth.idToken,
        );

        await currentUser.linkWithCredential(
          credential,
        );
      }

      // UPDATE DETAILS
      nameController.text = googleUser.displayName ?? nameController.text;

      emailController.text = googleUser.email;

      if (googleUser.photoUrl != null) {
        profileImageUrl = googleUser.photoUrl;

        await FirebaseFirestore.instance
            .collection("users")
            .doc(currentUser.uid)
            .set({
          "name": googleUser.displayName,
          "email": googleUser.email,
          "profileImage": googleUser.photoUrl,
          "updatedAt": FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }

      setState(() {});

      _showSnackBar(
        "Google details updated",
      );
    } catch (e) {
      debugPrint(e.toString());

      _showSnackBar(
        "Failed to update details",
      );
    }
  }

  void _showSnackBar(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  // ================= MODERN UI COMPONENTS =================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: _textPrimary,
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          isFirstTimeUser ? "Complete Profile" : "Profile Settings",
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: _textPrimary,
            letterSpacing: -0.3,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(
            height: 1,
            thickness: 1,
            color: Colors.grey.shade300,
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomButton(),
      body: isLoading
          ? const Center(
        child: CircularProgressIndicator(color: _accentColor),
      )
          : Form(
        key: _formKey,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 18),
              _buildAvatarHeader(),
              const SizedBox(height: 22),
              Text(
                "Personal details",
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade700,
                ),
              ),
              const SizedBox(height: 10),
              _buildInputGroup([
                _modernField(
                  controller: nameController,
                  label: "Full Name",
                  icon: Icons.person_outline,
                  validatorMsg: "Enter your name",
                ),
                _modernField(
                  controller: emailController,
                  label: "Email Address",
                  icon: Icons.mail_outline,
                  validatorMsg: "Enter email",
                  keyboardType: TextInputType.emailAddress,
                ),
                _modernField(
                  controller: phoneController,
                  label: "Phone Number",
                  icon: Icons.phone_iphone,
                  prefixText: "+91 ",
                  readOnly: !isFirstTimeUser,
                  validatorMsg: "Enter phone number",
                ),
              ]),
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.grey.shade300,
                    width: 1.2,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3F4F6),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: Colors.grey.shade300,
                              width: 1,
                            ),
                          ),
                          child: const Icon(
                            Icons.sync_rounded,
                            color: _accentColor,
                            size: 19,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Text(
                          "Quick Update",
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                            color: _textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "Update your profile details directly from Google account.",
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 12.5,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: OutlinedButton.icon(
                        onPressed: updateFromGoogle,
                        icon: Image.network(
                          'https://cdn-icons-png.flaticon.com/512/281/281764.png',
                          height: 19,
                        ),
                        label: const Text(
                          "Update/Add Details with Google",
                          style: TextStyle(
                            color: _textPrimary,
                            fontWeight: FontWeight.w600,
                            fontSize: 13.5,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: Colors.white,
                          side: BorderSide(
                            color: Colors.grey.shade300,
                            width: 1.2,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Text(
                "Offers & referrals",
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade700,
                ),
              ),
              const SizedBox(height: 10),
              _buildInputGroup([
                _modernField(
                  controller: referralController,
                  label: "Referral Code",
                  hint: "Optional code for bonus",
                  icon: Icons.redeem_outlined,
                  readOnly: !isFirstTimeUser,
                ),
              ]),
              const SizedBox(height: 28),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAvatarHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade300, width: 1.2),
      ),
      child: Column(
        children: [
          Stack(
            children: [
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: _accentColor.withOpacity(0.55),
                    width: 1.5,
                  ),
                ),
                child: CircleAvatar(
                  radius: 48,
                  backgroundColor: const Color(0xFFF3F4F6),
                  backgroundImage: profileImage != null
                      ? FileImage(profileImage!)
                      : (profileImageUrl != null
                      ? NetworkImage(profileImageUrl!)
                      : null) as ImageProvider?,
                  child: profileImage == null && profileImageUrl == null
                      ? Icon(
                    Icons.person_outline_rounded,
                    size: 48,
                    color: Colors.grey.shade500,
                  )
                      : null,
                ),
              ),
              Positioned(
                bottom: 0,
                right: 2,
                child: Material(
                  color: _accentColor,
                  shape: CircleBorder(
                    side: const BorderSide(color: Colors.white, width: 2),
                  ),
                  child: InkWell(
                    onTap: isUploadingImage ? null : pickProfileImage,
                    customBorder: const CircleBorder(),
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: isUploadingImage
                          ? const SizedBox(
                        height: 14,
                        width: 14,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                          : const Icon(
                        Icons.camera_alt_outlined,
                        color: Colors.white,
                        size: 15,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            "Upload profile photo",
            style: TextStyle(
              color: _textPrimary,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            "Image size must be less than 15KB",
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 11.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputGroup(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade300, width: 1.2),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(children: children),
    );
  }

  Widget _modernField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? hint,
    String? validatorMsg,
    String? prefixText,
    bool readOnly = false,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: TextFormField(
        controller: controller,
        readOnly: readOnly,
        keyboardType: keyboardType,
        style: const TextStyle(
          fontSize: 14.5,
          fontWeight: FontWeight.w500,
          color: _textPrimary,
        ),
        validator: (value) =>
        value == null || value.isEmpty ? validatorMsg : null,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(
            color: Colors.grey.shade600,
            fontSize: 13.5,
          ),
          floatingLabelStyle: const TextStyle(
            color: _accentColor,
            fontWeight: FontWeight.w600,
          ),
          hintText: hint,
          hintStyle: TextStyle(
            color: Colors.grey.shade400,
            fontSize: 13.5,
          ),
          prefixIcon: Icon(
            icon,
            color: Colors.grey.shade600,
            size: 20,
          ),
          prefixText: prefixText,
          filled: true,
          fillColor: readOnly ? const Color(0xFFF9FAFB) : Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 13,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade300, width: 1.2),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade300, width: 1.2),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: _accentColor, width: 1.5),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomButton() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: Colors.grey.shade300, width: 1.2),
        ),
      ),
      child: SizedBox(
        height: 52,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: isLoading
                ? null
                : const LinearGradient(
              colors: [_accentLightColor, _accentColor],
            ),
            color: isLoading ? Colors.grey.shade300 : null,
            borderRadius: BorderRadius.circular(30),
          ),
          child: ElevatedButton(
            onPressed: isLoading ? null : saveProfile,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              disabledBackgroundColor: Colors.transparent,
              shadowColor: Colors.transparent,
              padding: EdgeInsets.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
            ),
            child: isLoading
                ? const SizedBox(
              height: 22,
              width: 22,
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 2,
              ),
            )
                : Text(
              isFirstTimeUser ? "COMPLETE REGISTRATION" : "SAVE CHANGES",
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 15,
                letterSpacing: 0.3,
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ================= OTP DIALOG =================

  void showOtpDialog(String newPhone) {
    List<TextEditingController> otpControllers =
    List.generate(6, (_) => TextEditingController());
    List<FocusNode> focusNodes = List.generate(6, (_) => FocusNode());
    bool verifying = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            String otp = otpControllers.map((e) => e.text).join();
            return Dialog(
              backgroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(color: Colors.grey.shade300, width: 1.2),
              ),
              child: Padding(
                padding: const EdgeInsets.all(22),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3F4F6),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.grey.shade300,
                          width: 1.2,
                        ),
                      ),
                      child: const Icon(
                        Icons.mark_email_read_outlined,
                        size: 36,
                        color: _accentColor,
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      "Verify Phone",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: _textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      "Enter the code sent to $newPhone",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 22),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: List.generate(6, (index) {
                        return SizedBox(
                          width: 38,
                          child: TextField(
                            controller: otpControllers[index],
                            focusNode: focusNodes[index],
                            textAlign: TextAlign.center,
                            keyboardType: TextInputType.number,
                            maxLength: 1,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: _textPrimary,
                            ),
                            decoration: InputDecoration(
                              counterText: "",
                              enabledBorder: UnderlineInputBorder(
                                borderSide: BorderSide(
                                  color: Colors.grey.shade300,
                                  width: 1.5,
                                ),
                              ),
                              focusedBorder: const UnderlineInputBorder(
                                borderSide: BorderSide(
                                  color: _accentColor,
                                  width: 2,
                                ),
                              ),
                            ),
                            onChanged: (v) {
                              if (v.isNotEmpty && index < 5) {
                                focusNodes[index + 1].requestFocus();
                              }
                              if (v.isEmpty && index > 0) {
                                focusNodes[index - 1].requestFocus();
                              }
                            },
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 26),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                          otp.length == 6 ? _accentColor : Colors.grey.shade300,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: otp.length != 6 || verifying
                            ? null
                            : () async {
                          setModalState(() => verifying = true);
                          try {
                            final credential =
                            PhoneAuthProvider.credential(
                              verificationId: _verificationId!,
                              smsCode: otp,
                            );
                            await user!.updatePhoneNumber(credential);
                            originalPhone = newPhone;
                            if (!context.mounted) return;
                            Navigator.pop(context);
                            await updateProfileData();
                          } catch (e) {
                            setModalState(() => verifying = false);
                            _showSnackBar("Invalid OTP");
                          }
                        },
                        child: verifying
                            ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                            : const Text(
                          "VERIFY",
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(
                        "Cancel",
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}