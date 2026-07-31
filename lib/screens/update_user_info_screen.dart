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

    final pendingReferral =
    await ReferralService.getReferralCode();

    if (pendingReferral != null &&
        referralController.text.isEmpty) {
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

    String uid = user!.uid;
    final userRef = FirebaseFirestore.instance.collection("users").doc(uid);
    final userDoc = await userRef.get();

    String referralCode = (userDoc.exists &&
        userDoc.data()?["referralCode"] != null)
        ? userDoc["referralCode"]
        : generateReferralCode(uid);

    String enteredReferral = referralController.text.trim();

    if (enteredReferral.isEmpty) {
      final autoReferral =
      await ReferralService.getReferralCode();

      if (autoReferral != null) {
        enteredReferral = autoReferral;
      }
    }
    String? referredByUid;

    if (enteredReferral.isNotEmpty) {
      final query = await FirebaseFirestore.instance
          .collection("users")
          .where("referralCode", isEqualTo: enteredReferral)
          .limit(1)
          .get();

      if (query.docs.isNotEmpty) {
        referredByUid = query.docs.first.id;
        if (referredByUid == uid) {
          _showSnackBar("You cannot use your own referral code");
          setState(() => isLoading = false);
          return;
        }
      } else {
        _showSnackBar("Invalid referral code");
        setState(() => isLoading = false);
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

    if (referredByUid != null) {
      await processReferralReward(referrerUid: referredByUid, newUserUid: uid);
      await ReferralService.clearReferralCode();
    }

    setState(() => isLoading = false);
    if (mounted) Navigator.pop(context);
  }

  Future<void> processReferralReward(
      {required String referrerUid, required String newUserUid}) async {
    final db = FirebaseFirestore.instance;
    final referrerRef = db.collection("users").doc(referrerUid);
    final newUserRef = db.collection("users").doc(newUserUid);

    await db.runTransaction((transaction) async {
      final referrerSnap = await transaction.get(referrerRef);
      final newUserSnap = await transaction.get(newUserRef);

      int referrerWallet = (referrerSnap.data()?["walletBalance"] ?? 0);
      int newUserWallet = (newUserSnap.data()?["walletBalance"] ?? 0);

      transaction.update(referrerRef, {
        "walletBalance": referrerWallet + 50,
        "referralCount": FieldValue.increment(1),
      });
      transaction.update(newUserRef, {
        "walletBalance": newUserWallet + 20,
      });

      final referralRef = db.collection("referrals").doc();
      transaction.set(referralRef, {
        "referrerUid": referrerUid,
        "newUserUid": newUserUid,
        "rewardGiven": true,
        "createdAt": FieldValue.serverTimestamp(),
      });
    });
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
      final GoogleSignIn googleSignIn =
          GoogleSignIn.instance;

      await googleSignIn.initialize();

      final GoogleSignInAccount googleUser =
      await googleSignIn.authenticate();

      final googleAuth =
          googleUser.authentication;

      final currentUser =
          FirebaseAuth.instance.currentUser;

      if (currentUser == null) return;

      // CHECK IF GOOGLE ALREADY LINKED
      bool alreadyLinked = currentUser.providerData.any(
            (provider) => provider.providerId == "google.com",
      );

      // LINK ONLY FIRST TIME
      if (!alreadyLinked) {
        final credential =
        GoogleAuthProvider.credential(
          idToken: googleAuth.idToken,
        );

        await currentUser.linkWithCredential(
          credential,
        );
      }

      // UPDATE DETAILS
      nameController.text =
          googleUser.displayName ?? nameController.text;

      emailController.text =
          googleUser.email;

      if (googleUser.photoUrl != null) {
        profileImageUrl =
            googleUser.photoUrl;

        await FirebaseFirestore.instance
            .collection("users")
            .doc(currentUser.uid)
            .set({
          "profileImage":
          googleUser.photoUrl,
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
      backgroundColor: const Color(0xFFF8F9FB),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(
              Icons.arrow_back_ios_new, color: Colors.black, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          isFirstTimeUser ? "Complete Profile" : "Profile Settings",
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Color(0xFF1F2937),
            letterSpacing: -0.4,
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomButton(),
      body: isLoading
          ? const Center(
          child: CircularProgressIndicator(color: Color(0xFFFF8A00)))
          : Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              _buildAvatarHeader(),
              const SizedBox(height: 30),
              const Text("PERSONAL DETAILS",
                  style: TextStyle(fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey,
                      letterSpacing: 1.2)),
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
              const SizedBox(height: 22),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 20,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.sync,
                          color: Color(0xFFFF8A00),
                        ),
                        SizedBox(width: 10),
                        Text(
                          "Quick Update",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      "Update your profile details directly from Google account.",
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: OutlinedButton.icon(
                        onPressed: updateFromGoogle,
                        icon: Image.network(
                          'https://cdn-icons-png.flaticon.com/512/281/281764.png',
                          height: 20,
                        ),
                        label: const Text(
                          "Update/Add Details with Google",
                          style: TextStyle(
                            color: Colors.black87,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: Colors.grey.shade300),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 25),
              const Text("OFFERS & REFERRALS",
                  style: TextStyle(fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey,
                      letterSpacing: 1.2)),
              const SizedBox(height: 10),
              _buildInputGroup([
                _modernField(
                  controller: referralController,
                  label: "Referral Code",
                  hint: "Optional code for bonus",
                  icon: Icons.redeem,
                  readOnly: !isFirstTimeUser,
                ),
              ]),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAvatarHeader() {
    return Center(
      child: Column(
        children: [
          Stack(
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: const Color(0xFFFF8A00).withOpacity(0.3),
                    width: 2,
                  ),
                ),
                child: CircleAvatar(
                  radius: 52,
                  backgroundColor: Colors.grey.shade100,
                  backgroundImage: profileImage != null
                      ? FileImage(profileImage!)
                      : (profileImageUrl != null
                      ? NetworkImage(profileImageUrl!)
                      : null) as ImageProvider?,
                  child: profileImage == null && profileImageUrl == null
                      ? Icon(
                    Icons.person,
                    size: 55,
                    color: Colors.grey[350],
                  )
                      : null,
                ),
              ),
              Positioned(
                bottom: 0,
                right: 4,
                child: GestureDetector(
                  onTap: isUploadingImage ? null : pickProfileImage,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(
                      color: Color(0xFFFF8A00),
                      shape: BoxShape.circle,
                    ),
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
                      Icons.camera_alt,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            "Upload profile photo",
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            "Image size must be less than 15KB",
            style: TextStyle(
              color: Colors.grey[500],
              fontSize: 11,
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
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.04),
              blurRadius: 20,
              offset: const Offset(0, 4)),
        ],
      ),
      padding: const EdgeInsets.all(12),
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
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: TextFormField(
        controller: controller,
        readOnly: readOnly,
        keyboardType: keyboardType,
        validator: (value) =>
        value == null || value.isEmpty
            ? validatorMsg
            : null,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          prefixIcon: Icon(icon, color: const Color(0xFFFF8A00), size: 22),
          prefixText: prefixText,
          filled: true,
          fillColor: readOnly ? const Color(0xFFFAFAFA) : Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey[100]!, width: 1),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFFF8A00), width: 1),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomButton() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 10, 24, 30),
      color: Colors.white,
      child: ElevatedButton(
        onPressed: isLoading ? null : saveProfile,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16)),
        ),
        child: Ink(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
                colors: [Color(0xFFFF8A00), Color(0xFFFF5E00)]),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Container(
            height: 56,
            alignment: Alignment.center,
            child: isLoading
                ? const SizedBox(height: 24,
                width: 24,
                child: CircularProgressIndicator(
                    color: Colors.white, strokeWidth: 2))
                : Text(
                isFirstTimeUser ? "COMPLETE REGISTRATION" : "SAVE CHANGES",
                style: const TextStyle(color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16)),
          ),
        ),
      ),
    );
  }

  // ================= OTP DIALOG =================

  void showOtpDialog(String newPhone) {
    List<TextEditingController> otpControllers = List.generate(
        6, (_) => TextEditingController());
    List<FocusNode> focusNodes = List.generate(6, (_) => FocusNode());
    int seconds = 60;
    bool verifying = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            String otp = otpControllers.map((e) => e.text).join();
            return Dialog(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24)),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.mark_email_read_outlined, size: 50,
                        color: Color(0xFFFF8A00)),
                    const SizedBox(height: 16),
                    const Text("Verify Phone", style: TextStyle(
                        fontSize: 22, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Text("Enter the code sent to $newPhone",
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey[600])),
                    const SizedBox(height: 25),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: List.generate(6, (index) {
                        return SizedBox(
                          width: 40,
                          child: TextField(
                            controller: otpControllers[index],
                            focusNode: focusNodes[index],
                            textAlign: TextAlign.center,
                            keyboardType: TextInputType.number,
                            maxLength: 1,
                            decoration: InputDecoration(
                              counterText: "",
                              enabledBorder: UnderlineInputBorder(
                                  borderSide: BorderSide(
                                      color: Colors.grey[300]!)),
                              focusedBorder: const UnderlineInputBorder(
                                  borderSide: BorderSide(
                                      color: Color(0xFFFF8A00), width: 2)),
                            ),
                            onChanged: (v) {
                              if (v.isNotEmpty && index < 5) focusNodes[index +
                                  1].requestFocus();
                              if (v.isEmpty && index > 0) focusNodes[index - 1]
                                  .requestFocus();
                            },
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 30),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: otp.length == 6 ? const Color(
                              0xFFFF8A00) : Colors.grey[300],
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: otp.length != 6 || verifying
                            ? null
                            : () async {
                          setModalState(() => verifying = true);
                          try {
                            final credential = PhoneAuthProvider.credential(
                                verificationId: _verificationId!, smsCode: otp);
                            await user!.updatePhoneNumber(credential);
                            originalPhone = newPhone;
                            Navigator.pop(context);
                            await updateProfileData();
                          } catch (e) {
                            setModalState(() => verifying = false);
                            _showSnackBar("Invalid OTP");
                          }
                        },
                        child: verifying
                            ? const CircularProgressIndicator(color: Colors
                            .white)
                            : const Text("VERIFY", style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold)),
                      ),
                    ),
                    TextButton(onPressed: () => Navigator.pop(context),
                        child: const Text(
                            "Cancel", style: TextStyle(color: Colors.grey))),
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