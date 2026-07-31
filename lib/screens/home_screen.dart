import 'dart:ui';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:dotted_border/dotted_border.dart';
import '../widgets/banner_slider.dart';
import 'package:the_wash/services/firestore_service.dart';
import '../services/notification_service.dart';
import '../utils/app_spacing.dart';
import '../widgets/app_section.dart';
import '../widgets/upcoming_booking_card.dart';
import '../widgets/home_service_reminder_bottom_sheet.dart';
import '../widgets/review_slider.dart';
import 'map_address_picker.dart';
import 'booking_details_page.dart';
import 'booking_screen.dart';
import 'my_bookings_screen.dart';
import 'profile_setting_screen.dart';
import 'service_detail_page.dart';
import 'notification_settings_screen.dart';
import 'promo_codes_screen.dart';
import 'transaction_history.dart';
import 'notifications_screen.dart';
import 'service_reminders_screen.dart';
import 'add_address_screen.dart';
import 'refer_and_earn_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();

  Stream<DocumentSnapshot> getSettings() {
    return FirebaseFirestore.instance
        .collection("settings")
        .doc("ui_config")
        .snapshots();
  }
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();

    Future.microtask(() async {
      await NotificationService().saveUserToken();
    });

    WidgetsBinding.instance
        .addPostFrameCallback((_) {
      _checkServiceReminders();
    });
  }

  int _currentIndex = 0;
  final user = FirebaseAuth.instance.currentUser;
  final serviceImageUrl = "assets/images/dashboard_header_bg.png";
  bool _reminderSheetShown = false;

  Future<void> _checkServiceReminders() async {
    if (_reminderSheetShown) {
      return;
    }

    final userId =
        FirebaseAuth.instance.currentUser?.uid;

    if (userId == null) {
      return;
    }

    final snapshot =
    await FirebaseFirestore.instance
        .collection("serviceReminders")
        .where(
      "userId",
      isEqualTo: userId,
    )
        .where(
      "isEnabled",
      isEqualTo: true,
    )
        .where(
      "status",
      isEqualTo: "active",
    )
        .get();

    final reminders =
    snapshot.docs.where((doc) {
      final data =
      doc.data();

      final nextDate =
      (data["nextReminderDate"]
      as Timestamp?)
          ?.toDate();

      if (nextDate == null) {
        return false;
      }

      return nextDate.isBefore(
        DateTime.now(),
      );
    }).toList();

    if (reminders.isEmpty) {
      return;
    }

    reminders.sort((a, b) {
      final aDate =
      (a["nextReminderDate"]
      as Timestamp)
          .toDate();

      final bDate =
      (b["nextReminderDate"]
      as Timestamp)
          .toDate();

      return aDate.compareTo(bDate);
    });

    final reminderDoc =
        reminders.first;

    final reminderData =
    reminderDoc.data();

    _reminderSheetShown = true;

    Future.delayed(
      const Duration(seconds: 2),
          () {
        if (!mounted) {
          return;
        }

        showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor:
          Colors.transparent,
          builder: (_) {
            return ServiceReminderBottomSheet(
              reminderDoc: reminderDoc,
              reminderData: reminderData,
            );
          },
        );
      },
    );
  }

  void _openServiceDetails(String serviceId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ServiceDetailPage(serviceId: serviceId),
      ),
    );
  }

  /// MODERNIZED PROFESSIONAL BOTTOM SHEET (Uber / Urban Company Standard)
  void openAddressSheet(BuildContext context) {
    final themeAccent = const Color(
        0xFFFF5E00); // Main brand theme signature color[cite: 1]

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(
                top: Radius.circular(24)), // Modernized premium curve
          ),
          constraints: BoxConstraints(
            maxHeight: MediaQuery
                .of(context)
                .size
                .height * 0.70, // Increased threshold for list layout viewports
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [

              /// CLEAN TOP PILL HANDLE
              const SizedBox(height: 10),
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              /// HEADER CONTAINER WITH DIVIDER SHADOW
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 8, 6),
                child: Row(
                  children: [
                    Expanded(
                      child: const Text(
                        "Choose location",
                        style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                            color: Colors.black87,
                            letterSpacing: -0.5
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(
                          Icons.close_rounded, size: 22, color: Colors.black54),
                    )
                  ],
                ),
              ),
              const Divider(height: 1, thickness: 1, color: Color(0xFFF3F4F6)),

              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 16),

                      /// PREMIUM CURRENT LOCATION BUTTON TILE
                      InkWell(
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.push(context, MaterialPageRoute(
                              builder: (_) => MapAddressPicker()));
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Ink(
                          padding: const EdgeInsets.symmetric(horizontal: 16,
                              vertical: 14),
                          decoration: BoxDecoration(
                            color: themeAccent.withOpacity(0.05),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color: themeAccent.withOpacity(0.15), width: 1),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: themeAccent,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                    Icons.my_location_rounded, size: 16,
                                    color: Colors.white),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Text(
                                  "Use current location",
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: themeAccent,
                                  ),
                                ),
                              ),
                              Icon(Icons.arrow_forward_ios_rounded, size: 14,
                                  color: themeAccent),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 24),

                      /// SAVED ADDRESSES HEADER STRIP
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            "SAVED ADDRESSES",
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: Colors.grey.shade500,
                              letterSpacing: 1.1,
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () {
                              Navigator.push(context, MaterialPageRoute(
                                  builder: (_) => AddAddressScreen()));
                            },
                            icon: const Icon(Icons.add_rounded, size: 16),
                            label: const Text("Add New",
                                style: TextStyle(fontWeight: FontWeight.w600)),
                            style: TextButton.styleFrom(
                              foregroundColor: themeAccent,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                          )
                        ],
                      ),
                      const SizedBox(height: 12),

                      /// STREAM DATA INJECTOR
                      StreamBuilder<DocumentSnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection("users")
                            .doc(user!.uid)
                            .snapshots(),
                        builder: (context, userSnap) {
                          if (!userSnap.hasData) return const SizedBox.shrink();
                          final selectedId = (userSnap.data!.data() as Map<
                              String,
                              dynamic>?)?["defaultAddressId"];

                          return StreamBuilder<QuerySnapshot>(
                            stream: FirebaseFirestore.instance
                                .collection("users")
                                .doc(user!.uid)
                                .collection("addresses")
                                .orderBy("createdAt", descending: true)
                                .snapshots(),
                            builder: (context, snapshot) {
                              if (snapshot.connectionState ==
                                  ConnectionState.waiting) {
                                return const Padding(
                                  padding: EdgeInsets.all(24.0),
                                  child: Center(child: CircularProgressIndicator
                                      .adaptive()),
                                );
                              }

                              final docs = snapshot.data?.docs ?? [];
                              if (docs.isEmpty) {
                                return Padding(
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 32),
                                  child: Center(
                                    child: Text(
                                      "No saved addresses yet",
                                      style: TextStyle(
                                          color: Colors.grey.shade400,
                                          fontSize: 14),
                                    ),
                                  ),
                                );
                              }

                              return ListView.separated(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: docs.length,
                                separatorBuilder: (_, __) =>
                                const SizedBox(height: 10),
                                itemBuilder: (context, index) {
                                  final doc = docs[index];
                                  final data = doc.data() as Map<String,
                                      dynamic>;
                                  bool isSelected = doc.id == selectedId;

                                  return _ModernAddressCard(
                                    data: data,
                                    isSelected: isSelected,
                                    accentColor: themeAccent,
                                    onTap: () async {
                                      await FirebaseFirestore.instance
                                          .collection("users")
                                          .doc(user!.uid)
                                          .update({
                                        "defaultAddressId": doc.id,
                                      });
                                      if (context.mounted) Navigator.pop(
                                          context);
                                    },
                                  );
                                },
                              );
                            },
                          );
                        },
                      ),
                      SizedBox(height: MediaQuery
                          .of(context)
                          .padding
                          .bottom + 20),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> tabs = [
      _mainHomeTab(),
      MyBookingsScreen(),
      PromoCodesScreen(),
      SettingsScreen(),
    ];

    return PopScope(
      canPop: _currentIndex == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (_currentIndex != 0) {
          setState(() {
            _currentIndex = 0;
          });
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF3F4F6),
        body: IndexedStack(
          index: _currentIndex,
          children: tabs,
        ),
        bottomNavigationBar: Container(
          height: 68,
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 18,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _bottomNavItem(
                  icon: Icons.home_outlined, label: "Home", index: 0),
              _bottomNavItem(icon: Icons.receipt_long_outlined,
                  label: "Bookings",
                  index: 1),
              _bottomNavItem(
                  icon: Icons.local_offer_outlined, label: "For You", index: 2),
              _bottomNavItem(
                  icon: Icons.person_outline, label: "Profile", index: 3),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bottomNavItem({
    required IconData icon,
    required String label,
    required int index,
    int badgeCount = 0,
  }) {
    final bool isActive = _currentIndex == index;

    return GestureDetector(
      onTap: () {
        setState(() {
          _currentIndex = index;
        });
      },
      child: SizedBox(
        width: 85,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  height: 36,
                  width: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: isActive
                        ? const LinearGradient(
                      colors: [Color(0xFFFF8A00), Color(0xFFFF5E00)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ) : null,
                  ),
                  child: Icon(
                    icon,
                    size: 20,
                    color: isActive ? Colors.white : Colors.black87,
                  ),
                ),
                if (badgeCount > 0)
                  Positioned(
                    right: -6,
                    top: -6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 5, vertical: 2),
                      constraints: const BoxConstraints(
                          minWidth: 18, minHeight: 18),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                      child: Center(
                        child: Text(
                          badgeCount > 99 ? "99+" : badgeCount.toString(),
                          style: const TextStyle(color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: isActive ? const Color(0xFFFF5E00) : Colors.black54,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _mainHomeTab() {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection("users")
            .doc(user!.uid)
            .snapshots(),
        builder: (context, snapshot) {
          return SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 50),
            child: Column(
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 10),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: GestureDetector(
                                onTap: () => openAddressSheet(context),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Padding(
                                      padding: EdgeInsets.only(top: 2),
                                      child: Icon(
                                          Icons.location_on_rounded, size: 22,
                                          color: Colors.black87),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment
                                            .start,
                                        children: [
                                          StreamBuilder<DocumentSnapshot>(
                                            stream: FirebaseFirestore.instance
                                                .collection("users").doc(
                                                user!.uid).snapshots(),
                                            builder: (context, userSnapshot) {
                                              if (!userSnapshot.hasData)
                                                return const SizedBox();
                                              final userData = userSnapshot
                                                  .data!.data() as Map<
                                                  String,
                                                  dynamic>?;
                                              final defaultAddressId = userData?["defaultAddressId"];

                                              if (defaultAddressId == null) {
                                                return Text(
                                                  "Add Address",
                                                  maxLines: 1,
                                                  overflow: TextOverflow
                                                      .ellipsis,
                                                  style: TextStyle(
                                                      color: Colors.black
                                                          .withOpacity(0.6),
                                                      fontSize: 13,
                                                      fontWeight: FontWeight
                                                          .w500),
                                                );
                                              }

                                              return StreamBuilder<
                                                  DocumentSnapshot>(
                                                stream: FirebaseFirestore
                                                    .instance
                                                    .collection(
                                                    "users")
                                                    .doc(user!.uid)
                                                    .collection("addresses")
                                                    .doc(defaultAddressId)
                                                    .snapshots(),
                                                builder: (context,
                                                    addressSnapshot) {
                                                  if (!addressSnapshot.hasData)
                                                    return const SizedBox();
                                                  final data = addressSnapshot
                                                      .data!.data() as Map<
                                                      String,
                                                      dynamic>?;
                                                  final String label = (data?["label"] ??
                                                      "Home").toString();
                                                  final String address = [
                                                    data?["city"],
                                                    data?["area"]
                                                  ].where((e) =>
                                                  e != null && e
                                                      .toString()
                                                      .trim()
                                                      .isNotEmpty).join(", ");

                                                  return Column(
                                                    crossAxisAlignment: CrossAxisAlignment
                                                        .start,
                                                    children: [
                                                      Row(
                                                        children: [
                                                          Text(
                                                            label,
                                                            style: TextStyle(
                                                                fontSize: 16,
                                                                color: Colors
                                                                    .black
                                                                    .withOpacity(
                                                                    0.9),
                                                                fontWeight: FontWeight
                                                                    .bold),
                                                          ),
                                                          const SizedBox(
                                                              width: 4),
                                                          const Icon(Icons
                                                              .keyboard_arrow_down_rounded,
                                                              size: 18,
                                                              color: Colors
                                                                  .black87),
                                                        ],
                                                      ),
                                                      const SizedBox(height: 2),
                                                      Text(
                                                        address.isEmpty
                                                            ? "Add Address"
                                                            : address,
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: TextStyle(
                                                            color: Colors.black
                                                                .withOpacity(
                                                                0.6),
                                                            fontSize: 13,
                                                            fontWeight: FontWeight
                                                                .w500),
                                                      ),
                                                    ],
                                                  );
                                                },
                                              );
                                            },
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            StreamBuilder<QuerySnapshot>(
                              stream: FirebaseFirestore.instance
                                  .collection('users')
                                  .doc(FirebaseAuth.instance.currentUser!.uid)
                                  .collection('notifications')
                                  .where('isRead', isEqualTo: false)
                                  .limit(1)
                                  .snapshots(),
                              builder: (context, snapshot) {
                                final hasUnread = (snapshot.data?.docs.length ??
                                    0) > 0;
                                return GestureDetector(
                                  onTap: () {
                                    Navigator.push(context, MaterialPageRoute(
                                        builder: (
                                            _) => const NotificationsScreen()));
                                  },
                                  child: Stack(
                                    clipBehavior: Clip.none,
                                    children: [
                                      Container(
                                        height: 46,
                                        width: 46,
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          shape: BoxShape.circle,
                                          boxShadow: [
                                            BoxShadow(
                                                color: Colors.black.withOpacity(
                                                    0.06),
                                                blurRadius: 10,
                                                offset: const Offset(0, 4))
                                          ],
                                        ),
                                        child: const Icon(
                                            Icons.notifications_none_rounded,
                                            color: Colors.black87, size: 24),
                                      ),
                                      if (hasUnread)
                                        Positioned(
                                          top: 2,
                                          right: 2,
                                          child: Container(
                                            width: 12,
                                            height: 12,
                                            decoration: BoxDecoration(
                                                color: Colors.red,
                                                shape: BoxShape.circle,
                                                border: Border.all(
                                                    color: Colors.white,
                                                    width: 1.5)),
                                          ),
                                        ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sectionGap),
                AppSection(
                  title: "Offers & Promotions",
                  child: StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection("banners")
                        .where("isActive", isEqualTo: true)
                        .orderBy("sortOrder", descending: false)
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const SizedBox(height: 160, child: Center(
                            child: CircularProgressIndicator()));
                      }
                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty)
                        return const SizedBox();
                      final banners = snapshot.data!.docs.map((doc) =>
                      doc.data() as Map<String, dynamic>).toList();
                      return BannerSlider(banners: banners);
                    },
                  ),
                ),
                _buildUpcomingBookings(),
                const SizedBox(height: AppSpacing.md),
                AppSection(
                  title: "Explore Our Signature Services",
                  isLoading: !snapshot.hasData,
                  isEmpty: !snapshot.hasData || snapshot.data!.data() == null,
                  child: StreamBuilder<List<Map<String, dynamic>>>(
                    stream: FirestoreService().getServices(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData)
                        return const Center(child: CircularProgressIndicator());
                      final services = snapshot.data!;
                      if (services.isEmpty)
                        return const Text("No services available");

                      return ListView.separated(
                        padding: EdgeInsets.zero,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: services.length,
                        itemBuilder: (context, index) {
                          final data = services[index];
                          return _serviceWireCard(
                            serviceId: data["id"],
                            name: data["name"],
                            price: data["price"],
                            duration: data["duration"],
                            rating: data["rating"],
                            index: index,
                          );
                        },
                        separatorBuilder: (_, __) =>
                        const SizedBox(height: AppSpacing.md),
                      );
                    },
                  ),
                ),
                const SizedBox(height: AppSpacing.sectionGap),
                buildTrustBadgesSoft(),
                const SizedBox(height: AppSpacing.sectionGap),
                _buildQuickLinksSection(),
                const SizedBox(height: AppSpacing.sectionGap),
                _buildReferEarnCard(),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _serviceWireCard({
    required String serviceId,
    required String name,
    required int price,
    required int duration,
    required double rating,
    required int index,
  }) {
    final bool isReversed = index.isOdd;
    String imageUrl;
    String title;
    int base_price = price;
    Color bgColor;

    switch (serviceId) {
      case "car_wash":
        imageUrl = "assets/images/card_car_img.png";
        title = "Doorstep Car Wash";
        bgColor = const Color(0xFFEFF6FF);
        break;
      case "ac_cleaning":
        imageUrl = "assets/images/card_ac_img.png";
        title = "AC Deep Cleaning";
        bgColor = const Color(0xFFFFF7ED);
        break;
      case "solar_cleaning":
        imageUrl = "assets/images/card_solar_img.png";
        title = "Solar Jet Cleaning";
        bgColor = const Color(0xFFF0FDF4);
        break;
      case "pick&drop_laundry":
        imageUrl = "assets/images/card_laundry_img.png";
        title = "Pick&Drop Laundry";
        bgColor = const Color(0xFFEFF6FF);
        break;
      case "watertank_cleaning":
        imageUrl = "assets/images/watertank_cleaning.png";
        title = "Water Tank Cleaning";
        bgColor = const Color(0xFFEFF6FF);
        break;
      default:
        imageUrl = "assets/images/default.jpg";
        title = name;
        bgColor = Colors.grey.shade100;
    }

    Widget content = Expanded(
      child: Column(
        crossAxisAlignment: isReversed
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(title, textAlign: isReversed ? TextAlign.right : TextAlign.left,
              style: const TextStyle(
                  fontSize: 18, fontWeight: FontWeight.w500)),
          const SizedBox(height: 2),
          Text("Starts from ₹$base_price",
              style: const TextStyle(fontSize: 13, color: Colors.black54)),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: () => _openServiceDetails(serviceId),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [Color(0xFFFF8A00), Color(0xFFFF5E00)]),
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.08),
                      blurRadius: 10,
                      offset: const Offset(0, 4))
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text("Book Now", style: TextStyle(
                      fontWeight: FontWeight.w600, color: Colors.white)),
                  Container(margin: const EdgeInsets.symmetric(horizontal: 10),
                      height: 14,
                      width: 1,
                      color: Colors.white.withOpacity(0.4)),
                  const Icon(
                      Icons.arrow_forward, color: Colors.white, size: 18),
                ],
              ),
            ),
          ),
        ],
      ),
    );

    Widget image = Positioned(
      right: isReversed ? null : -20,
      left: isReversed ? -20 : null,
      top: 0,
      bottom: 0,
      child: Center(
          child: Image.asset(imageUrl, height: 140, fit: BoxFit.contain)),
    );

    return Container(
      width: double.infinity,
      height: 140,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.06),
              blurRadius: 18,
              offset: const Offset(0, 8))
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Stack(
                children: [
                  Container(color: bgColor),
                  CustomPaint(size: Size.infinite,
                      painter: WavePainter(color: Colors.white.withOpacity(0.4),
                          isReversed: isReversed)),
                  CustomPaint(size: Size.infinite,
                      painter: WavePainter(color: Colors.white.withOpacity(0.7),
                          isReversed: isReversed)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(children: isReversed
                  ? [const SizedBox(width: 90), content]
                  : [content, const SizedBox(width: 90)]),
            ),
            image,
          ],
        ),
      ),
    );
  }

  Widget _buildQuickLinksSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Quick Access", style: TextStyle(
              fontSize: 18, fontWeight: FontWeight.w600, color: Colors.black)),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _quickLinkCard(
                  title: "Service Reminders",
                  icon: Icons.notifications_active_rounded,
                  gradient: const [Color(0xFF34C759),
                    Color(0xFF16A34A)],
                  onTap: () =>
                      Navigator.push(context, MaterialPageRoute(
                          builder: (_) => const ServiceRemindersScreen())),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _quickLinkCard(
                  title: "Notifications Settings",
                  icon: Icons.notifications_rounded,
                  gradient: const [Color(0xFF00C6FF), Color(0xFF0072FF)],
                  onTap: () =>
                      Navigator.push(context, MaterialPageRoute(
                          builder: (_) => const NotificationSettingsScreen())),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _quickLinkCard(
                  title: "Transaction History",
                  icon: Icons.receipt_long_rounded,
                  gradient: const [Color(0xFF9C27B0), Color(0xFFE040FB)],
                  onTap: () =>
                      Navigator.push(context, MaterialPageRoute(
                          builder: (_) => const TransactionHistoryPage())),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }

  Widget _quickLinkCard(
      {required String title, required IconData icon, required List<
          Color> gradient, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 120,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(26),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.08),
                blurRadius: 20,
                offset: const Offset(0, 10))
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              height: 40,
              width: 40,
              decoration: BoxDecoration(shape: BoxShape.circle,
                  gradient: LinearGradient(colors: gradient,
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight)),
              child: Icon(icon, color: Colors.white, size: 22),
            ),
            const SizedBox(height: 15),
            Text(title, textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12,
                    fontWeight: FontWeight.w400,
                    color: Colors.black87)),
          ],
        ),
      ),
    );
  }

  Widget buildTrustBadgesSoft() {
    return AppSection(
      title: "Why Choose Us",
      child: GridView.count(
        padding: EdgeInsets.zero,
        crossAxisCount: 2,
        shrinkWrap: true,
        crossAxisSpacing: AppSpacing.md,
        mainAxisSpacing: AppSpacing.md,
        physics: const NeverScrollableScrollPhysics(),
        childAspectRatio: 1.4,
        children: [
          _trustCard(Icons.verified, "Verified",
              "Trusted & background checked professionals"),
          _trustCard(Icons.workspace_premium, "Satisfaction",
              "100% satisfaction guaranteed"),
          _trustCard(Icons.eco, "Eco Safe", "Eco-friendly & safe cleaning"),
          _trustCard(Icons.receipt_long, "Less Price",
              "Affordable & transparent pricing"),
        ],
      ),
    );
  }

  Widget _trustCard(IconData icon, String title, String description) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05),
              blurRadius: 15,
              offset: const Offset(0, 8))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 40,
                width: 40,
                decoration: BoxDecoration(gradient: const LinearGradient(
                    colors: [Color(0xFFFF8A00), Color(0xFFFF5E00)]),
                    borderRadius: BorderRadius.circular(12)),
                child: Icon(icon, color: Colors.white, size: 22),
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(title, style: const TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w600))),
            ],
          ),
          const SizedBox(height: 10),
          const DashedLine(),
          const SizedBox(height: 10),
          Text(description, style: const TextStyle(
              fontSize: 12, color: Colors.black54, height: 1.4)),
        ],
      ),
    );
  }

  Widget _buildUpcomingBookings() {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection("bookings")
          .where("userId", isEqualTo: user!.uid)
          .where(
          "serviceDate", isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
          .orderBy("serviceDate")
          .limit(10)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return const SizedBox.shrink();
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: SizedBox(
              height: 150, child: Center(child: CircularProgressIndicator())));
        }

        final allBookings = snapshot.data?.docs ?? [];
        final todayBookings = allBookings.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          final status = data["status"] ?? "";
          final serviceDate = (data["serviceDate"] as Timestamp?)?.toDate();
          if (serviceDate == null) return false;

          return serviceDate.year == now.year &&
              serviceDate.month == now.month && serviceDate.day == now.day &&
              status != "completed" && status != "cancelled";
        }).toList()
          ..sort((a, b) {
            final aStatus = (a.data() as Map<String, dynamic>)["status"] ?? "";
            final bStatus = (b.data() as Map<String, dynamic>)["status"] ?? "";
            if (aStatus == "in_progress" && bStatus != "in_progress") return -1;
            if (aStatus != "in_progress" && bStatus == "in_progress") return 1;
            return 0;
          });

        final scheduledBookings = allBookings.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          final status = data["status"] ?? "";
          final serviceDate = (data["serviceDate"] as Timestamp?)?.toDate();
          if (serviceDate == null) return false;
          return serviceDate.isAfter(now) && status != "completed" &&
              status != "cancelled";
        }).toList();

        final bookings = todayBookings.isNotEmpty
            ? todayBookings
            : scheduledBookings;
        if (bookings.isEmpty) return const SizedBox.shrink();

        final hasTodayBookings = bookings.any((doc) {
          final serviceDate = ((doc.data() as Map<String,
              dynamic>)["serviceDate"] as Timestamp?)?.toDate();
          return serviceDate != null && serviceDate.year == now.year &&
              serviceDate.month == now.month && serviceDate.day == now.day;
        });

        return AppSection(
          title: hasTodayBookings
              ? "Today’s Active Bookings"
              : "Scheduled Bookings",
          child: SizedBox(
            height: 138,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(right: 4),
              itemCount: bookings.length,
              physics: bookings.length == 1
                  ? const NeverScrollableScrollPhysics()
                  : const BouncingScrollPhysics(),
              separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.md),
              itemBuilder: (context, index) {
                final doc = bookings[index];
                final data = doc.data() as Map<String, dynamic>;
                final serviceId = data['serviceId'] ?? "";
                final serviceName = data['serviceName'] ?? "";
                final status = data['status'] ?? "";
                final price = data['totalAmount'] ?? 0;

                String iconPath = "assets/images/default.jpg";
                if (serviceId == "car_wash")
                  iconPath = "assets/images/icons/car_wash.png";
                if (serviceId == "ac_cleaning")
                  iconPath = "assets/images/icons/ac_cleaning.png";
                if (serviceId == "solar_cleaning")
                  iconPath = "assets/images/icons/roofsolar_cleaning.png";
                if (serviceId == "pick&drop_laundry")
                  iconPath = "assets/images/icons/pick&drop_laundry.png";
                if (serviceId == "watertank_cleaning")
                  iconPath = "assets/images/icons/watertank_cleaning.png";

                Color statusColor = Colors.grey;
                String statusText = status;
                if (status == "searching_agent" || status == "at_location")
                  statusColor = Colors.green;
                if (status == "assigned" || status == "on_the_way")
                  statusColor = Colors.blue;
                if (status == "in_progress") statusColor = Colors.purple;
                if (status == "payment") statusColor = Colors.teal;
                if (status == "at_location") statusText = "Ask for OTP";

                return SizedBox(
                  width: bookings.length == 1 ? MediaQuery
                      .of(context)
                      .size
                      .width - 40 : 310,
                  child: Container(
                    decoration: BoxDecoration(color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: [
                          BoxShadow(color: Colors.black.withOpacity(0.05),
                              blurRadius: 20,
                              offset: const Offset(0, 10))
                        ]),
                    child: Stack(
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SizedBox(height: 46,
                                      width: 46,
                                      child: Image.asset(iconPath)),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.only(right: 70),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment
                                            .start,
                                        children: [
                                          Text(serviceName.isEmpty
                                              ? "Service"
                                              : serviceName, maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w400)),
                                          const SizedBox(height: 4),
                                          Text("${_formatDate(
                                              data['serviceDate'] as Timestamp?)} • ${data['timeSlot'] ??
                                              ""}", style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey.shade600)),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              const DashedLine(),
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment: MainAxisAlignment
                                    .spaceBetween,
                                children: [
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text("₹$price", style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600)),
                                      const SizedBox(width: 6),
                                      const Text("(Excl. Taxes)",
                                          style: TextStyle(
                                              color: Colors.black54,
                                              fontSize: 12,
                                              decoration: TextDecoration
                                                  .underline)),
                                    ],
                                  ),
                                  GestureDetector(
                                    onTap: () =>
                                        Navigator.push(
                                            context, MaterialPageRoute(
                                            builder: (_) =>
                                                BookingDetailsPage(
                                                    bookingId: doc.id))),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 14, vertical: 6),
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(colors: [
                                          Color(0xFFFF8A00),
                                          Color(0xFFFF5E00)
                                        ]),
                                        borderRadius: BorderRadius.circular(30),
                                        boxShadow: [
                                          BoxShadow(
                                              color: Colors.black.withOpacity(
                                                  0.08),
                                              blurRadius: 10,
                                              offset: const Offset(0, 4))
                                        ],
                                      ),
                                      child: Row(
                                        children: [
                                          Text(status == "on_the_way"
                                              ? "Track"
                                              : "View more",
                                              style: const TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.w600)),
                                          const SizedBox(width: 8),
                                          const Icon(
                                              Icons.arrow_forward_rounded,
                                              size: 18, color: Colors.white),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Positioned(
                          top: 10,
                          right: 10,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                                color: statusColor.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(20)),
                            child: Text(statusText, style: TextStyle(
                                color: statusColor,
                                fontWeight: FontWeight.w400,
                                fontSize: 8)),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildReferEarnCard() {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection("users")
          .doc(user!.uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox();
        final data = snapshot.data!.data() as Map<String, dynamic>?;
        final referralCode = data?["referralCode"] ??
            user!.uid.substring(0, 6).toUpperCase();

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(30),
                color: Colors.white,
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.08),
                      blurRadius: 25,
                      offset: const Offset(0, 10))
                ]),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Refer and earn!", style: TextStyle(fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1F1A3D))),
                const SizedBox(height: 12),
                Text(
                    "Invite your friends and earn rewards. The more you share, the more you gain.",
                    style: TextStyle(fontSize: 15,
                        height: 1.5,
                        color: Colors.grey.shade600)),
                const SizedBox(height: 24),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        children: [
                          Container(
                            decoration: BoxDecoration(color: Colors.white,
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                      color: Colors.black.withOpacity(0.04),
                                      blurRadius: 20,
                                      offset: const Offset(0, 10))
                                ]),
                            child: DottedBorder(
                              color: Colors.orange.shade200,
                              strokeWidth: 2,
                              dashPattern: const [8, 4],
                              borderType: BorderType.RRect,
                              radius: const Radius.circular(20),
                              padding: const EdgeInsets.all(2),
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 20, vertical: 16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text("YOUR REFERRAL CODE", style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 1.2,
                                        color: Colors.grey.shade500)),
                                    const SizedBox(height: 6),
                                    Text(referralCode,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 22,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: 1.5,
                                            color: Color(0xFFFF8A00))),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(colors: [
                                  Color(0xFFFF8A00),
                                  Color(0xFFFF5E00)
                                ]),
                                borderRadius: BorderRadius.circular(30),
                                boxShadow: [
                                  BoxShadow(
                                      color: Colors.black.withOpacity(0.08),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4))
                                ],
                              ),
                              child: ElevatedButton(
                                onPressed: () =>
                                    Navigator.push(context, MaterialPageRoute(
                                        builder: (_) =>
                                            ReferAndEarnScreen(
                                                referralCode: data?["referralCode"]))),
                                style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.transparent,
                                    shadowColor: Colors.transparent,
                                    shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(
                                            18))),
                                child: const Text("Know More",
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    Image.asset(
                        "assets/images/icons/gift_coin.png", height: 130,
                        fit: BoxFit.contain),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

String _formatDate(Timestamp? timestamp) {
  if (timestamp == null) return "";
  final date = timestamp.toDate();
  return "${date.day}/${date.month}/${date.year}";
}

class WavePainter extends CustomPainter {
  final Color color;
  final bool isReversed;

  WavePainter({required this.color, required this.isReversed});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color;
    final path = Path();
    final curveHeight = isReversed ? 0.35 : 0.3;

    if (!isReversed) {
      path.moveTo(0, 0);
      path.lineTo(size.width * 0.7, 0);
      path.quadraticBezierTo(
          size.width, size.height * curveHeight, size.width * 0.7, size.height);
      path.lineTo(0, size.height);
    } else {
      path.moveTo(size.width, 0);
      path.lineTo(size.width * 0.3, 0);
      path.quadraticBezierTo(
          0, size.height * curveHeight, size.width * 0.3, size.height);
      path.lineTo(size.width, size.height);
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// MODERN REFACTORED ADDRESS LIST CARD
class _ModernAddressCard extends StatelessWidget {
  final Map<String, dynamic> data;
  final bool isSelected;
  final Color accentColor;
  final VoidCallback onTap;

  const _ModernAddressCard({
    required this.data,
    required this.isSelected,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final String labelRaw = (data["label"] ?? "Address").toString();
    final String type = labelRaw.toLowerCase();

    IconData iconData = Icons.location_on_rounded;
    if (type.contains("home")) iconData = Icons.home_rounded;
    if (type.contains("work")) iconData = Icons.business_rounded;

    final String fullAddress = [data["houseNo"], data["area"], data["city"]]
        .where((e) =>
    e != null && e
        .toString()
        .trim()
        .isNotEmpty)
        .join(", ");

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Ink(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected ? accentColor.withOpacity(0.02) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? accentColor : Colors.grey.shade200,
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isSelected ? accentColor.withOpacity(0.12) : Colors.grey
                    .shade100,
                shape: BoxShape.circle,
              ),
              child: Icon(
                iconData,
                color: isSelected ? accentColor : Colors.black54,
                size: 18,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    labelRaw,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: isSelected ? accentColor : Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    fullAddress.isEmpty
                        ? 'No address details provided'
                        : fullAddress,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey.shade600,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              Container(
                margin: const EdgeInsets.only(left: 8, top: 2),
                decoration: BoxDecoration(
                    color: accentColor, shape: BoxShape.circle),
                padding: const EdgeInsets.all(3),
                child: const Icon(Icons.check, color: Colors.white, size: 10),
              )
          ],
        ),
      ),
    );
  }
}

class DashedLine extends StatelessWidget {
  const DashedLine({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return Row(
          children: List.generate(
            (constraints.maxWidth / 8).floor(),
                (index) =>
                Container(width: 4,
                    height: 1,
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    color: Colors.grey.shade300),
          ),
        );
      },
    );
  }
}