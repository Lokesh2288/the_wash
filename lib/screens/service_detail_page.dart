import 'dart:ui';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import '../widgets/reviews/review_section.dart';
import '../widgets/review_bottom_sheet.dart';
import 'booking_bottom_sheet.dart';
import '../widgets/promo/promo_code_widget.dart';
import '../core/models/booking_price_breakdown.dart';

class ServiceDetailPage extends StatefulWidget {
  final String serviceId;

  const ServiceDetailPage({super.key, required this.serviceId});

  @override
  State<ServiceDetailPage> createState() => _ServiceDetailPageState();
}

class _ServiceDetailPageState extends State<ServiceDetailPage> {
  bool showPriceDetails = false;
  String? selectedCategory;
  String? selectedCategoryId;
  Map<String, int> selectedCategories = {};
  Map<String, double> categoryPrices = {};

  Map<String, dynamic> addonsData = {};
  Map<String, int> selectedAddons = {};
  Set<String> expandedAddonIds = {};

  String? selectedPackageId;
  Map<String, dynamic>? selectedPackageData;

  List<QueryDocumentSnapshot> packages = [];
  bool packagesLoaded = false;

  List<QueryDocumentSnapshot> categories = [];
  bool categoriesLoaded = false;

  Map<String, dynamic>? appliedPromo;

  late ScrollController _scrollController;
  late ScrollController _packageScrollController;
  bool isCollapsed = false;

  // Modern Blinkit / Urban Company inspired soft palette & lighter typography
  static const Color kPrimaryOrange = Color(0xFFFF6B00);
  static const Color kSurfaceBg = Color(0xFFF8F9FA);
  static const Color kBorderGrey = Color(0xFFE5E7EB);
  static const Color kHeadingText = Color(0xFF1F242D);
  static const Color kBodyText = Color(0xFF4B5563);
  static const Color kMutedText = Color(0xFF6B7280);

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _packageScrollController = ScrollController();

    _scrollController.addListener(() {
      if (!mounted) return;
      final threshold = MediaQuery
          .of(context)
          .size
          .width * 0.6;
      if (_scrollController.offset > threshold && !isCollapsed) {
        setState(() => isCollapsed = true);
      } else if (_scrollController.offset <= threshold && isCollapsed) {
        setState(() => isCollapsed = false);
      }
    });

