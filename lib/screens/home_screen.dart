import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:dotted_border/dotted_border.dart';
import '../widgets/banner_slider.dart';
import 'package:the_wash/services/firestore_service.dart';
import '../utils/app_spacing.dart';
import '../widgets/app_section.dart';
import '../widgets/home_service_reminder_bottom_sheet.dart';
import 'map_address_picker.dart';
import 'booking_details_page.dart';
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
import 'package:the_wash/features/settings/screens/change_language_screen.dart';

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

    // Firebase Cloud Messaging token persistence is already handled by the app-level auth-state
    // listener. Avoid repeating that write on every HomeScreen
    // creation. Do not force-refresh the Firebase ID token during startup.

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

  /// Address selector styled to match the supplied reference.
  void openAddressSheet(BuildContext context) {
    final themeAccent = const Color(0xFFFF5E00);
    final searchController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Container(
              height: MediaQuery
                  .of(context)
                  .size
                  .height * 0.88,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 9),
                  Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE5E7EB),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 12, 14),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Select service address',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF252525),
                              letterSpacing: -0.35,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(sheetContext),
                          icon: const Icon(Icons.close_rounded, size: 27),
                          color: const Color(0xFF333333),
                          splashRadius: 22,
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(
                        20, 0, 20, MediaQuery
                          .of(context)
                          .viewInsets
                          .bottom + 20,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            height: 56,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: const Color(0xFFBFC3C8),
                                width: 1.1,
                              ),
                            ),
                            child: TextField(
                              controller: searchController,
                              onChanged: (_) => setSheetState(() {}),
                              style: const TextStyle(fontSize: 15),
                              decoration: InputDecoration(
                                hintText: 'Search by name, area, street, pincode',
                                hintStyle: const TextStyle(
                                  color: Color(0xFF858585), fontSize: 14,
                                ),
                                prefixIcon: const Icon(
                                  Icons.search_rounded,
                                  color: Color(0xFF777777),
                                  size: 25,
                                ),
                                suffixIcon: searchController.text.isEmpty
                                    ? null
                                    : IconButton(
                                  onPressed: () {
                                    searchController.clear();
                                    setSheetState(() {});
                                  },
                                  icon: const Icon(Icons.close_rounded),
                                ),
                                border: InputBorder.none,
                                contentPadding: const EdgeInsets.symmetric(
                                  vertical: 17, horizontal: 8,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          _AddressActionTile(
                            title: 'Use my current location',
                            icon: Icons.location_on_outlined,
                            accentColor: themeAccent,
                            onTap: () {
                              Navigator.pop(sheetContext);
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => MapAddressPicker(),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 10),
                          _AddressActionTile(
                            title: 'Add New',
                            icon: Icons.add_rounded,
                            accentColor: themeAccent,
                            onTap: () {
                              Navigator.pop(sheetContext);
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => AddAddressScreen(),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 26),
                          const Text(
                            'Saved addresses',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF777777),
                            ),
                          ),
                          const SizedBox(height: 12),
                          user == null
                              ? const Padding(
                            padding: EdgeInsets.symmetric(vertical: 28),
                            child: Center(
                              child: Text(
                                'Sign in to view saved addresses',
                                style: TextStyle(
                                  color: Color(0xFF929292),
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          )
                              : StreamBuilder<DocumentSnapshot>(
                            stream: FirebaseFirestore.instance
                                .collection('users')
                                .doc(user!.uid)
                                .snapshots(),
                            builder: (context, userSnap) {
                              if (!userSnap.hasData) {
                                return const Padding(
                                  padding: EdgeInsets.all(24),
                                  child: Center(
                                    child: CircularProgressIndicator
                                        .adaptive(),
                                  ),
                                );
                              }

                              final userData = userSnap.data!.data()
                              as Map<String, dynamic>?;
                              final selectedId =
                              userData?['defaultAddressId'];

                              return StreamBuilder<QuerySnapshot>(
                                stream: FirebaseFirestore.instance
                                    .collection('users')
                                    .doc(user!.uid)
                                    .collection('addresses')
                                    .orderBy('createdAt', descending: true)
                                    .snapshots(),
                                builder: (context, snapshot) {
                                  if (snapshot.connectionState ==
                                      ConnectionState.waiting) {
                                    return const Padding(
                                      padding: EdgeInsets.all(24),
                                      child: Center(
                                        child: CircularProgressIndicator
                                            .adaptive(),
                                      ),
                                    );
                                  }
                                  if (snapshot.hasError) {
                                    return const Padding(
                                      padding: EdgeInsets.all(18),
                                      child: Text(
                                          'Unable to load saved addresses.'),
                                    );
                                  }

                                  final query = searchController.text
                                      .trim()
                                      .toLowerCase();
                                  final docs = (snapshot.data?.docs ?? [])
                                      .where((doc) {
                                    final data = doc.data()
                                    as Map<String, dynamic>;
                                    final searchable = [
                                      data['label'],
                                      data['name'],
                                      data['houseNo'],
                                      data['area'],
                                      data['street'],
                                      data['landmark'],
                                      data['city'],
                                      data['state'],
                                      data['pincode'],
                                      data['phone'],
                                      data['phoneNumber'],
                                    ]
                                        .where((value) => value != null)
                                        .join(' ')
                                        .toLowerCase();
                                    return query.isEmpty ||
                                        searchable.contains(query);
                                  }).toList();

                                  if (docs.isEmpty) {
                                    return Padding(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 28),
                                      child: Center(
                                        child: Text(
                                          query.isEmpty
                                              ? 'No saved addresses yet'
                                              : 'No matching addresses found',
                                          style: const TextStyle(
                                            color: Color(0xFF929292),
                                            fontSize: 14,
                                          ),
                                        ),
                                      ),
                                    );
                                  }

                                  final currentPositionFuture =
                                  _getCurrentPositionForAddressDistance();

                                  return ListView.separated(
                                    shrinkWrap: true,
                                    physics:
                                    const NeverScrollableScrollPhysics(),
                                    itemCount: docs.length,
                                    separatorBuilder: (_, __) =>
                                    const SizedBox(height: 12),
                                    itemBuilder: (context, index) {
                                      final doc = docs[index];
                                      final data = doc.data()
                                      as Map<String, dynamic>;
                                      return _ModernAddressCard(
                                        data: data,
                                        currentPositionFuture:
                                        currentPositionFuture,
                                        isSelected: doc.id == selectedId,
                                        accentColor: themeAccent,
                                        onTap: () async {
                                          await FirebaseFirestore.instance
                                              .collection('users')
                                              .doc(user!.uid)
                                              .update({
                                            'defaultAddressId': doc.id
                                          });
                                          if (sheetContext.mounted) {
                                            Navigator.pop(sheetContext);
                                          }
                                        },
                                        onMoreTap: () =>
                                            _showAddressOptions(
                                              sheetContext,
                                              doc.id,
                                              data,
                                            ),
                                      );
                                    },
                                  );
                                },
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    ).whenComplete(searchController.dispose);
  }

  Future<Position?> _getCurrentPositionForAddressDistance() async {
    try {
      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return null;
      }
      final lastKnown = await Geolocator.getLastKnownPosition();
      if (lastKnown != null) return lastKnown;
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 5),
        ),
      );
    } catch (e) {
      debugPrint('Address distance location error: $e');
      return null;
    }
  }

  void _showAddressOptions(BuildContext context,
      String addressId,
      Map<String, dynamic> address,) {
    final accent = const Color(0xFFFF5E00);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (optionsContext) {
        return Container(
          padding: EdgeInsets.fromLTRB(
            20, 24, 20, MediaQuery
              .of(optionsContext)
              .padding
              .bottom + 18,
          ),
          decoration: const BoxDecoration(
            color: Color(0xFFF7F7FA),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Select option',
                style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.w500,
                  color: Color(0xFF252525),
                ),
              ),
              const SizedBox(height: 18),
              Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.delete_outline_rounded),
                      title: const Text(
                        'Delete address',
                        style: TextStyle(fontWeight: FontWeight.w500),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () async {
                        Navigator.pop(optionsContext);
                        final confirmed = await showDialog<bool>(
                          context: context,
                          builder: (dialogContext) =>
                              AlertDialog(
                                title: const Text('Delete address?'),
                                content: const Text(
                                  'This saved address will be permanently deleted.',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.pop(dialogContext, false),
                                    child: const Text('Cancel'),
                                  ),
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.pop(dialogContext, true),
                                    child: Text('Delete',
                                        style: TextStyle(color: accent)),
                                  ),
                                ],
                              ),
                        );
                        if (confirmed == true && user != null) {
                          await FirebaseFirestore.instance
                              .collection('users')
                              .doc(user!.uid)
                              .collection('addresses')
                              .doc(addressId)
                              .delete();
                        }
                      },
                    ),
                    const Divider(height: 1, color: Color(0xFFEDEEF1)),
                    ListTile(
                      leading: const Icon(Icons.edit_outlined),
                      title: const Text(
                        'Edit address',
                        style: TextStyle(fontWeight: FontWeight.w500),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () async {
                        if (user == null) return;
                        final navigator = Navigator.of(context);
                        final isDefaultAddress = addressId ==
                            (await FirebaseFirestore.instance
                                .collection('users')
                                .doc(user!.uid)
                                .get())
                                .data()?['defaultAddressId'];

                        if (!optionsContext.mounted) return;
                        Navigator.pop(optionsContext); // Close options sheet.

                        // Close the address selector before opening the form.
                        if (context.mounted) Navigator.pop(context);

                        await navigator.push(
                          MaterialPageRoute(
                            builder: (_) =>
                                AddAddressScreen(
                                  addressId: addressId,
                                  addressData: Map<String, dynamic>.from(
                                      address),
                                  isDefaultAddress: isDefaultAddress,
                                ),
                          ),
                        );
                      },
                    ),
                  ],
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
                color: Colors.black.withValues(alpha: 0.05),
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
                  icon: Icons.local_offer_outlined,
                  label: "Promotions",
                  index: 2),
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
                      colors: [Color(0xFFFF5E00), Color(0xFFFF5E00)],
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
                              fontWeight: FontWeight.w500),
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

  Widget _buildWashHeroHeader() {
    const Color darkGrey = Color(0xFF424242);
    const Color orangeDark = Color(0xFFFF5E00);
    const Color nudeAccent = Color(0xFFC69C72);
    const Color softNudeBg = Color(0xFFEDE0D4);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            softNudeBg.withValues(alpha: 0.75),
            const Color(0xFFF3F4F6),
          ],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Row: Brand Logo + Address Box Beside It + Language & Notification Icons
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => openAddressSheet(context),
                      child: Container(
                        height: 48,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: nudeAccent.withValues(alpha: 0.35),
                            width: 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.04),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.location_on_rounded,
                              size: 18,
                              color: orangeDark,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: user == null
                                  ? const Text(
                                "Select address",
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: darkGrey,
                                ),
                              )
                                  : StreamBuilder<DocumentSnapshot>(
                                stream: FirebaseFirestore.instance
                                    .collection("users")
                                    .doc(user!.uid)
                                    .snapshots(),
                                builder: (context, userSnap) {
                                  final uData = userSnap.data?.data()
                                  as Map<String, dynamic>?;
                                  final defaultAddressId =
                                  uData?["defaultAddressId"];

                                  if (defaultAddressId == null) {
                                    return const Text(
                                      "Add address",
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: darkGrey,
                                      ),
                                    );
                                  }

                                  return StreamBuilder<DocumentSnapshot>(
                                    stream: FirebaseFirestore.instance
                                        .collection("users")
                                        .doc(user!.uid)
                                        .collection("addresses")
                                        .doc(defaultAddressId)
                                        .snapshots(),
                                    builder: (context, addrSnap) {
                                      final aData = addrSnap.data?.data()
                                      as Map<String, dynamic>?;
                                      final label =
                                      (aData?["label"] ?? "Home")
                                          .toString();
                                      final details = [
                                        aData?["area"],
                                        aData?["city"],
                                      ]
                                          .where(
                                            (e) =>
                                        e != null &&
                                            e
                                                .toString()
                                                .trim()
                                                .isNotEmpty,
                                      )
                                          .join(", ");

                                      return Column(
                                        mainAxisAlignment:
                                        MainAxisAlignment.center,
                                        crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            label,
                                            maxLines: 1,
                                            overflow:
                                            TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              color: darkGrey,
                                              height: 1.15,
                                            ),
                                          ),
                                          Text(
                                            details.isEmpty
                                                ? "Tap to change"
                                                : details,
                                            maxLines: 1,
                                            overflow:
                                            TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w400,
                                              color: darkGrey
                                                  .withValues(alpha: 0.75),
                                              height: 1.15,
                                            ),
                                          ),
                                        ],
                                      );
                                    },
                                  );
                                },
                              ),
                            ),
                            const Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 18,
                              color: darkGrey,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ChangeLanguageScreen(),
                        ),
                      );
                    },
                    child: Container(
                      height: 44,
                      width: 44,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.06),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.translate_rounded,
                        color: darkGrey,
                        size: 20,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  StreamBuilder<QuerySnapshot>(
                    stream: user == null
                        ? null
                        : FirebaseFirestore.instance
                        .collection('users')
                        .doc(user!.uid)
                        .collection('notifications')
                        .where('isRead', isEqualTo: false)
                        .limit(1)
                        .snapshots(),
                    builder: (context, notifSnapshot) {
                      final hasUnread =
                          (notifSnapshot.data?.docs.length ?? 0) > 0;
                      return GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const NotificationsScreen(),
                            ),
                          );
                        },
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              height: 44,
                              width: 44,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.06),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.notifications_none_rounded,
                                color: darkGrey,
                                size: 22,
                              ),
                            ),
                            if (hasUnread)
                              Positioned(
                                top: 2,
                                right: 2,
                                child: Container(
                                  width: 11,
                                  height: 11,
                                  decoration: BoxDecoration(
                                    color: orangeDark,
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

              const SizedBox(height: 20),

              // Two-Line Editorial Wash Headline + Nude Accent Stroke
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: RichText(
                      text: const TextSpan(
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                          height: 1.12,
                          letterSpacing: -0.8,
                        ),
                        children: [
                          TextSpan(
                            text: "Fresh Start,\n",
                            style: TextStyle(color: darkGrey),
                          ),
                          TextSpan(
                            text: "Spotless Living",
                            style: TextStyle(color: orangeDark),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              // Wash Subtitle
              Text(
                "Everyday care, deep cleaning, and doorstep convenience at your fingertips.",
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  color: darkGrey.withValues(alpha: 0.85),
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _mainHomeTab() {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      body: StreamBuilder<DocumentSnapshot>(
        stream: user == null
            ? null
            : FirebaseFirestore.instance
            .collection("users")
            .doc(user!.uid)
            .snapshots(),
        builder: (context, snapshot) {
          return SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 50),
            child: Column(
              children: [
                _buildWashHeroHeader(),

                /// Token Print here
                const SizedBox(height: AppSpacing.sectionGap),
                AppSection(
                  // title: "Today's Special Offers",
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
                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                        return const SizedBox();
                      }
                      final banners = snapshot.data!.docs.map((doc) =>
                      doc.data() as Map<String, dynamic>).toList();
                      return BannerSlider(banners: banners);
                    },
                  ),
                ),
                _buildUpcomingBookings(),
                const SizedBox(height: AppSpacing.md),
                AppSection(
                  title: "Explore Our Services",
                  isLoading: user != null && !snapshot.hasData,
                  isEmpty: user != null &&
                      (!snapshot.hasData || snapshot.data!.data() == null),
                  child: StreamBuilder<List>(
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
    String badgeText;
    int basePrice = price;
    Color bgColor;

    switch (serviceId) {
      case "car_wash":
        imageUrl = "assets/images/card_car_img.png";
        title = "Doorstep Car Wash";
        badgeText = "Popular";
        bgColor = const Color(0xFFEFF6FF);
        break;
      case "ac_cleaning":
        imageUrl = "assets/images/card_ac_img.png";
        title = "AC Deep Cleaning";
        badgeText = "High Demand";
        bgColor = const Color(0xFFFFF7ED);
        break;
      case "solar_cleaning":
        imageUrl = "assets/images/card_solar_img.png";
        title = "Solar Jet Cleaning";
        badgeText = "Eco Wash";
        bgColor = const Color(0xFFF0FDF4);
        break;
      case "pick&drop_laundry":
        imageUrl = "assets/images/card_laundry_img.png";
        title = "Pick&Drop Laundry";
        badgeText = "Free Pickup";
        bgColor = const Color(0xFFEFF6FF);
        break;
      case "watertank_cleaning":
        imageUrl = "assets/images/watertank_cleaning.png";
        title = "Water Tank Cleaning";
        badgeText = "Sanitized";
        bgColor = const Color(0xFFEFF6FF);
        break;
      case "ta3SUgaIc5SK9wjmZMmW":
        imageUrl = "assets/images/toilet_cleaning.png";
        title = "Toilet Cleaning";
        badgeText = "Sanitized";
        bgColor = const Color(0xFFEFF6FF);
        break;
      default:
        imageUrl = "assets/images/default.jpg";
        title = name;
        badgeText = "Verified";
        bgColor = Colors.grey.shade100;
    }

    final String formattedDuration = duration >= 60
        ? "${(duration / 60).floor()}h${duration % 60 > 0
        ? " ${duration % 60}m"
        : ""}"
        : "$duration mins";

    Widget content = Expanded(
      child: Column(
        crossAxisAlignment:
        isReversed ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
                ),
                child: Text(
                  badgeText,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFFFF5E00),
                  ),
                ),
              ),
              if (rating > 0) ...[
                const SizedBox(width: 6),
                const Icon(
                  Icons.star_rounded,
                  size: 14,
                  color: Color(0xFFF59E0B),
                ),
                const SizedBox(width: 2),
                Text(
                  rating.toStringAsFixed(1),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Colors.black87,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 5),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: isReversed ? TextAlign.right : TextAlign.left,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w500,
              color: Colors.black87,
            ),
          ),
          if (duration > 0) ...[
            const SizedBox(height: 2),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.schedule_rounded,
                  size: 13,
                  color: Colors.black54,
                ),
                const SizedBox(width: 4),
                Text(
                  "Est. time: $formattedDuration",
                  style: const TextStyle(fontSize: 13, color: Colors.black54),
                ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          GestureDetector(
            onTap: () => _openServiceDetails(serviceId),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFF5E00), Color(0xFFFF5E00)],
                ),
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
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
                    style: TextStyle(
                      fontWeight: FontWeight.w500,
                      color: Colors.white,
                    ),
                  ),
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 10),
                    height: 14,
                    width: 1,
                    color: Colors.white.withValues(alpha: 0.4),
                  ),
                  const Icon(
                    Icons.arrow_forward,
                    color: Colors.white,
                    size: 18,
                  ),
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
        child: Image.asset(imageUrl, height: 140, fit: BoxFit.contain),
      ),
    );

    return Container(
      width: double.infinity,
      height: 148,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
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
                  CustomPaint(
                    size: Size.infinite,
                    painter: WavePainter(
                      color: Colors.white.withValues(alpha: 0.4),
                      isReversed: isReversed,
                    ),
                  ),
                  CustomPaint(
                    size: Size.infinite,
                    painter: WavePainter(
                      color: Colors.white.withValues(alpha: 0.7),
                      isReversed: isReversed,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                children: isReversed
                    ? [const SizedBox(width: 106), content]
                    : [content, const SizedBox(width: 106)],
              ),
            ),
            image,
            _AnimatedFloatingPriceTag(
              price: basePrice,
              isReversed: isReversed,
            ),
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
              fontSize: 18, fontWeight: FontWeight.w500, color: Colors.black)),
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
            BoxShadow(color: Colors.black.withValues(alpha: 0.08),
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
          BoxShadow(color: Colors.black.withValues(alpha: 0.05),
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
                    colors: [Color(0xFFFF5E00), Color(0xFFFF5E00)]),
                    borderRadius: BorderRadius.circular(12)),
                child: Icon(icon, color: Colors.white, size: 22),
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(title, style: const TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w500))),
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
    if (user == null) return const SizedBox.shrink();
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
                if (serviceId == "car_wash") {
                  iconPath = "assets/images/icons/car_wash.png";
                }
                if (serviceId == "ac_cleaning") {
                  iconPath = "assets/images/icons/ac_cleaning.png";
                }
                if (serviceId == "solar_cleaning") {
                  iconPath = "assets/images/icons/roofsolar_cleaning.png";
                }
                if (serviceId == "pick&drop_laundry") {
                  iconPath = "assets/images/icons/pick&drop_laundry.png";
                }
                if (serviceId == "watertank_cleaning") {
                  iconPath = "assets/images/icons/watertank_cleaning.png";
                }

                Color statusColor = Colors.grey;
                String statusText = status;
                if (status == "searching_agent" || status == "at_location") {
                  statusColor = Colors.green;
                }
                if (status == "assigned" || status == "on_the_way") {
                  statusColor = Colors.blue;
                }
                if (status == "in_progress") {
                  statusColor = Colors.purple;
                }
                if (status == "payment_pending") {
                  statusColor = Colors.teal;
                }
                if (status == "at_location") {
                  statusText = "Ask for OTP";
                }

                return SizedBox(
                  width: bookings.length == 1 ? MediaQuery
                      .of(context)
                      .size
                      .width - 40 : 310,
                  child: Container(
                    decoration: BoxDecoration(color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: [
                          BoxShadow(color: Colors.black.withValues(alpha: 0.05),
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
                                          fontWeight: FontWeight.w500)),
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
                                          Color(0xFFFF5E00),
                                          Color(0xFFFF5E00)
                                        ]),
                                        borderRadius: BorderRadius.circular(30),
                                        boxShadow: [
                                          BoxShadow(
                                              color: Colors.black.withValues(
                                                  alpha: 0.08),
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
                                                  fontWeight: FontWeight.w500)),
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
                                color: statusColor.withValues(alpha: 0.1),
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
    if (user == null) return const SizedBox();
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
                  BoxShadow(color: Colors.black.withValues(alpha: 0.08),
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
                                      color: Colors.black.withValues(alpha: 0.04),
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
                                        fontWeight: FontWeight.w500,
                                        letterSpacing: 1.2,
                                        color: Colors.grey.shade500)),
                                    const SizedBox(height: 6),
                                    Text(referralCode,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 22,
                                            fontWeight: FontWeight.w700,
                                            letterSpacing: 1.5,
                                            color: Color(0xFFFF5E00))),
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
                                  Color(0xFFFF5E00),
                                  Color(0xFFFF5E00)
                                ]),
                                borderRadius: BorderRadius.circular(30),
                                boxShadow: [
                                  BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.08),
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
                                    fontWeight: FontWeight.w500,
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

