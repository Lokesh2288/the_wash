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

  void openAddressSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true, // Better for lists
      backgroundColor: Colors.transparent, // Required for custom shapes
      builder: (context) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
          ),
          constraints: BoxConstraints(
            maxHeight: MediaQuery
                .of(context)
                .size
                .height * 0.5,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [

              /// MODERN DRAG HANDLE
              const SizedBox(height: 12),
              Container(
                width: 50,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),

              /// HEADER
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 16, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      "Choose Service Location",
                      style: TextStyle(fontSize: 20,
                          fontWeight: FontWeight.bold,
                          letterSpacing: -0.5),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: CircleAvatar(
                        backgroundColor: Colors.grey.shade100,
                        child: const Icon(
                            Icons.close, size: 20, color: Colors.black),
                      ),
                    )
                  ],
                ),
              ),

              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [

                      /// CURRENT LOCATION TILE
                      _buildQuickAction(
                        icon: Icons.my_location_rounded,
                        label: "Use current location",
                        color: Colors.blue.shade700,
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.push(context, MaterialPageRoute(
                              builder: (_) => MapAddressPicker()));
                        },
                      ),

                      const Divider(height: 32, thickness: 1),

                      /// SAVED ADDRESSES HEADER
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            "SAVED ADDRESSES",
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey.shade500,
                              letterSpacing: 1.2,
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () {
                              Navigator.push(context, MaterialPageRoute(
                                  builder: (_) => AddAddressScreen()));
                            },
                            icon: const Icon(Icons.add, size: 18),
                            label: const Text("Add New"),
                            style: TextButton.styleFrom(
                                foregroundColor: const Color(0xFFFF5E00)),
                          )
                        ],
                      ),

                      /// FIREBASE STREAM
                      StreamBuilder<DocumentSnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection("users")
                            .doc(user!.uid)
                            .snapshots(),
                        builder: (context, userSnap) {
                          if (!userSnap.hasData) return const SizedBox();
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
                              if (!snapshot.hasData) return const Center(
                                  child: CircularProgressIndicator.adaptive());

                              final docs = snapshot.data!.docs;
                              return ListView.separated(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: docs.length,
                                separatorBuilder: (_, __) =>
                                const SizedBox(height: 12),
                                itemBuilder: (context, index) {
                                  final doc = docs[index];
                                  final data = doc.data() as Map<String,
                                      dynamic>;
                                  bool isSelected = doc.id == selectedId;

                                  return _AddressCard(
                                    data: data,
                                    isSelected: isSelected,
                                    onTap: () async {
                                      await FirebaseFirestore.instance
                                          .collection("users")
                                          .doc(user!.uid)
                                          .update({
                                        "defaultAddressId": doc.id,
                                      });
                                      Navigator.pop(context);
                                    },
                                  );
                                },
                              );
                            },
                          );
                        },
                      ),
                      const SizedBox(height: 40),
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

  /// QUICK ACTION WIDGET
  Widget _buildQuickAction(
      {required IconData icon, required String label, required Color color, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Icon(icon, color: color),
            const SizedBox(width: 16),
            Text(label, style: TextStyle(
                color: color, fontWeight: FontWeight.w600, fontSize: 15)),
          ],
        ),
      ),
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

              /// HOME
              _bottomNavItem(
                icon: Icons.home_outlined,
                label: "Home",
                index: 0,
              ),

              /// BOOKINGS
              _bottomNavItem(
                icon: Icons.receipt_long_outlined,
                label: "Bookings",
                index: 1,
              ),

              /// OFFERS & PROMOTIONS
              _bottomNavItem(
                icon: Icons.local_offer_outlined,
                label: "For You",
                index: 2,
              ),

              /// PROFILE
              _bottomNavItem(
                icon: Icons.person_outline,
                label: "Profile",
                index: 3,
              ),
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
    final bool isActive =
        _currentIndex == index;

    return GestureDetector(

      onTap: () {
        setState(() {
          _currentIndex = index;
        });
      },

      child: SizedBox(
        width: 85,

        child: Column(
          mainAxisAlignment:
          MainAxisAlignment.center,

          children: [

            /// ICON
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
                      colors: [
                        Color(0xFFFF8A00),
                        Color(0xFFFF5E00),
                      ],

                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                        : null,
                  ),

                  child: Icon(
                    icon,
                    size: 20,

                    color: isActive
                        ? Colors.white
                        : Colors.black87,
                  ),
                ),

                /// BADGE
                if (badgeCount > 0)

                  Positioned(
                    right: -6,
                    top: -6,

                    child: Container(

                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 2,
                      ),

                      constraints: const BoxConstraints(
                        minWidth: 18,
                        minHeight: 18,
                      ),

                      decoration: BoxDecoration(

                        color: Colors.red,

                        borderRadius:
                        BorderRadius.circular(30),

                        border: Border.all(
                          color: Colors.white,
                          width: 1.5,
                        ),
                      ),

                      child: Center(
                        child: Text(

                          badgeCount > 99
                              ? "99+"
                              : badgeCount.toString(),

                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),

            const SizedBox(height: 3),

            /// TEXT
            Text(
              label,

              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,

                color: isActive
                    ? const Color(0xFFFF5E00)
                    : Colors.black54,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _mainHomeTab() {
    bool hasImage = serviceImageUrl != null && serviceImageUrl.isNotEmpty;

    // fallback gradient main color
    Color baseColor = const Color(0xFFFF8A00);

    // detect brightness
    Brightness brightness = hasImage
        ? Brightness.light // 👈 FIXED
        : ThemeData.estimateBrightnessForColor(baseColor);

    // decide text color
    Color textColor =
    brightness == Brightness.dark ? Colors.white : Colors.grey.shade800;
    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),

      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection("users")
            .doc(user!.uid)
            .snapshots(),
        builder: (context, snapshot) {
          String userName = "User";
          if (snapshot.hasData && snapshot.data!.data() != null) {
            final data = snapshot.data!.data() as Map<String, dynamic>;
            userName = data['name'] ?? "User";
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 50),
            // color: Colors.white,
            child: Column(
              children: [

                /// ================= MODERN HEADER =================
                Stack(
                  clipBehavior: Clip.none,
                  children: [

                    /// 🔥 CONTENT LAYER
                    SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [

                            /// ================= TOP HEADER (AS PER IMAGE) =================
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [

                                /// ADDRESS SECTION (Left Aligned like the image)
                                Expanded(
                                  child: GestureDetector(
                                    onTap: () => openAddressSheet(context),
                                    child: Row(
                                      crossAxisAlignment: CrossAxisAlignment
                                          .start,
                                      children: [
                                        const Padding(
                                          padding: EdgeInsets.only(top: 2),
                                          child: Icon(
                                            Icons.location_on_rounded,
                                            size: 22,
                                            color: Colors.black87,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment
                                                .start,
                                            children: [
                                              StreamBuilder<DocumentSnapshot>(
                                                stream: FirebaseFirestore
                                                    .instance
                                                    .collection("users")
                                                    .doc(user!.uid)
                                                    .snapshots(),
                                                builder: (context,
                                                    userSnapshot) {
                                                  if (!userSnapshot.hasData) {
                                                    return const SizedBox();
                                                  }

                                                  final userData = userSnapshot
                                                      .data!.data() as Map<
                                                      String,
                                                      dynamic>?;
                                                  final defaultAddressId = userData?["defaultAddressId"];

                                                  if (defaultAddressId ==
                                                      null) {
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
                                                            .w500,
                                                      ),
                                                    );
                                                  }

                                                  return StreamBuilder<
                                                      DocumentSnapshot>(
                                                    stream: FirebaseFirestore
                                                        .instance
                                                        .collection("users")
                                                        .doc(user!.uid)
                                                        .collection("addresses")
                                                        .doc(defaultAddressId)
                                                        .snapshots(),
                                                    builder: (context,
                                                        addressSnapshot) {
                                                      if (!addressSnapshot
                                                          .hasData) {
                                                        return const SizedBox();
                                                      }

                                                      final data =
                                                      addressSnapshot.data!
                                                          .data() as Map<
                                                          String,
                                                          dynamic>?;

                                                      final String label =
                                                      (data?["label"] ?? "Home")
                                                          .toString();

                                                      final String address = [
                                                        data?["city"],
                                                        data?["area"],
                                                      ]
                                                          .where((e) =>
                                                      e != null &&
                                                          e
                                                              .toString()
                                                              .trim()
                                                              .isNotEmpty)
                                                          .join(", ");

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
                                                                      .bold,
                                                                ),
                                                              ),
                                                              const SizedBox(
                                                                  width: 4),
                                                              const Icon(
                                                                Icons
                                                                    .keyboard_arrow_down_rounded,
                                                                size: 18,
                                                                color: Colors
                                                                    .black87,
                                                              ),
                                                            ],
                                                          ),

                                                          const SizedBox(
                                                              height: 2),

                                                          Text(
                                                            address.isEmpty
                                                                ? "Add Address"
                                                                : address,
                                                            maxLines: 1,
                                                            overflow: TextOverflow
                                                                .ellipsis,
                                                            style: TextStyle(
                                                              color: Colors
                                                                  .black
                                                                  .withOpacity(
                                                                  0.6),
                                                              fontSize: 13,
                                                              fontWeight: FontWeight
                                                                  .w500,
                                                            ),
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

                                /// NOTIFICATION BUTTON (White BG with Soft Shadow)
                                StreamBuilder<QuerySnapshot>(
                                  stream: FirebaseFirestore.instance
                                      .collection('users')
                                      .doc(
                                      FirebaseAuth.instance.currentUser!.uid)
                                      .collection('notifications')
                                      .where('isRead', isEqualTo: false)
                                      .limit(1)
                                      .snapshots(),
                                  builder: (context, snapshot) {
                                    final hasUnread = (snapshot.data?.docs
                                        .length ?? 0) > 0;

                                    return GestureDetector(
                                      onTap: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (
                                                _) => const NotificationsScreen(),
                                          ),
                                        );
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
                                                  color: Colors.black
                                                      .withOpacity(0.06),
                                                  blurRadius: 10,
                                                  offset: const Offset(0, 4),
                                                ),
                                              ],
                                            ),
                                            child: const Icon(
                                              Icons.notifications_none_rounded,
                                              color: Colors.black87,
                                              size: 24,
                                            ),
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
                                                    width: 1.5,
                                                  ),
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: AppSpacing.sectionGap),

                /// 🔥 OFFERS & PROMOTIONS
                AppSection(
                  title: "Offers & Promotions",
                  child: StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection("banners")
                        .where("isActive", isEqualTo: true)
                        .orderBy("sortOrder", descending: false)
                        .snapshots(),
                    builder: (context, snapshot) {

                      /// LOADING
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return SizedBox(
                          height: 160,
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }

                      /// EMPTY
                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                        return const SizedBox();
                      }

                      /// DATA
                      final banners = snapshot.data!.docs.map((doc) {
                        return doc.data() as Map<String, dynamic>;
                      }).toList();

                      return BannerSlider(banners: banners);
                    },
                  ),
                ),
                // const SizedBox(height: 200),

                _buildUpcomingBookings(),

                const SizedBox(height: AppSpacing.md),

                AppSection(
                  title: "Explore Our Signature Services",
                  isLoading: !snapshot.hasData,
                  isEmpty: !snapshot.hasData || snapshot.data!.data() == null,

                  child: StreamBuilder<List<Map<String, dynamic>>>(
                    stream: FirestoreService().getServices(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      final services = snapshot.data!;

                      if (services.isEmpty) {
                        return const Text("No services available");
                      }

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

                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection("reviews")
                      .where("isApproved", isEqualTo: true)
                      .where("isHidden", isEqualTo: false)
                      .limit(1)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) {
                      return const SizedBox();
                    }

                    if (snapshot.data!.docs.isEmpty) {
                      return const SizedBox();
                    }

                    return Column(
                      children: [
                        AppSection(
                          title: "What Our Customers Say",
                          child: const ReviewSlider(),
                        ),
                        // const SizedBox(height: AppSpacing.sectionGap),
                      ],
                    );
                  },
                ),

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

  Widget _bannerShimmer() {
    return Center(
      child: CircularProgressIndicator(),
    );
  }

  Widget _emptyBanner() {
    return Container(
      height: 170,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: Colors.grey.shade200,
      ),
      child: const Center(
        child: Text("No offers available"),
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
    int base_price;
    int service_duration;
    double average_rating;
    Color bgColor;

    switch (serviceId) {
      case "car_wash":
        imageUrl = "assets/images/card_car_img.png";
        title = "Doorstep Car Wash";
        base_price = price;
        service_duration = duration;
        average_rating = rating;
        bgColor = const Color(0xFFEFF6FF);
        break;

      case "ac_cleaning":
        imageUrl = "assets/images/card_ac_img.png";
        title = "AC Deep Cleaning";
        base_price = price;
        service_duration = duration;
        average_rating = rating;
        bgColor = const Color(0xFFFFF7ED);
        break;

      case "solar_cleaning":
        imageUrl = "assets/images/card_solar_img.png";
        title = "Solar Jet Cleaning";
        base_price = price;
        service_duration = duration;
        average_rating = rating;
        bgColor = const Color(0xFFF0FDF4);
        break;

      case "pick&drop_laundry":
        imageUrl = "assets/images/card_laundry_img.png";
        title = "Pick&Drop Laundry";
        base_price = price;
        service_duration = duration;
        average_rating = rating;
        bgColor = const Color(0xFFEFF6FF);
        break;

      case "watertank_cleaning":
        imageUrl = "assets/images/watertank_cleaning.png";
        title = "Water Tank Cleaning";
        base_price = price;
        service_duration = duration;
        average_rating = rating;
        bgColor = const Color(0xFFEFF6FF);
        break;

      default:
        imageUrl = "assets/images/default.jpg";
        title = name;
        base_price = 199;
        service_duration = 60;
        average_rating = 4.5;
        bgColor = Colors.grey.shade100;
    }

    /// LEFT CONTENT
    Widget content = Expanded(
      child: Column(
        crossAxisAlignment:
        isReversed ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            title,
            textAlign: isReversed ? TextAlign.right : TextAlign.left,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            "Starts from ₹$base_price",
            style: TextStyle(fontSize: 13, color: Colors.black54),
          ),
          const SizedBox(height: 8),

          /// BUTTON
          GestureDetector(
            onTap: () => _openServiceDetails(serviceId),
            child: Container(
              padding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFFFF8A00),
                    Color(0xFFFF5E00),
                  ],
                ),
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.08),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    "Book Now",
                    style: TextStyle(color: Colors.white),
                  ),
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 10),
                    height: 14,
                    width: 1,
                    color: Colors.white.withOpacity(0.4),
                  ),
                  const Icon(Icons.arrow_forward,
                      color: Colors.white, size: 18),
                ],
              ),
            ),
          ),
        ],
      ),
    );

    /// IMAGE
    Widget image = Positioned(
      right: isReversed ? null : -20,
      // 👉 overflow outside right
      left: isReversed ? -20 : null,
      // 👉 for reversed cards
      top: 0,
      bottom: 0,
      child: Center(
        child: Image.asset(
          imageUrl,
          height: 140, // 👈 reduced to avoid cropping
          fit: BoxFit.contain,
        ),
      ),
    );

    return Container(
      width: double.infinity,
      height: 140,
      padding: EdgeInsets.zero,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          clipBehavior: Clip.none, // 🔥 IMPORTANT
          children: [

            /// BACKGROUND + WAVES
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Stack(
                children: [
                  Container(color: bgColor),

                  CustomPaint(
                    size: Size.infinite,
                    painter: WavePainter(
                      color: Colors.white.withOpacity(0.4),
                      isReversed: isReversed,
                    ),
                  ),
                  CustomPaint(
                    size: Size.infinite,
                    painter: WavePainter(
                      color: Colors.white.withOpacity(0.7),
                      isReversed: isReversed,
                    ),
                  ),
                ],
              ),
            ),

            /// CONTENT
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                children: isReversed
                    ? [
                  const SizedBox(width: 90), // space for left overlap
                  content,
                ]
                    : [
                  content,
                  const SizedBox(width: 90), // space for right overlap
                ],
              ),
            ),

            /// 🔥 OVERLAPPING IMAGE
            image,
          ],
        ),
      ),
    );
  }

  Widget _serviceInfoStrip({
    required int basePrice,
    required int duration,
    required double rating,
  }) {
    return Row(
      children: [

        /// 💰 PRICE
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.currency_rupee,
              size: 16,
              color: Colors.black87,
            ),
            Text(
              "$basePrice onwards",
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Colors.black87,
              ),
            ),
          ],
        ),

        const SizedBox(width: 10),

        /// DOT
        const Text(
          "•",
          style: TextStyle(color: Colors.black38),
        ),

        const SizedBox(width: 10),

        /// ⏱ DURATION
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.schedule,
              size: 15,
              color: Colors.black54,
            ),
            const SizedBox(width: 4),
            Text(
              "$duration min",
              style: const TextStyle(
                fontSize: 13,
                color: Colors.black54,
              ),
            ),
          ],
        ),

        const SizedBox(width: 10),

        /// DOT
        const Text(
          "•",
          style: TextStyle(color: Colors.black38),
        ),

        const SizedBox(width: 10),

        /// ⭐ RATING
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.star,
              size: 15,
              color: Colors.amber,
            ),
            const SizedBox(width: 4),
            Text(
              rating.toStringAsFixed(1),
              style: const TextStyle(
                fontSize: 13,
                color: Colors.black54,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildQuickLinksSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [

          /// TITLE
          const Text(
            "Quick Access",

            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.black,
            ),
          ),

          const SizedBox(height: AppSpacing.md),

          /// QUICK ACCESS
          Row(
            children: [

              /// TRANSACTION
              Expanded(
                child: _quickLinkCard(
                  title: "Service Reminders",
                  icon: Icons.notifications_active_rounded,
                  gradient: const [
                    Color(0xFF34C759),
                    Color(0xFF16A34A),
                  ],
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                        const ServiceRemindersScreen(),
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(width: 14),

              /// NOTIFICATION
              Expanded(
                child: _quickLinkCard(
                  title: "Notifications Settings",

                  icon: Icons.notifications_rounded,

                  gradient: const [
                    Color(0xFFFF8A00),
                    Color(0xFFFF5E00),
                  ],

                  onTap: () {
                    Navigator.push(
                      context,

                      MaterialPageRoute(
                        builder: (_) =>
                        const NotificationSettingsScreen(),
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(width: 14),

              /// OFFERS
              Expanded(
                child: _quickLinkCard(
                  title: "Transaction History",

                  icon: Icons.receipt_long_rounded,

                  gradient: const [
                    Color(0xFF1E3C72),
                    Color(0xFF2A5298),
                  ],

                  onTap: () {
                    Navigator.push(
                      context,

                      MaterialPageRoute(
                        builder: (_) =>
                        const TransactionHistoryPage(),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),

          /// BOTTOM SPACING
          const SizedBox(
            height: AppSpacing.xl,
          ),
        ],
      ),
    );
  }

  Widget _quickLinkCard({
    required String title,
    required IconData icon,
    required List<Color> gradient,
    required VoidCallback onTap,
    String? badge,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 120,
        padding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(26),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [

            /// ICON
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  height: 40,
                  width: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: gradient,
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Icon(
                    icon,
                    color: Colors.white,
                    size: 22,
                  ),
                ),

                if (badge != null)
                  Positioned(
                    right: -2,
                    top: -2,
                    child: Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: Colors.redAccent,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white,
                          width: 2,
                        ),
                      ),
                      child: Text(
                        badge,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            ),

            const SizedBox(height: 15),

            /// TITLE
            Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w400,
                color: Colors.black87,
              ),
            ),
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
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          /// TOP ROW (ICON + TITLE)
          Row(
            children: [
              Container(
                height: 40,
                width: 40,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFFFF8A00),
                      Color(0xFFFF5E00),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: Colors.white,
                  size: 22,
                ),
              ),

              const SizedBox(width: 10),

              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          /// DIVIDER (like sketch line)
          const DashedLine(),

          const SizedBox(height: 10),

          /// DESCRIPTION (full width)
          Text(
            description,
            style: const TextStyle(
              fontSize: 12,
              color: Colors.black54,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUpcomingBookings() {
    final now = DateTime.now();

    final startOfDay = DateTime(
      now.year,
      now.month,
      now.day,
    );

    final endOfDay = DateTime(
      now.year,
      now.month,
      now.day,
      23,
      59,
      59,
    );

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection("bookings")
          .where("userId", isEqualTo: user!.uid)

      // TODAY + FUTURE BOOKINGS
          .where(
        "serviceDate",
        isGreaterThanOrEqualTo:
        Timestamp.fromDate(startOfDay),
      )

          .orderBy("serviceDate")
          .limit(10)
          .snapshots(),
      builder: (context, snapshot) {

        /// 🔥 HANDLE ERROR
        if (snapshot.hasError) {
          print("Firestore Error: ${snapshot.error}");
          return Center(child: Text("Error: ${snapshot.error}"));
        }

        /// 🔥 LOADING STATE (ONLY FIRST TIME)
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: SizedBox(
            height: 150,
            child: Center(child: CircularProgressIndicator()),
          ));
        }

        final allBookings =
            snapshot.data?.docs ?? [];

        final now = DateTime.now();

        final todayBookings = allBookings.where((doc) {
          final data =
          doc.data() as Map<String, dynamic>;

          final status = data["status"] ?? "";

          final serviceDate =
          (data["serviceDate"] as Timestamp?)
              ?.toDate();

          if (serviceDate == null) return false;

          final isToday =
              serviceDate.year == now.year &&
                  serviceDate.month == now.month &&
                  serviceDate.day == now.day;

          return isToday &&
              status != "completed" &&
              status != "cancelled";
        }).toList()

          ..sort((a, b) {
            final aData =
            a.data() as Map<String, dynamic>;

            final bData =
            b.data() as Map<String, dynamic>;

            final aStatus =
                aData["status"] ?? "";

            final bStatus =
                bData["status"] ?? "";

            if (aStatus == "in_progress" &&
                bStatus != "in_progress") {
              return -1;
            }

            if (aStatus != "in_progress" &&
                bStatus == "in_progress") {
              return 1;
            }

            return 0;
          });

        /// IF TODAY BOOKINGS EMPTY
        final scheduledBookings =
        allBookings.where((doc) {
          final data =
          doc.data() as Map<String, dynamic>;

          final status = data["status"] ?? "";

          final serviceDate =
          (data["serviceDate"] as Timestamp?)
              ?.toDate();

          if (serviceDate == null) return false;

          return serviceDate.isAfter(now) &&
              status != "completed" &&
              status != "cancelled";
        }).toList();

        final bookings =
        todayBookings.isNotEmpty
            ? todayBookings
            : scheduledBookings;

        final hasTodayBookings = bookings.any((doc) {
          final data =
          doc.data() as Map<String, dynamic>;

          final serviceDate =
          (data["serviceDate"] as Timestamp?)
              ?.toDate();

          if (serviceDate == null) return false;

          return serviceDate.year == now.year &&
              serviceDate.month == now.month &&
              serviceDate.day == now.day;
        });

        final sectionTitle = hasTodayBookings
            ? "Today’s Active Bookings"
            : "Scheduled Bookings";

        /// HIDE SECTION IF THERE ARE NO TODAY/FUTURE BOOKINGS
        if (bookings.isEmpty) {
          return const SizedBox.shrink();
        }

        /// DATA UI
        return AppSection(
          title: sectionTitle,
          child: SizedBox(
            height: 138,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(right: 4),
              itemCount: bookings.length,

              physics: bookings.length == 1
                  ? const NeverScrollableScrollPhysics()
                  : const BouncingScrollPhysics(),

              separatorBuilder: (_, __) =>
              const SizedBox(width: AppSpacing.md),

              itemBuilder: (context, index) {
                final doc = bookings[index];

                final data =
                doc.data() as Map<String, dynamic>;

                final serviceId =
                    data['serviceId'] ?? "";

                final serviceName =
                    data['serviceName'] ?? "";

                final status =
                    data['status'] ?? "";

                final price =
                    data['totalAmount'] ?? 0;

                const activeStatuses = [
                  "on_the_way"
                ];

                String buttonText =
                activeStatuses.contains(status)
                    ? "Track"
                    : "View more";

                String iconPath;
                String serviceTitle;

                switch (serviceId) {
                  case "car_wash":
                    serviceTitle = serviceName;
                    iconPath =
                    "assets/images/icons/car_wash.png";
                    break;

                  case "ac_cleaning":
                    serviceTitle = serviceName;
                    iconPath =
                    "assets/images/icons/ac_cleaning.png";
                    break;

                  case "solar_cleaning":
                    serviceTitle = serviceName;
                    iconPath =
                    "assets/images/icons/roofsolar_cleaning.png";
                    break;

                  case "pick&drop_laundry":
                    serviceTitle = serviceName;
                    iconPath =
                    "assets/images/icons/pick&drop_laundry.png";
                    break;

                  case "watertank_cleaning":
                    serviceTitle = serviceName;
                    iconPath =
                    "assets/images/icons/watertank_cleaning.png";
                    break;

                  default:
                    serviceTitle = "Service Name";
                    iconPath =
                    "assets/images/default.jpg";
                }

                Color statusColor;
                String statusText;

                switch (status) {
                  case "searching_agent":
                    statusColor = Colors.green;
                    statusText = "Searching agent";
                    break;

                  case "pending":
                    statusColor = Colors.grey;
                    statusText = "Pending";
                    break;

                  case "assigned":
                    statusColor = Colors.blue;
                    statusText = "Assigned";
                    break;

                  case "on_the_way":
                    statusColor = Colors.blue;
                    statusText = "On the way";
                    break;

                  case "at_location":
                    statusColor = Colors.green;
                    statusText = "Ask for OTP";
                    break;

                  case "in_progress":
                    statusColor = Colors.purple;
                    statusText = "In Progress";
                    break;

                  case "payment":
                    statusColor = Colors.teal;
                    statusText = "Payment Due";
                    break;

                  default:
                    statusColor = Colors.grey;
                    statusText = status;
                }

                final screenWidth =
                    MediaQuery
                        .of(context)
                        .size
                        .width;

                return SizedBox(

                  width: bookings.length == 1
                      ? screenWidth - 40
                      : 310,

                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,

                      borderRadius:
                      BorderRadius.circular(22),

                      boxShadow: [
                        BoxShadow(
                          color:
                          Colors.black.withOpacity(0.05),

                          blurRadius: 20,

                          offset: const Offset(0, 10),
                        )
                      ],
                    ),

                    child: Stack(
                      children: [

                        /// CONTENT
                        Padding(
                          padding:
                          const EdgeInsets.all(18),

                          child: Column(
                            children: [

                              /// TOP
                              Row(
                                crossAxisAlignment:
                                CrossAxisAlignment.start,

                                children: [

                                  Container(
                                    height: 46,
                                    width: 46,
                                    child:
                                    Image.asset(iconPath),
                                  ),

                                  const SizedBox(width: 12),

                                  Expanded(
                                    child: Padding(
                                      padding:
                                      const EdgeInsets.only(
                                          right: 70),

                                      child: Column(
                                        crossAxisAlignment:
                                        CrossAxisAlignment
                                            .start,

                                        children: [

                                          Text(
                                            serviceTitle,

                                            maxLines: 1,

                                            overflow:
                                            TextOverflow
                                                .ellipsis,

                                            style:
                                            const TextStyle(
                                              fontSize: 15,

                                              fontWeight:
                                              FontWeight
                                                  .w400,
                                            ),
                                          ),

                                          const SizedBox(
                                              height: 4),

                                          Text(
                                            "${_formatDate(
                                                data['serviceDate']
                                                as Timestamp?)} • ${data['timeSlot'] ??
                                                ""}",

                                            style: TextStyle(
                                              fontSize: 12,

                                              color:
                                              Colors.grey
                                                  .shade600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 12),

                              const DashedLine(),

                              const SizedBox(height: 12),

                              /// BOTTOM
                              Row(
                                mainAxisAlignment:
                                MainAxisAlignment
                                    .spaceBetween,

                                children: [

                                  Row(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.end,

                                    children: [

                                      Text(
                                        "₹$price",

                                        style:
                                        const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),

                                      const SizedBox(width: 6),

                                      const Text(
                                        "(Excl. Taxes)",
                                        style: TextStyle(
                                          color: Colors.black54,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w400,
                                          decoration: TextDecoration.underline,
                                        ),
                                      ),
                                    ],
                                  ),

                                  GestureDetector(
                                    onTap: () {
                                      Navigator.push(
                                        context,

                                        MaterialPageRoute(
                                          builder: (_) =>
                                              BookingDetailsPage(
                                                bookingId:
                                                doc.id,
                                              ),
                                        ),
                                      );
                                    },

                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 18,
                                        vertical: 6,
                                      ),

                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [
                                            Color(0xFFFF8A00),
                                            Color(0xFFFF5E00),
                                          ],
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                        ),

                                        borderRadius: BorderRadius.circular(30),

                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withOpacity(
                                                0.08),
                                            blurRadius: 10,
                                            offset: const Offset(0, 4),
                                          ),
                                        ],
                                      ),

                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,

                                        children: [

                                          Text(
                                            buttonText,

                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: Colors.white,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),

                                          const SizedBox(width: 8),

                                          const Icon(
                                            Icons.arrow_forward_rounded,
                                            size: 18,
                                            color: Colors.white,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        /// STATUS
                        Positioned(
                          top: 10,
                          right: 10,

                          child: Container(
                            padding:
                            const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),

                            decoration: BoxDecoration(
                              color:
                              statusColor.withOpacity(0.1),

                              borderRadius:
                              BorderRadius.circular(20),
                            ),

                            child: Row(
                              children: [

                                Text(
                                  statusText,

                                  style: TextStyle(
                                    color: statusColor,

                                    fontWeight:
                                    FontWeight.w400,

                                    fontSize: 8,
                                    decoration: TextDecoration.none,
                                  ),
                                ),
                              ],
                            ),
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
        if (!snapshot.hasData) {
          return const SizedBox();
        }

        final data = snapshot.data!.data() as Map<String, dynamic>?;

        /// 🔥 GET REFERRAL CODE FROM FIRESTORE
        final referralCode =
            data?["referralCode"] ??
                user!.uid.substring(0, 6).toUpperCase();

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.08),
                  blurRadius: 25,
                  offset: const Offset(0, 10),
                ),
              ],
            ),

            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                /// TOP TEXT
                const Text(
                  "Refer and earn!",
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1F1A3D),
                  ),
                ),

                const SizedBox(height: 12),

                Text(
                  "Invite your friends and earn rewards. "
                      "The more you share, the more you gain.",
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.5,
                    color: Colors.grey.shade600,
                  ),
                ),

                const SizedBox(height: 24),

                /// LOWER SECTION
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [

                    /// LEFT SIDE
                    Expanded(
                      child: Column(
                        children: [

                          /// REFERRAL BOX
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.04),
                                  blurRadius: 20,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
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
                                  horizontal: 20,
                                  vertical: 16,
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                  CrossAxisAlignment.start,
                                  children: [

                                    Text(
                                      "YOUR REFERRAL CODE",
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 1.2,
                                        color: Colors.grey.shade500,
                                      ),
                                    ),

                                    const SizedBox(height: 6),

                                    Text(
                                      referralCode,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 1.5,
                                        color: Color(0xFFFF8A00),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 14),

                          /// BUTTON
                          SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFFFF8A00),
                                    Color(0xFFFF5E00),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(30),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.08),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: ElevatedButton(
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          ReferAndEarnScreen(
                                              referralCode: data?["referralCode"]),
                                    ),
                                  );
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.transparent,
                                  shadowColor: Colors.transparent,
                                  surfaceTintColor: Colors.transparent,
                                  shape: RoundedRectangleBorder(
                                    borderRadius:
                                    BorderRadius.circular(18),
                                  ),
                                ),
                                child: const Text(
                                  "Know More",
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(width: 14),

                    /// GIFT IMAGE
                    Image.asset(
                      "assets/images/icons/gift_coin.png",
                      height: 130,
                      fit: BoxFit.contain,
                    ),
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
      /// LEFT → RIGHT WAVE
      path.moveTo(0, 0);
      path.lineTo(size.width * 0.7, 0);

      path.quadraticBezierTo(
        isReversed ? 0 : size.width,
        size.height * curveHeight,
        isReversed ? size.width * 0.3 : size.width * 0.7,
        size.height,
      );

      path.lineTo(0, size.height);
    } else {
      /// RIGHT → LEFT WAVE
      path.moveTo(size.width, 0);
      path.lineTo(size.width * 0.3, 0);

      path.quadraticBezierTo(
        isReversed ? 0 : size.width,
        size.height * curveHeight,
        isReversed ? size.width * 0.3 : size.width * 0.7,
        size.height,
      );

      path.lineTo(size.width, size.height);
    }

    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// INDIVIDUAL ADDRESS CARD
class _AddressCard extends StatelessWidget {
  final Map<String, dynamic> data;
  final bool isSelected;
  final VoidCallback onTap;

  const _AddressCard(
      {required this.data, required this.isSelected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    String label = data["label"]?.toString().toLowerCase() ?? "other";

    // Choose icon based on label
    IconData icon = Icons.location_on_rounded;
    if (label.contains("home")) icon = Icons.home_rounded;
    if (label.contains("work")) icon = Icons.work_rounded;

    String fullAddress = [data["houseNo"], data["area"], data["city"]].where((
        e) => e != null && e.isNotEmpty).join(", ");

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? Colors.orange.withOpacity(0.05) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? const Color(0xFFFF5E00) : Colors.grey.shade200,
            width: isSelected ? 1.5 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 10,
              offset: const Offset(0, 4),
            )
          ],
        ),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: isSelected ? const Color(0xFFFF5E00) : Colors
                  .grey.shade100,
              child: Icon(
                  icon, color: isSelected ? Colors.white : Colors.grey.shade600,
                  size: 20),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    data["label"] ?? "Address",
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    fullAddress,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                  ),
                ],
              ),
            ),
            if (isSelected)
              const Icon(Icons.check_circle, color: Color(0xFFFF5E00))
            else
              Icon(Icons.circle_outlined, color: Colors.grey.shade300),
          ],
        ),
      ),
    );
  }
}

/// DASHED LINE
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
                Container(
                  width: 4,
                  height: 1,
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  color: Colors.grey.shade400,
                ),
          ),
        );
      },
    );
  }
}