    loadPackages();
    loadCategories();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _packageScrollController.dispose();
    super.dispose();
  }

  String getExpiryText(Timestamp expiryTs) {
    final expiry = expiryTs.toDate();
    final diff = expiry.difference(DateTime.now());
    if (diff.isNegative) return "Expired";
    if (diff.inDays > 0) return "Expires in ${diff.inDays}d";
    if (diff.inHours > 0) return "Expires in ${diff.inHours}h";
    return "Expires in ${diff.inMinutes}m";
  }

  Future<void> applyPromo(Map<String, dynamic> promo) async {
    setState(() => appliedPromo = promo);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text("${promo["code"]} applied!"),
      ),
    );
  }

  Future<void> _writeReview() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final bookingSnap = await FirebaseFirestore.instance
        .collection("bookings")
        .where("userId", isEqualTo: user.uid)
        .where("serviceId", isEqualTo: widget.serviceId)
        .where("status", isEqualTo: "completed")
        .orderBy("bookingDate", descending: true)
        .get();

    if (bookingSnap.docs.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Complete this service once before writing a review."),
        ),
      );
      return;
    }

    for (final bookingDoc in bookingSnap.docs) {
      final bookingData = bookingDoc.data();
      if ((bookingData["isReviewed"] ?? false) == false) {
        ReviewBottomSheet.show(
          context,
          bookingId: bookingDoc.id,
          bookingData: bookingData,
          agentId: bookingData["agentId"],
        );
        return;
      }
    }

    final latestBooking = bookingSnap.docs.first;
    final latestBookingData = latestBooking.data();
    final latestReview = await FirebaseFirestore.instance
        .collection("reviews")
        .where("bookingId", isEqualTo: latestBooking.id)
        .where("userId", isEqualTo: user.uid)
        .limit(1)
        .get();

    if (!mounted) return;
    if (latestReview.docs.isNotEmpty) {
      final review = latestReview.docs.first;
      ReviewBottomSheet.show(
        context,
        bookingId: latestBooking.id,
        bookingData: latestBookingData,
        agentId: latestBookingData["agentId"],
        reviewId: review.id,
        existingReview: review.data(),
      );
    }
  }

  Future<void> _validateAndOpenBooking() async {
    if (getTotalCategoryCount() == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please select at least one option to continue"),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final activeBooking = await FirebaseFirestore.instance
        .collection("bookings")
        .where("userId", isEqualTo: user.uid)
        .where("serviceId", isEqualTo: widget.serviceId)
        .where("status", whereIn: [
      "pending",
      "searching_agent",
      "assigned",
      "on_the_way",
      "in_progress",
      "payment",
    ])
        .limit(1)
        .get();

    if (activeBooking.docs.isNotEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("You already have an active booking for this service"),
        ),
      );
      return;
    }

    if (widget.serviceId == "pick&drop_laundry" &&
        calculateTotalPrice() < 100) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Minimum order value ₹100 required")),
      );
      return;
    }

    final serviceDoc = await FirebaseFirestore.instance
        .collection("services")
        .doc(widget.serviceId)
        .get();

    if (!mounted) return;

    // Add-ons are offered only after the customer taps Proceed.
    await _showAddonsBeforeBooking();
    if (!mounted) return;

    _openBookingSheet(serviceDoc.data()?["name"] ?? "");
  }

  void _openBookingSheet(String serviceName) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          BookingBottomSheet(
            serviceId: widget.serviceId,
            serviceName: serviceName,
            packageData: selectedPackageData,
            selectedAddons: selectedAddons,
            selectedCategoryId: selectedCategoryId,
            selectedCategories: selectedCategories,
            categoryPrices: categoryPrices,
            addonsData: addonsData,
            appliedPromo: appliedPromo,
          ),
    );
  }

  void loadPackages() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection("services")
          .doc(widget.serviceId)
          .collection("packages")
          .get();

      if (!mounted) return;

      // Filter out packages where isActive is explicitly false
      final activeDocs = snapshot.docs.where((doc) {
        final data = doc.data();
        return data["isActive"] != false;
      }).toList();

      setState(() {
        packages = activeDocs;
        packagesLoaded = true;

        if (packages.isNotEmpty && selectedPackageId == null) {
          selectedPackageId = packages.first.id;
          selectedPackageData = {
            ...Map<String, dynamic>.from(
                packages.first.data() as Map<String, dynamic>),
            "id": packages.first.id,
          };
          loadCategoriesForPackage(selectedPackageId!);
        } else if (packages.isEmpty) {
          selectedPackageId = null;
          selectedPackageData = null;
        }
      });
    } catch (e) {
      if (mounted) setState(() => packagesLoaded = true);
    }
  }

  Future<void> loadCategoriesForPackage(String packageId) async {
    try {
      setState(() => categoriesLoaded = false);
      final snapshot = await FirebaseFirestore.instance
          .collection("services")
          .doc(widget.serviceId)
          .collection("packages")
          .doc(packageId)
          .collection("categories")
          .where("isActive", isEqualTo: true)
          .orderBy("sortOrder")
          .get();

      if (!mounted) return;
      categories = snapshot.docs;
      categoryPrices.clear();
      for (var doc in categories) {
        final data = doc.data() as Map<String, dynamic>;
        categoryPrices[data["name"]] = (data["price"] ?? 0).toDouble();
      }
      setState(() => categoriesLoaded = true);
    } catch (e) {
      debugPrint("Category load error: $e");
    }
  }

  void loadCategories() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection("services")
          .doc(widget.serviceId)
          .collection("categories")
          .get();

      if (!mounted) return;
      final activeCategories = snapshot.docs.where((doc) {
        final data = doc.data();
        return data["isActive"] != false;
      }).toList();

      setState(() {
        categories = activeCategories;
        categoriesLoaded = true;
        for (var doc in categories) {
          final data = doc.data() as Map<String, dynamic>;
          categoryPrices[data["name"]] = (data["price"] ?? 0).toDouble();
        }
        if (categories.isNotEmpty && selectedCategoryId == null) {
          selectedCategoryId = categories.first.id;
        }
      });
    } catch (e) {
      if (mounted) setState(() => categoriesLoaded = true);
    }
  }

  String getCategoryTitle(String serviceName) {
    final name = serviceName.toLowerCase();
    if (name.contains("car")) return "Select Your Vehicle Type";
    if (name.contains("ac")) return "Select Your AC Type";
    if (name.contains("solar")) return "Select Panel Type & Count";
    if (name.contains("laundry")) return "Select Items";
    if (name.contains("dishwashing")) return "Select Place Count";
    if (name.contains("toilet")) return "Select Cleaning Area Type";
    if (name.contains("water")) return "Select Water Tank Capacity";
    if (name.contains("roof_cleaning")) return "Select Roof Size";
    if (name.contains("septic_tank")) return "Select Septic Tank Location";
    return "Select Service Option";
  }

  BookingPriceBreakdown get priceBreakdown =>
      BookingPriceBreakdown.calculate(
        selectedCategories: selectedCategories,
        categoryPrices: categoryPrices,
        selectedAddons: selectedAddons,
        addonsData: addonsData,
        packageData: selectedPackageData,
        appliedPromo: appliedPromo,
      );

  double calculateTotalPrice() => priceBreakdown.subtotalAfterPackageDiscount;

  double getPackageDiscountAmount() => priceBreakdown.packageDiscount;

  double getPromoDiscountAmount() => priceBreakdown.promoDiscount;

  double getFinalPrice() => priceBreakdown.payableBeforeTax;

  int getTotalCategoryCount() {
    int total = 0;
    selectedCategories.forEach((_, value) => total += value);
    return total;
  }

  /// Shows the optional add-on selector only when the customer taps Proceed.
  /// The sheet can be dismissed without selecting anything.
  Future<void> _showAddonsBeforeBooking() async {
    if (addonsData.isEmpty) {
      try {
        final snapshot = await FirebaseFirestore.instance
            .collection("services")
            .doc(widget.serviceId)
            .collection("addons")
            .orderBy("sortOrder")
            .get();

        addonsData = {
          for (final doc in snapshot.docs)
            if (doc.data()["isActive"] != false)
              doc.id: Map<String, dynamic>.from(doc.data()),
        };
      } catch (e) {
        debugPrint("Add-on load error: $e");
      }
    }

    if (!mounted || addonsData.isEmpty) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery
                    .of(context)
                    .size
                    .height * 0.72,
              ),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 16, 12),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "MAKE IT EXTRA SPECIAL",
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.7,
                                  color: kPrimaryOrange,
                                ),
                              ),
                              SizedBox(height: 6),
                              Text(
                                "Recommended add-ons",
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                  color: kHeadingText,
                                ),
                              ),
                              Text(
                                "Optional extras for your booking",
                                style: TextStyle(
                                  fontSize: 13,
                                  color: kMutedText,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(ctx),
                          icon: const Icon(
                            Icons.close_rounded,
                            color: kMutedText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20),
                    child: DashedLine(),
                  ),
                  Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      padding: const EdgeInsets.all(16),
                      children: addonsData.entries.map((entry) {
                        final id = entry.key;
                        final data = Map<String, dynamic>.from(entry.value);
                        final qty = selectedAddons[id] ?? 0;

                        return _buildAddonTile(
                          id: id,
                          data: data,
                          qty: qty,
                          onUpdate: (newQty) {
                            _updateAddonQuantity(id, newQty);
                            setModalState(() {});
                          },
                        );
                      }).toList(),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: const Offset(0, -4),
                        ),
                      ],
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: kPrimaryOrange,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30),
                          ),
                          elevation: 0,
                        ),
                        onPressed: () => Navigator.pop(ctx),
                        child: Text(
                          selectedAddons.isEmpty
                              ? "Continue without add-ons"
                              : "Continue (${selectedAddons.length} selected)",
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kSurfaceBg,
      bottomNavigationBar: _buildBottomBar(),
      body: FutureBuilder<DocumentSnapshot>(
        future: FirebaseFirestore.instance
            .collection("services")
            .doc(widget.serviceId)
            .get(),
        builder: (context, snapshot) {
          if (!snapshot.hasData || snapshot.data!.data() == null) {
            return _shimmer();
          }

          final service = snapshot.data!.data() as Map<String, dynamic>;
          final serviceId = widget.serviceId;
          final appBarHeight = MediaQuery
              .of(context)
              .size
              .width * 0.75;

          return CustomScrollView(
            controller: _scrollController,
            slivers: [

              /// ================= UNCHANGED HEADER =================
              SliverAppBar(
                expandedHeight: appBarHeight,
                pinned: true,
                backgroundColor: isCollapsed ? Colors.white : Colors.black,
                elevation: 0,
                leading: IconButton(
                  icon: Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: isCollapsed ? Colors.black : Colors.white,
                  ),
                  onPressed: () => Navigator.pop(context),
                ),
                title: AnimatedOpacity(
                  duration: const Duration(milliseconds: 200),
                  opacity: isCollapsed ? 1 : 0,
                  child: Text(
                    service["name"],
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w400,
                      color: Colors.black,
                    ),
                  ),
                ),
                flexibleSpace: FlexibleSpaceBar(
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(service["imageUrl"], fit: BoxFit.cover),
                      BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                        child: Container(color: Colors.black.withOpacity(0.3)),
                      ),
                      Image.asset(
                        service["imageUrl"],
                        fit: BoxFit.contain,
                        alignment: Alignment.centerRight,
                      ),
                      Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              Colors.black38,
                              Colors.black87,
                            ],
                            stops: [0.3, 0.6, 1.0],
                          ),
                        ),
                      ),
                      Positioned(
                        left: 20,
                        right: 20,
                        bottom: 30,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (service["rating"] != null)
                              ClipRRect(
                                borderRadius: BorderRadius.circular(20),
                                child: BackdropFilter(
                                  filter: ImageFilter.blur(
                                      sigmaX: 12, sigmaY: 12),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.25),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: Colors.white.withOpacity(0.3),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.star,
                                            color: Colors.orange, size: 16),
                                        const SizedBox(width: 4),
                                        Text(
                                          "${service["rating"]} (${service["totalReviews"]} reviews)",
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w500,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            const SizedBox(height: 10),
                            Text(
                              service["name"],
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 30,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                height: 1.2,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              "₹${service["basePrice"]}${serviceId ==
                                  "solar_cleaning"
                                  ? " /panel"
                                  : ""} (Starting from)",
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w500,
                                color: Colors.white.withOpacity(0.85),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children:
                              (service["tags"] as List<dynamic>? ?? [])
                                  .map((tag) => _buildTag(tag.toString()))
                                  .toList(),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              /// ================= REDESIGNED CONTENT BODY =================
              SliverToBoxAdapter(
                child: Container(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius:
                    BorderRadius.vertical(top: Radius.circular(32)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 1. ACTIVE PACKAGES SELECTOR
                      if (packages.isNotEmpty) ...[
                        _buildSectionHeader(
                          title: "Choose a Package",
                          subtitle: "Select service tier & inclusions",
                        ),
                        const SizedBox(height: 12),
                        _buildPackagesList(),
                        const SizedBox(height: 24),
                      ],

                      // 2. WHAT'S INCLUDED (BADGE PERKS LIST CARD)
                      if (selectedPackageData != null &&
                          selectedPackageData!["features"] != null) ...[
                        _buildPerksSectionHeader(_getFormattedDuration()),
                        const SizedBox(height: 12),
                        ServicePerksListCard(
                          features: selectedPackageData!["features"] as List,
                        ),
                        const SizedBox(height: 24),
                      ],

                      // 3. COMPACT HORIZONTAL PROMO STRIP
                      _buildPromoCarousel(),

                      // 4. CATEGORY SELECTION (UC STYLE CARDS)
                      if (categories.isNotEmpty) ...[
                        _buildSectionHeader(
                          title: getCategoryTitle(service["name"]),
                          subtitle: "Step 1 • Select quantity to proceed",
                        ),
                        _buildCategoryGrid(),
                        const SizedBox(height: 24),
                      ],
                      const Padding(padding: EdgeInsets.symmetric(vertical: 16),
                          child: DashedLine()),
                      // 5. CONTEXTUAL ADD-ONS (REVEALED AFTER CATEGORY SELECTION)
                      _buildProgressiveAddonsSection(),

                      // 6. SERVICE DESCRIPTION / NOTES
                      if (service["description"] != null &&
                          service["description"]
                              .toString()
                              .isNotEmpty) ...[
                        const Padding(padding: EdgeInsets.symmetric(
                            vertical: 16), child: DashedLine()),
                        const Text(
                          "About this service",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: kHeadingText,
                            letterSpacing: -0.2,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          service["description"],
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w400,
                            color: kBodyText,
                            height: 1.55,
                          ),
                        ),
                      ],

                      const Padding(padding: EdgeInsets.symmetric(vertical: 16),
                          child: DashedLine()),

                      // 7. REVIEWS
                      // Keep the section directly on the page. Individual
                      // ReviewCard widgets provide their own card styling.
                      ReviewSection(
                        serviceId: widget.serviceId,
                        onWriteReview: _writeReview,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  String? _getFormattedDuration() {
    final totalMinutes = int.tryParse(
        selectedPackageData?["durationMinutes"]?.toString() ?? "");
    if (totalMinutes == null || totalMinutes <= 0) return null;

    final hrs = totalMinutes ~/ 60;
    final mins = totalMinutes % 60;
    if (hrs > 0 && mins > 0) return "$hrs hr $mins mins";
    if (hrs > 0) return "$hrs ${hrs == 1 ? 'hr' : 'hrs'}";
    return "$mins mins";
  }

  /// ================= 1. PACKAGES CAROUSEL =================
  Widget _buildPackagesList() {
    return SizedBox(
      height: 122,
      child: ListView.builder(
        controller: _packageScrollController,
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        itemCount: packages.length,
        itemBuilder: (context, index) {
          final doc = packages[index];
          final data = doc.data() as Map<String, dynamic>;
          final id = doc.id;
          final isSelected = selectedPackageId == id;
          final isPremium = id.toLowerCase().contains("premium");

          final discount =
          ((data["discountPercentage"] ?? 0) as num).toDouble();
          final price = ((data["price"] ?? 0) as num).toDouble();
          final discountedPrice =
          discount > 0 ? price - (price * discount / 100) : price;

          return GestureDetector(
            onTap: () async {
              setState(() {
                selectedPackageId = id;
                selectedPackageData = {
                  ...Map<String, dynamic>.from(data),
                  "id": id,
                };
              });
              _packageScrollController.animateTo(
                index * 195.0,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutCubic,
              );
              await loadCategoriesForPackage(id);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: 192,
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isSelected
                    ? (isPremium
                    ? const Color(0xFFFFF7ED)
                    : const Color(0xFFF8FAFC))
                    : Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: isSelected ? kPrimaryOrange : kBorderGrey,
                  width: isSelected ? 1.5 : 1,
                ),
                boxShadow: isSelected
                    ? [
                  BoxShadow(
                    color: kPrimaryOrange.withOpacity(0.08),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
                    : [],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          data["name"] ?? "",
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w500,
                            color: isSelected ? kPrimaryOrange : kHeadingText,
                          ),
                        ),
                      ),
                      Icon(
                        isSelected
                            ? Icons.radio_button_checked_rounded
                            : Icons.radio_button_off_rounded,
                        size: 19,
                        color: isSelected ? kPrimaryOrange : Colors.grey
                            .shade400,
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            "₹${discountedPrice.toStringAsFixed(0)}",
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                              color: kHeadingText,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            widget.serviceId == "solar_cleaning"
                                ? "/panel"
                                : "onwards",
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w400,
                              color: kMutedText,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      if (discount > 0)
                        Row(
                          children: [
                            Text(
                              "₹${price.toStringAsFixed(0)}",
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w400,
                                decoration: TextDecoration.lineThrough,
                                color: Colors.black38,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.green.shade50,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                "${discount.toStringAsFixed(0)}% OFF",
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.green.shade700,
                                ),
                              ),
                            ),
                          ],
                        )
                      else
                        Text(
                          isPremium ? "Best value tier" : "Standard service",
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w400,
                            color: kMutedText,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  /// Reusable promo selector. Pricing remains owned by this screen.
  Widget _buildPromoCarousel() {
    return PromoCodeWidget(
      serviceId: widget.serviceId,
      appliedPromo: appliedPromo,
      onPromoApplied: (promo) => applyPromo(promo),
      onPromoRemoved: () {
        setState(() => appliedPromo = null);
      },
    );
  }

  /// Two-column category grid with compact, content-led cards.
  Widget _buildCategoryGrid() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: categories.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        mainAxisExtent: 218,
      ),
      itemBuilder: (context, index) {
        final doc = categories[index];
        final data = Map<String, dynamic>.from(
            doc.data() as Map<String, dynamic>);
        final name = (data["name"] ?? "Service option").toString();
        final price = categoryPrices[name] ?? 0;
        final qty = selectedCategories[name] ?? 0;
        final description = (data["desc"] ?? data["description"] ?? "")
            .toString()
            .trim();
        final iconPath = data["iconUrl"]?.toString();

        return AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: qty > 0 ? const Color(0xFFFFFCF8) : Colors.white,
            borderRadius: BorderRadius.circular(17),
            border: Border.all(
              color: qty > 0 ? kPrimaryOrange.withOpacity(0.6) : kBorderGrey,
              width: qty > 0 ? 1.3 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.025),
                blurRadius: 9,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Keep the previous soft-grey icon tile and original asset.
                  Container(
                    width: 52,
                    height: 52,
                    child: iconPath != null && iconPath.isNotEmpty
                        ? Image.asset(
                      iconPath,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) =>
                      const Icon(
                        Icons.cleaning_services_outlined,
                        size: 25,
                        color: kPrimaryOrange,
                      ),
                    )
                        : const Icon(
                      Icons.cleaning_services_outlined,
                      size: 25,
                      color: kPrimaryOrange,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: kHeadingText,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 5),
              Expanded(
                child: Text(
                  description.isNotEmpty
                      ? description
                      : "Choose this option for your service",
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: kMutedText,
                    height: 1.35,
                  ),
                ),
              ),
              Container(height: 1, color: const Color(0xFFF0F2F5)),
              const SizedBox(height: 9),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          "₹${price.toStringAsFixed(0)}",
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: kHeadingText,
                            letterSpacing: -0.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 5),
                  _buildCompactQuantityControl(
                    quantity: qty,
                    onAdd: () => setState(() => selectedCategories[name] = 1),
                    onIncrement: () =>
                        setState(
                              () => selectedCategories[name] = qty + 1,
                        ),
                    onDecrement: () =>
                        setState(() {
                          if (qty <= 1) {
                            selectedCategories.remove(name);
                          } else {
                            selectedCategories[name] = qty - 1;
                          }
                        }),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  /// Smaller dark-navy action control shared by category and add-on cards.
  Widget _buildCompactQuantityControl({
    required int quantity,
    required VoidCallback onAdd,
    required VoidCallback onIncrement,
    required VoidCallback onDecrement,
  }) {
    return SizedBox(
      width: quantity == 0 ? 88 : 96,
      height: 36,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0xFF111827),
          borderRadius: BorderRadius.circular(30),
        ),
        child: quantity == 0
            ? InkWell(
          borderRadius: BorderRadius.circular(30),
          onTap: onAdd,
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.add, color: Colors.white, size: 17),
              SizedBox(width: 5),
              Text(
                "Add",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        )
            : Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _quantityIconButton(Icons.remove, onDecrement),
            Text(
              "$quantity",
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            _quantityIconButton(Icons.add, onIncrement),
          ],
        ),
      ),
    );
  }

  Widget _quantityIconButton(IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        width: 28,
        height: 34,
        child: Icon(icon, color: Colors.white, size: 16),
      ),
    );
  }

  /// Keeps add-on selection in one parent-owned state map.
  /// A quantity of zero always removes the add-on from the booking payload.
  void _updateAddonQuantity(String addonId, int quantity) {
    if (!mounted) return;
    setState(() {
      if (quantity <= 0) {
        selectedAddons.remove(addonId);
      } else {
        selectedAddons[addonId] = quantity;
      }
    });
  }

  /// Add-ons remain visible on the page regardless of category selection.
  /// Selection is still optional; the upsell sheet is shown only on Proceed.
  Widget _buildProgressiveAddonsSection() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection("services")
          .doc(widget.serviceId)
          .collection("addons")
          .orderBy("sortOrder")
          .snapshots(),
      builder: (context, addSnap) {
        if (addSnap.connectionState == ConnectionState.waiting &&
            !addSnap.hasData) {
          return const SizedBox.shrink();
        }

        if (addSnap.hasError || !addSnap.hasData ||
            addSnap.data!.docs.isEmpty) {
          return const SizedBox.shrink();
        }

        final activeAddonDocs = addSnap.data!.docs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return data["isActive"] != false;
        }).toList();

        addonsData = {
          for (final doc in activeAddonDocs)
            doc.id: Map<String, dynamic>.from(
              doc.data() as Map<String, dynamic>,
            ),
        };

        selectedAddons.removeWhere((id, _) => !addonsData.containsKey(id));

        if (activeAddonDocs.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionHeader(
              title: "Recommended Add-ons",
              subtitle: "Optional extras you can include with your service",
            ),
            const SizedBox(height: 14),
            ...activeAddonDocs.map((doc) {
              final data = Map<String, dynamic>.from(
                doc.data() as Map<String, dynamic>,
              );
              final qty = selectedAddons[doc.id] ?? 0;

              return _buildAddonTile(
                id: doc.id,
                data: data,
                qty: qty,
                onUpdate: (newQty) => _updateAddonQuantity(doc.id, newQty),
              );
            }),
          ],
        );
      },
    );
  }

  /// Add-on card follows the same horizontal layout as category cards.
  /// Read more is independent of selection state.
  Widget _buildAddonTile({
    required String id,
    required Map<String, dynamic> data,
    required int qty,
    required ValueChanged<int> onUpdate,
  }) {
    final isExpanded = expandedAddonIds.contains(id);
    final description = (data["desc"] ?? data["description"] ?? "").toString();
    final price = ((data["price"] ?? 0) as num).toDouble();

    return StatefulBuilder(
        builder: (context, setTileState) =>
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.fromLTRB(14, 13, 14, 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: qty > 0
                      ? kPrimaryOrange.withOpacity(0.65)
                      : kBorderGrey,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.035),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: kSurfaceBg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: data["iconUrl"] != null &&
                            data["iconUrl"]
                                .toString()
                                .isNotEmpty
                            ? Image.asset(
                          data["iconUrl"],
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) =>
                          const Icon(
                            Icons.auto_awesome_outlined,
                            color: kPrimaryOrange,
                            size: 26,
                          ),
                        )
                            : const Icon(
                          Icons.auto_awesome_outlined,
                          color: kPrimaryOrange,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              (data["name"] ?? "Add-on").toString(),
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: kHeadingText,
                              ),
                            ),
                            if (description
                                .trim()
                                .isNotEmpty) ...[
                              const SizedBox(height: 7),
                              Text(
                                description,
                                maxLines: isExpanded ? null : 2,
                                overflow: isExpanded
                                    ? TextOverflow.visible
                                    : TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: Color(0xFF64748B),
                                  height: 1.4,
                                ),
                              ),
                              GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () {
                                  setState(() {
                                    if (isExpanded) {
                                      expandedAddonIds.remove(id);
                                    } else {
                                      expandedAddonIds.add(id);
                                    }
                                  });
                                },
                                child: Padding(
                                  padding: const EdgeInsets.only(
                                      top: 5, bottom: 2),
                                  child: Text(
                                    isExpanded ? "Read less" : "Read more",
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: kPrimaryOrange,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Divider(height: 1, color: Color(0xFFEEF2F7)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "₹${price.toStringAsFixed(2)}",
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: kHeadingText,
                                letterSpacing: -0.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                      _buildCompactQuantityControl(
                        quantity: qty,
                        onAdd: () => onUpdate(1),
                        onIncrement: () => onUpdate(qty + 1),
                        onDecrement: () => onUpdate(qty - 1),
                      ),
                    ],
                  ),
                ],
              ),
            ));
  }

  Widget _buildPerksSectionHeader(String? durationText) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                "What's Included",
                style: TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w600,
                  color: kHeadingText,
                  letterSpacing: -0.2,
                ),
              ),
            ),
            if (durationText != null)
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF7ED),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFFFE0C2)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.schedule_rounded, size: 14,
                        color: kPrimaryOrange),
                    const SizedBox(width: 5),
                    Text(
                      durationText,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: kHeadingText,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 2),
        const Text(
          "Key highlights & service guarantees",
          style: TextStyle(
              fontSize: 12.5, fontWeight: FontWeight.w400, color: kMutedText),
        ),
      ],
    );
  }

  Widget _buildSectionHeader({
    required String title,
    required String subtitle,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 16.5,
            fontWeight: FontWeight.w600,
            color: kHeadingText,
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          subtitle,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w400,
            color: kMutedText,
          ),
        ),
      ],
    );
  }

  /// ================= STICKY BOTTOM BAR =================
  Widget _buildBottomBar() {
    final totalCount = getTotalCategoryCount();

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: kBorderGrey)),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 12,
            offset: Offset(0, -3),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showPriceDetails) _buildPriceSummaryBreakdown(),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      totalCount == 0
                          ? const TextSpan(
                        text: "No items selected",
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: kHeadingText,
                        ),
                      )
                          : TextSpan(
                        children: [
                          TextSpan(
                            text: "₹${getFinalPrice().toStringAsFixed(0)}",
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w700,
                              color: kHeadingText,
                            ),
                          ),
                          const TextSpan(
                            text: "  (Exclude taxes)",
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w400,
                              color: kMutedText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: () =>
                          setState(() => showPriceDetails = !showPriceDetails),
                      child: Row(
                        children: [
                          Text(
                            showPriceDetails
                                ? "Hide bill"
                                : "View details",
                            style: const TextStyle(
                              fontSize: 12,
                              color: kPrimaryOrange,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Icon(
                            showPriceDetails
                                ? Icons.keyboard_arrow_down
                                : Icons.keyboard_arrow_up,
                            color: kPrimaryOrange,
                            size: 16,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 44,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                    totalCount == 0 ? Colors.grey.shade300 : kPrimaryOrange,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                  ),
                  onPressed: totalCount == 0 ? null : _validateAndOpenBooking,
                  child: const Text(
                    "Proceed To Booking",
                    style: TextStyle(
                      fontSize: 14.5,
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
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

  Widget _buildPriceSummaryBreakdown() {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: kSurfaceBg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("Package",
                  style: TextStyle(fontSize: 13, color: kMutedText)),
              Text(
                selectedPackageData?["name"] ?? "None",
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: kHeadingText),
              ),
            ],
          ),
          const Padding(
              padding: EdgeInsets.symmetric(vertical: 8), child: DashedLine()),
          ...selectedCategories.entries.map((e) {
            final price = categoryPrices[e.key] ?? 0;
            return Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text("${e.key} × ${e.value}",
                      style:
                      const TextStyle(fontSize: 13, color: kBodyText)),
                  Text("₹${(price * e.value).toStringAsFixed(0)}",
                      style:
                      const TextStyle(fontSize: 13, color: kBodyText)),
                ],
              ),
            );
          }),
          ...selectedAddons.entries.map((e) {
            final addon = addonsData[e.key];
            if (addon == null) return const SizedBox();
            return Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text("${addon["name"]} × ${e.value}",
                      style:
                      const TextStyle(fontSize: 13, color: kBodyText)),
                  Text("₹${addon["price"] * e.value}",
                      style:
                      const TextStyle(fontSize: 13, color: kBodyText)),
                ],
              ),
            );
          }),
          if (getPackageDiscountAmount() > 0)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Package Discount (${selectedPackageData?["discountPercentage"]}%)",
                  style: const TextStyle(fontSize: 13, color: Colors.green),
                ),
                Text(
                  "-₹${getPackageDiscountAmount().toStringAsFixed(0)}",
                  style: const TextStyle(
                      fontSize: 13,
                      color: Colors.green,
                      fontWeight: FontWeight.w500),
                ),
              ],
            ),
          if (appliedPromo != null)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Promo (${appliedPromo!["code"]})",
                  style: const TextStyle(fontSize: 13, color: Colors.green),
                ),
                Text(
                  "-₹${getPromoDiscountAmount().toStringAsFixed(0)}",
                  style: const TextStyle(
                      fontSize: 13,
                      color: Colors.green,
                      fontWeight: FontWeight.w500),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildTag(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.25)),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _shimmer() {
    return Shimmer.fromColors(
      baseColor: Colors.grey.shade300,
      highlightColor: Colors.grey.shade100,
      child: Container(color: Colors.white),
    );
  }
}