class _AddressActionTile extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color accentColor;
  final VoidCallback onTap;

  const _AddressActionTile({
    required this.title,
    required this.icon,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: 15),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: accentColor.withValues(alpha: 0.55), width: 1),
          ),
          child: Row(
            children: [
              Icon(icon, size: 22, color: accentColor),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                    color: accentColor,
                  ),
                ),
              ),
              Icon(Icons.chevron_right_rounded, size: 22, color: accentColor),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModernAddressCard extends StatelessWidget {
  final Map<String, dynamic> data;
  final Future<Position?> currentPositionFuture;
  final bool isSelected;
  final Color accentColor;
  final VoidCallback onTap;
  final VoidCallback onMoreTap;

  const _ModernAddressCard({
    required this.data,
    required this.currentPositionFuture,
    required this.isSelected,
    required this.accentColor,
    required this.onTap,
    required this.onMoreTap,
  });

  @override
  Widget build(BuildContext context) {
    final label = (data['label'] ?? data['name'] ?? 'Address').toString();
    final type = label.toLowerCase();
    final icon = type.contains('home')
        ? Icons.home_outlined
        : type.contains('work')
        ? Icons.work_outline_rounded
        : Icons.location_on_outlined;

    final address = [
      data['houseNo'],
      data['area'],
      data['street'],
      data['landmark'],
      data['city'],
      data['state'],
      data['pincode'],
    ].where((value) =>
    value != null && value
        .toString()
        .trim()
        .isNotEmpty)
        .map((value) => value.toString().trim()).join(', ');
    final phone = (data['phone'] ?? data['phoneNumber'] ?? data['mobile'] ?? '')
        .toString().trim();

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isSelected ? accentColor.withValues(alpha: 0.55) : const Color(
                  0xFFDADADA),
              width: isSelected ? 1.3 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 66,
                height: 76,
                decoration: BoxDecoration(
                  color: const Color(0xFFF0F0F0),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: const Color(0xFFE3E3E3)),
                ),
                child: Column(
                  children: [
                    Expanded(
                      child: Center(
                        child: Icon(icon, size: 32, color: const Color(
                            0xFF242424)),
                      ),
                    ),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.vertical(
                          bottom: Radius.circular(14),
                        ),
                      ),
                      child: FutureBuilder<Position?>(
                        future: currentPositionFuture,
                        builder: (context, positionSnapshot) {
                          final lat = (data['lat'] as num?)?.toDouble();
                          final lng = (data['lng'] as num?)?.toDouble();
                          String footerText = label;

                          if (isSelected) {
                            footerText = "You're here";
                          } else if (positionSnapshot.hasData &&
                              lat != null &&
                              lng != null) {
                            final meters = Geolocator.distanceBetween(
                              positionSnapshot.data!.latitude,
                              positionSnapshot.data!.longitude,
                              lat,
                              lng,
                            );
                            footerText = meters >= 1000
                                ? '${(meters / 1000).round()} km'
                                : '${meters.round()} m';
                          }

                          return Text(
                            footerText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF777777),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF303030),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      address.isEmpty ? 'No address details provided' : address,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        height: 1.35,
                        color: Color(0xFF858585),
                      ),
                    ),
                    if (phone.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(
                            Icons.call_outlined,
                            size: 15,
                            color: Color(0xFF858585),
                          ),
                          const SizedBox(width: 7),
                          Flexible(
                            child: Text(
                              phone,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFF353535),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                onPressed: onMoreTap,
                icon: const Icon(Icons.more_vert_rounded),
                color: const Color(0xFF777777),
                splashRadius: 20,
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AnimatedFloatingPriceTag extends StatefulWidget {
  final int price;
  final bool isReversed;

  const _AnimatedFloatingPriceTag({
    required this.price,
    required this.isReversed,
  });

  @override
  State<_AnimatedFloatingPriceTag> createState() =>
      _AnimatedFloatingPriceTagState();
}

class _AnimatedFloatingPriceTagState extends State<_AnimatedFloatingPriceTag>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleAnimation;
  late final Animation<double> _glintAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )
      ..repeat();

    // Soft eye-catching scale pulse in the first half, resting cleanly in the second half
    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.0, end: 1.05)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 22,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.05, end: 1.0)
            .chain(CurveTween(curve: Curves.easeIn)),
        weight: 23,
      ),
      TweenSequenceItem(
        tween: ConstantTween<double>(1.0),
        weight: 55,
      ),
    ]).animate(_controller);

    // Subtle light sweep across the badge
    _glintAnimation = Tween<double>(begin: -1.4, end: 1.8).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.05, 0.55, curve: Curves.easeInOut),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      bottom: 8,
      right: widget.isReversed ? null : 18,
      left: widget.isReversed ? 18 : null,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Transform.scale(
            scale: _scaleAnimation.value,
            child: child,
          );
        },
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Stack(
            children: [
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: const Color(0xFFFF5E00).withValues(alpha: 0.45),
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFFF5E00).withValues(alpha: 0.18),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      "Starts At",
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w500,
                        color: Colors.black54,
                        height: 1.0,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "₹${widget.price}",
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFFF5E00),
                        height: 1.1,
                      ),
                    ),
                  ],
                ),
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _glintAnimation,
                    builder: (context, _) {
                      return FractionalTranslation(
                        translation: Offset(_glintAnimation.value, 0),
                        child: Transform.rotate(
                          angle: -0.35,
                          child: Container(
                            width: 22,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.white.withValues(alpha: 0.0),
                                  Colors.white.withValues(alpha: 0.65),
                                  Colors.white.withValues(alpha: 0.0),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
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