/// Lightweight dashed separator used throughout the service detail page.
class DashedLine extends StatelessWidget {
  const DashedLine({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final dashCount = (constraints.maxWidth / 8).floor();
        return Row(
          mainAxisAlignment: MainAxisAlignment.start,
          children: List.generate(
            dashCount,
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

/// ================= CLEAN BADGE LIST CARD FOR "WHAT'S INCLUDED" =================
class ServicePerksListCard extends StatelessWidget {
  final List<dynamic> features;

  const ServicePerksListCard({
    super.key,
    required this.features,
  });

  static const _badgePresets = [
    (Color(0xFF10B981), Icons.check_circle_rounded),
    (Color(0xFF3B82F6), Icons.check_circle_rounded),
    (Color(0xFF8B5CF6), Icons.check_circle_rounded),
    (Color(0xFFFF6B00), Icons.check_circle_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.025),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: List.generate(features.length, (index) {
          final preset = _badgePresets[index % _badgePresets.length];
          final isFirst = index == 0;
          final isLast = index == features.length - 1;

          return Column(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(
                  14,
                  isFirst ? 14 : 11,
                  14,
                  isLast ? 14 : 11,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: preset.$1,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        preset.$2,
                        size: 17,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        features[index].toString(),
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w400,
                          color: Color(0xFF374151),
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (!isLast)
                const Padding(
                  padding: EdgeInsets.only(left: 58, right: 14),
                  child: DashedLine(),
                ),
            ],
          );
        }),
      ),
    );
  }
}