import 'dart:ui';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import 'package:flutter/services.dart';
import '../widgets/reviews/review_section.dart';
import '../widgets/review_bottom_sheet.dart';
import 'booking_bottom_sheet.dart';
import 'booking_screen.dart';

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

  String? selectedPackageId;
  Map<String, dynamic>? selectedPackageData;


  List<QueryDocumentSnapshot> packages = [];
  bool packagesLoaded = false;

  List<QueryDocumentSnapshot> categories = [];
  bool categoriesLoaded = false;

  Map<String, dynamic>? appliedPromo;

  late ScrollController _scrollController;
  bool isCollapsed = false;

  @override
  void initState() {
    super.initState();

    _scrollController = ScrollController();

    _scrollController.addListener(() {
      if (_scrollController.offset > (MediaQuery
          .of(context)
          .size
          .width * 0.6)) {
        if (!isCollapsed) {
          setState(() => isCollapsed = true);
        }
      } else {
        if (isCollapsed) {
          setState(() => isCollapsed = false);
        }
      }
    });

    loadPackages();
    loadCategories();

    List<QueryDocumentSnapshot> packages = [];
    List<QueryDocumentSnapshot> categories = [];
    List<QueryDocumentSnapshot> addons = [];
  }

  String getExpiryText(Timestamp expiryTs) {
    final expiry = expiryTs.toDate();
    final now = DateTime.now();

    final diff = expiry.difference(now);

    if (diff.isNegative) {
      return "Expired";
    }

    if (diff.inDays > 0) {
      return "Expires in ${diff.inDays} day${diff.inDays > 1 ? "s" : ""}";
    }

    if (diff.inHours > 0) {
      return "Expires in ${diff.inHours} hr";
    }

    return "Expires in ${diff.inMinutes} min";
  }

  Future<void> applyPromo(Map<String, dynamic> promo) async {
    setState(() {
      appliedPromo = promo;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          "${promo["code"]} applied successfully",
        ),
      ),
    );
  }

  Future<void> _writeReview() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

    /// Get all completed bookings for this service
    final bookingSnap = await FirebaseFirestore.instance
        .collection("bookings")
        .where("userId", isEqualTo: user.uid)
        .where("serviceId", isEqualTo: widget.serviceId)
        .where("status", isEqualTo: "completed")
        .orderBy("bookingDate", descending: true)
        .get();

    debugPrint("Completed bookings = ${bookingSnap.docs.length}");

    if (bookingSnap.docs.isEmpty) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "Complete this service once before writing a review.",
          ),
        ),
      );
      return;
    }

    /// Find the newest booking that hasn't been reviewed yet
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

    /// Every completed booking already has a review.
    /// Open the latest review in edit mode.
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
    int totalCount = getTotalCategoryCount();

    if (selectedCategories.isEmpty || totalCount == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please select at least one category"),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

    /// 🔎 Check ACTIVE BOOKING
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
      "payment"
    ])
        .limit(1)
        .get();

    if (activeBooking.docs.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text(
                "You already have an active booking for this service")),
      );
      return;
    }

    if (widget.serviceId == "pick&drop_laundry" &&
        calculateTotalPrice() < 100) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Minimum order value ₹100 required")),
      );
      return;
    }

    final serviceDoc = await FirebaseFirestore.instance
        .collection("services")
        .doc(widget.serviceId)
        .get();
    final serviceData = serviceDoc.data();
    _openBookingSheet(serviceData?["name"] ?? "");
  }

  void _openBookingSheet(String serviceName) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return BookingBottomSheet(
          serviceId: widget.serviceId,
          serviceName: serviceName,
          packageData: selectedPackageData,
          selectedAddons: selectedAddons,
          selectedCategoryId: selectedCategoryId,
          selectedCategories: selectedCategories,
          categoryPrices: categoryPrices,
          addonsData: addonsData,
          appliedPromo: appliedPromo,
        );
      },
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

      final docs = snapshot.docs;

      setState(() {
        packages = docs;
        packagesLoaded = true;

        if (packages.isNotEmpty && selectedPackageId == null) {
          selectedPackageId = packages.first.id;
          selectedPackageData = {
            ...Map<String, dynamic>.from(
              packages.first.data() as Map<String, dynamic>,
            ),
            "id": packages.first.id,
          };

          loadCategoriesForPackage(selectedPackageId!);
        }
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        packagesLoaded = true;
      });
    }
  }

  Future<void> loadCategoriesForPackage(String packageId) async {
    try {
      categoriesLoaded = false;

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
        categoryPrices[data["name"]] =
            (data["price"] ?? 0).toDouble();
      }

      setState(() {
        categoriesLoaded = true;
      });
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
      setState(() {
        categories = snapshot.docs;
        categoriesLoaded = true;

        /// store category prices
        for (var doc in categories) {
          final data = doc.data() as Map<String, dynamic>;
          categoryPrices[data["name"]] = (data["price"] ?? 0).toDouble();
        }

        if (categories.isNotEmpty && selectedCategoryId == null) {
          selectedCategoryId = categories.first.id;
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        categoriesLoaded = true;
      });
    }
  }

  String getCategoryTitle(String serviceName) {
    final name = serviceName.toLowerCase();

    if (name.contains("car")) return "Select Your Vehicle Type";
    if (name.contains("ac")) return "Select Your AC Type";
    if (name.contains("solar")) return "Select Panel Type & Count";
    if (name.contains("laundry")) return "Select Items";
    if (name.contains("dishwashing")) return "Select place count";
    if (name.contains("toilet")) return "Select Type of Cleaning area";
    if (name.contains("water")) return "Select Water Tank Capacity";
    if (name.contains("roof_cleaning")) return "Select Size of Roof";
    if (name.contains("septic_tank")) return "Select place of Septic tank";

    return "Category";
  }

  double calculateTotalPrice() {
    double total = 0;

    selectedCategories.forEach((categoryName, qty) {
      final price = categoryPrices[categoryName] ?? 0;
      total += price * qty;
    });

    selectedAddons.forEach((id, qty) {
      final addon = addonsData[id];

      if (addon != null) {
        total +=
            ((addon["price"] ?? 0) as num)
                .toDouble() *
                qty;
      }
    });

    final packageDiscount =
    ((selectedPackageData?["discountPercentage"] ?? 0) as num)
        .toDouble();

    if (packageDiscount > 0) {
      total -= total * packageDiscount / 100;
    }

    return total;
  }

  double getPackageDiscountAmount() {
    final discountPercent =
    ((selectedPackageData?["discountPercentage"] ?? 0) as num)
        .toDouble();

    if (discountPercent <= 0) return 0;

    double subtotal = 0;

    selectedCategories.forEach((categoryName, qty) {
      final price = categoryPrices[categoryName] ?? 0;
      subtotal += price * qty;
    });

    selectedAddons.forEach((id, qty) {
      final addon = addonsData[id];

      if (addon != null) {
        subtotal +=
            ((addon["price"] ?? 0) as num)
                .toDouble() *
                qty;
      }
    });

    return subtotal * discountPercent / 100;
  }

  double getPromoDiscountAmount() {
    if (appliedPromo == null) return 0;

    final subtotal = calculateTotalPrice();

    double discount = 0;

    if (appliedPromo!["discountType"] == "percentage") {
      discount = subtotal *
          ((appliedPromo!["discountValue"] ?? 0) / 100);

      if (appliedPromo!["maxDiscount"] != null) {
        discount = discount.clamp(
          0,
          (appliedPromo!["maxDiscount"] as num).toDouble(),
        );
      }
    } else {
      discount =
          (appliedPromo!["discountValue"] as num)
              .toDouble();
    }

    return discount;
  }

  double getFinalPrice() {
    double total = calculateTotalPrice();

    total -= getPromoDiscountAmount();

    if (total < 0) {
      total = 0;
    }

    return total;
  }

  int getTotalCategoryCount() {
    int total = 0;

    selectedCategories.forEach((key, value) {
      total += value;
    });

    return total;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F4F4),

      /// ================= BOOK NOW =================
      bottomNavigationBar: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.fromLTRB(16, 5, 16, 5),
        decoration: BoxDecoration(
          color: Colors.white,

          /// TOP BORDER
          border: const Border(
            top: BorderSide(
              color: Color(0xFFE0E0E0),
              width: 1,
            ),
          ),

          /// TOP SHADOW WHEN PRICE DETAILS OPEN
          boxShadow: [
            const BoxShadow(
              color: Colors.black12,
              blurRadius: 12,
              spreadRadius: 1,
              offset: Offset(0, -3),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [

            /// EXPANDABLE PRICE DETAILS
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              transitionBuilder: (child, animation) {
                return SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.2),
                    end: Offset.zero,
                  ).animate(animation),
                  child: FadeTransition(
                    opacity: animation,
                    child: child,
                  ),
                );
              },
              child: showPriceDetails
                  ? Container(
                key: const ValueKey("priceDetails"),
                margin: const EdgeInsets.only(bottom: 5),
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 8),
                decoration: const BoxDecoration(
                  color: Colors.white,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                    /// TITLE
                    const Text(
                      "Price Summary",
                      style: TextStyle(
                        fontSize: 20,
                        color: Colors.black87,
                        fontWeight: FontWeight.w600,
                      ),
                    ),

                    const SizedBox(height: 10),

                    /// DASHED LINE
                    const DashedDivider(
                      height: 1,
                      color: Color(0xFFDDDDDD),
                    ),

                    const SizedBox(height: 10),

                    /// PACKAGE ROW
                    Row(
                      mainAxisAlignment:
                      MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "Package:",
                          style: const TextStyle(fontSize: 18),
                        ),
                        Text(
                          "${selectedPackageData?["name"] ??
                              "Select package"}",
                          style: const TextStyle(fontSize: 18),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    /// SERVICE TYPE TITLE
                    if (selectedCategories.isNotEmpty)
                      const Text(
                        "Service Categories:",
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.black54,
                          fontWeight: FontWeight.w500,
                        ),
                      ),

                    const SizedBox(height: 6),

                    /// CATEGORY
                    ...selectedCategories.entries.map((e) {
                      final price = categoryPrices[e.key] ?? 0;

                      return Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              "${e.key} x${e.value}",
                              style: const TextStyle(fontSize: 17),
                            ),
                            Text(
                              "₹${(price * e.value).toStringAsFixed(0)}",
                              style: const TextStyle(fontSize: 17),
                            ),
                          ],
                        ),
                      );
                    }),

                    if (selectedCategories.isNotEmpty)
                      const SizedBox(height: 16),

                    /// ADDONS TITLE
                    if (selectedAddons.isNotEmpty)
                      const Text(
                        "Add-ons",
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.black54,
                          fontWeight: FontWeight.w500,
                        ),
                      ),

                    const SizedBox(height: 6),

                    /// ADDONS
                    ...selectedAddons.entries.map((e) {
                      final addon = addonsData[e.key];
                      if (addon == null) return const SizedBox();

                      return Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text("${addon["name"]} x${e.value}"),
                            Text("₹${addon["price"] * e.value}"),
                          ],
                        ),
                      );
                    }).toList(),

                    const SizedBox(height: 10),

                    if (getPackageDiscountAmount() > 0)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            "Package Discount (${selectedPackageData?["discountPercentage"]}%)",
                            style: const TextStyle(
                              color: Colors.green,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            "-₹${getPackageDiscountAmount().toStringAsFixed(
                                0)}",
                            style: const TextStyle(
                              color: Colors.green,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),

                    if (appliedPromo != null) ...[
                      const SizedBox(height: 10),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            "Promo (${appliedPromo!["code"]})",
                            style: const TextStyle(
                              color: Colors.green,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            "-₹${getPromoDiscountAmount().toStringAsFixed(0)}",
                            style: const TextStyle(
                              color: Colors.green,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],

                    const SizedBox(height: 12),
                  ],
                ),
              )
                  : const SizedBox(width: 15),
            ),

            /// DASHED DIVIDER BETWEEN CARD AND BAR
            if (showPriceDetails)
              LayoutBuilder(
                builder: (context, constraints) {
                  return Row(
                    children: List.generate(
                      (constraints.constrainWidth() / 8).floor(),
                          (index) =>
                      const Expanded(
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 2),
                          child: Divider(
                            thickness: 1,
                            color: Colors.black26,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),

            if (showPriceDetails) const SizedBox(height: 8),

            /// MAIN BAR
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 5),
              decoration: const BoxDecoration(
                color: Colors.white,
              ),
              child: Row(
                children: [

                  /// LEFT SIDE
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [

                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 300),
                          transitionBuilder: (child, animation) {
                            return SlideTransition(
                              position: Tween<Offset>(
                                begin: const Offset(0, 0.3),
                                end: Offset.zero,
                              ).animate(animation),
                              child: FadeTransition(
                                opacity: animation,
                                child: child,
                              ),
                            );
                          },
                          child: Text(
                            calculateTotalPrice() == 0
                                ? "Select category"
                                : "Total: ₹${getFinalPrice().toStringAsFixed(
                                0)}",
                            key: ValueKey(calculateTotalPrice()),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF101010),
                            ),
                          ),
                        ),

                        GestureDetector(
                          onTap: () {
                            setState(() {
                              showPriceDetails = !showPriceDetails;
                            });
                          },
                          child: Row(
                            children: [
                              Text(
                                showPriceDetails
                                    ? "View less"
                                    : "View more",
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: const Color(0xFFFF8A00),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              Icon(
                                showPriceDetails
                                    ? Icons.keyboard_arrow_up
                                    : Icons.keyboard_arrow_down,
                                color: const Color(0xFFFF8A00),
                                size: 18,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 10),

                  /// BOOK BUTTON
                  SizedBox(
                    height: 45,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: getTotalCategoryCount() == 0
                            ? Colors.grey.shade300
                            : const Color(0xFFFF8A00),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 40),
                      ),
                      onPressed: getTotalCategoryCount() == 0
                          ? null
                          : _validateAndOpenBooking,
                      child: const Text(
                        "Book Now",
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),

      body: FutureBuilder<DocumentSnapshot>(
        future: FirebaseFirestore.instance
            .collection("services")
            .doc(widget.serviceId)
            .get(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return _shimmer();
          }

          if (!snapshot.hasData || snapshot.data!.data() == null) {
            return _shimmer();
          }

          final service =
          snapshot.data!.data() as Map<String, dynamic>;
          final serviceId = widget.serviceId;
          final screenWidth = MediaQuery
              .of(context)
              .size
              .width;
          final appBarHeight = MediaQuery
              .of(context)
              .size
              .width * 0.75;
          final controller = ScrollController();

          return CustomScrollView(
            controller: _scrollController,
            slivers: [

              /// ================= IMAGE HEADER =================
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

                      /// 🔥 BLUR BACKGROUND (fills screen)
                      Image.asset(
                        service["imageUrl"],
                        fit: BoxFit.cover,
                      ),

                      BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                        child: Container(color: Colors.black.withOpacity(0.3)),
                      ),

                      /// ✅ ACTUAL IMAGE (FULL, NOT CROPPED)
                      Image.asset(
                        service["imageUrl"],
                        fit: BoxFit.contain,
                        alignment: Alignment.centerRight,
                      ),

                      // 🌑 STRONG GRADIENT (better than before)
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

                      // 🔥 CONTENT
                      Positioned(
                        left: 20,
                        right: 20,
                        bottom: 30,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [

                            // ⭐ Rating Badge (Glass Style)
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

                            // 🏷 SERVICE NAME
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

                            // 💰 STARTING PRICE
                            Text(
                              "₹${service["basePrice"]}"
                                  "${serviceId == "solar_cleaning"
                                  ? " /panel"
                                  : ""} "
                                  "(Starting from)",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                                color: Colors.white.withOpacity(0.85),
                              ),
                            ),

                            const SizedBox(height: 12),

                            // ⚡ QUICK INFO ROW (like Urban Company)
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: (service["tags"] as List<dynamic>? ??
                                  [])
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

              /// ================= WHITE CONTENT =================
              SliverToBoxAdapter(
                child: Container(
                  padding: const EdgeInsets.all(25),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(35),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [

                      const SizedBox(height: 10),

                      /// ================= PACKAGES =================
                      SizedBox(
                        height: 130,
                        child: ListView.builder(
                          controller: controller,
                          scrollDirection: Axis.horizontal,
                          itemCount: packages.length,
                          itemBuilder: (context, index) {
                            final doc = packages[index];
                            final data = doc.data() as Map<String, dynamic>;
                            final id = doc.id;

                            final isSelected = selectedPackageId == id;
                            final isBasic = id.toLowerCase().contains("basic");
                            final isPremium = id.toLowerCase().contains(
                                "premium");

                            final discount = ((data["discountPercentage"] ??
                                0) as num).toDouble();

                            final price = ((data["price"] ?? 0) as num)
                                .toDouble();

                            final discountedPrice =
                            discount > 0
                                ? price - (price * discount / 100)
                                : price;

                            final textColor = isPremium ? Colors.white : Colors
                                .black;

                            return GestureDetector(
                              onTap: () async {
                                setState(() {
                                  selectedPackageId = id;
                                  selectedPackageData = {
                                    ...Map<String, dynamic>.from(data),
                                    "id": id,
                                  };
                                });

                                /// 🔥 auto center scroll
                                controller.animateTo(
                                  index * 210,
                                  duration: const Duration(milliseconds: 300),
                                  curve: Curves.easeInOut,
                                );

                                await loadCategoriesForPackage(id);
                              },

                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 250),
                                width: isSelected ? 210 : 190,
                                margin: const EdgeInsets.only(right: 14),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(20),

                                  /// ✅ BASIC = DARK GREY
                                  color: isBasic ? Colors.white : null,

                                  /// ✅ PREMIUM = GRADIENT
                                  gradient: isPremium
                                      ? const LinearGradient(
                                    colors: [
                                      Color(0xFFFF8A00),
                                      Color(0xFFFF5E00),
                                    ],
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                  )
                                      : null,

                                  /// ✅ BORDER FIX
                                  border: Border.all(
                                    color: isSelected
                                        ? (isBasic
                                        ? Colors.grey.shade700 // ✅ darker grey
                                        : const Color(0xFFFF8A00))
                                        : Colors.grey.shade400,
                                    width: isSelected ? 2 : 1,
                                  ),

                                  boxShadow: isSelected
                                      ? [
                                    BoxShadow(
                                      color: isBasic
                                          ? Colors.black.withOpacity(
                                          0.15) // ✅ stronger for light card
                                          : const Color(0xFFFF8A00).withOpacity(
                                          0.35),
                                      blurRadius: 16,
                                      spreadRadius: 1,
                                      offset: const Offset(0, 6),
                                    ),
                                  ]
                                      : [],
                                ),
                                child: Stack(
                                  children: [
                                    if (discount > 0)
                                      Positioned(
                                        right: 8,
                                        top: 8,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: isPremium
                                                ? Colors
                                                .white // ✅ on orange card
                                                : const Color(0xFFFF8A00),
                                            // ✅ on white card
                                            borderRadius: BorderRadius.circular(
                                                12),
                                          ),
                                          child: Text(
                                            "-$discount%",
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: isPremium
                                                  ? const Color(
                                                  0xFFFF8A00) // ✅ orange text
                                                  : Colors
                                                  .white, // ✅ white text
                                            ),
                                          ),
                                        ),
                                      ),

                                    /// CONTENT
                                    Padding(
                                      padding: const EdgeInsets.all(14),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment
                                            .start,
                                        children: [

                                          Text(
                                            data["name"] ?? "",
                                            style: TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.w600,
                                              color: textColor,
                                            ),
                                          ),

                                          const SizedBox(height: 6),

                                          Column(
                                            crossAxisAlignment: CrossAxisAlignment
                                                .start,
                                            children: [

                                              Row(
                                                children: [

                                                  /// 💰 PRICE
                                                  Text(
                                                    "₹${discountedPrice
                                                        .toStringAsFixed(0)}",
                                                    style: TextStyle(
                                                      fontSize: 24,
                                                      fontWeight: FontWeight
                                                          .bold,
                                                      color: textColor,
                                                    ),
                                                  ),

                                                  const SizedBox(width: 6),

                                                  Text(
                                                    "${widget.serviceId ==
                                                        "solar_cleaning"
                                                        ? "/panel Onwards"
                                                        : "Onwards"}",
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      color: textColor
                                                          .withOpacity(0.7),
                                                      fontWeight: FontWeight
                                                          .w400,
                                                    ),
                                                  ),
                                                ],
                                              ),

                                              /// 🪓 ORIGINAL PRICE (if discount)
                                              if (discount > 0)
                                                Row(
                                                  children: [
                                                    Text(
                                                      "₹${price.toStringAsFixed(
                                                          0)}",
                                                      style: TextStyle(
                                                        fontSize: 14,
                                                        decoration: TextDecoration
                                                            .lineThrough,
                                                        color: textColor,
                                                      ),
                                                    ),
                                                    const SizedBox(width: 6),

                                                    /// 💸 SAVE TEXT
                                                    Text(
                                                      "Save ₹${(price -
                                                          discountedPrice)
                                                          .toStringAsFixed(0)}",
                                                      style: TextStyle(
                                                        fontSize: 12,
                                                        color: textColor,
                                                        fontWeight: FontWeight
                                                            .w600,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 20),

                      if (selectedPackageData?["durationMinutes"] != null) ...[
                        Builder(
                          builder: (context) {
                            final totalMinutes = int.tryParse(
                                selectedPackageData!["durationMinutes"]
                                    .toString()) ??
                                0;
                            final hours = totalMinutes ~/ 60;
                            final minutes = totalMinutes % 60;

                            // Construct formatted time string (e.g., "1 hours 30 mins" or "45 minutes")
                            String durationString = "";
                            if (hours > 0 && minutes > 0) {
                              durationString = "$hours hours $minutes mins";
                            } else if (hours > 0) {
                              durationString =
                              "$hours ${hours == 1 ? 'hour' : 'hours'}";
                            } else {
                              durationString = "$minutes minutes";
                            }

                            return Align(
                              alignment: Alignment.centerLeft,
                              // Aligns pill to the left; change to center if needed
                              child: Container(
                                margin: const EdgeInsets.symmetric(
                                    vertical: 8.0),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 20, vertical: 8),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF424242),
                                  borderRadius: BorderRadius.circular(30),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  // 👈 Shrinks Row width to content only
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Container(
                                      child: const Icon(
                                        Icons.timer,
                                        size: 18,
                                        color: Color(0xFFFF8A00),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    const Text(
                                      "Duration:",
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w500,
                                        color: Colors.white,
                                        letterSpacing: -0.2,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      durationString,
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w500,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ],

                      const SizedBox(height: 24),

                      // 📋 WHAT’S INCLUDED SECTION
                      if (selectedPackageData != null &&
                          selectedPackageData!["features"] != null) ...[
                        const Text(
                          "What’s Included",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Encapsulating features in a subtle, clean card
                        Container(
                          width: double.infinity,
                          // padding: const EdgeInsets.all(16),
                          // decoration: BoxDecoration(
                          //   color: Colors.grey[50], // Very soft background
                          //   borderRadius: BorderRadius.circular(16),
                          //   border: Border.all(color: Colors.grey[200]!),
                          // ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ...(selectedPackageData!["features"] as List)
                                  .map((feature) {
                                final isLast = (selectedPackageData!["features"] as List)
                                    .last == feature;
                                return Padding(
                                  padding: EdgeInsets.only(
                                      bottom: isLast ? 0 : 12),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment
                                        .start,
                                    children: [
                                      // Premium Check Icon
                                      const Padding(
                                        padding: EdgeInsets.only(top: 2),
                                        child: Icon(
                                          Icons.check_circle_rounded,
                                          size: 20,
                                          color: Color(0xFF16A34A),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      // Feature Text
                                      Expanded(
                                        child: Text(
                                          feature.toString(),
                                          style: TextStyle(
                                            fontSize: 15,
                                            color: Colors.grey[800],
                                            height: 1.4,
                                            fontWeight: FontWeight.w400,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: 24),

                      FutureBuilder<QuerySnapshot>(
                        future: FirebaseFirestore.instance
                            .collection("promoCodes")
                            .where("isActive", isEqualTo: true)
                            .get(),
                        builder: (context, snapshot) {
                          if (!snapshot.hasData ||
                              snapshot.data!.docs.isEmpty) {
                            return const SizedBox();
                          }

                          final promoDocs = snapshot.data!.docs.where((doc) {
                            final promo =
                            doc.data() as Map<String, dynamic>;

                            final services =
                                promo["applicableServices"]
                                as List<dynamic>? ??
                                    [];

                            return services.isEmpty ||
                                services.contains(widget.serviceId);
                          }).toList();

                          if (promoDocs.isEmpty) {
                            return const SizedBox();
                          }

                          return Column(
                            children: promoDocs.map((doc) {
                              final promo =
                              doc.data() as Map<String, dynamic>;

                              final bool isApplied =
                                  appliedPromo?["code"] ==
                                      promo["code"];

                              final bool canApplyPromo = true;

                              final Timestamp? expiryTs =
                              promo["expiryDate"] as Timestamp?;

                              final bool isExpired =
                                  expiryTs != null &&
                                      expiryTs.toDate().isBefore(
                                        DateTime.now(),
                                      );

                              return Container(
                                margin: const EdgeInsets.only(
                                  bottom: 14,
                                ),

                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(20),

                                  border: Border.all(
                                    color: const Color(0xFFE5E7EB),
                                    // light grey
                                    width: 1,
                                  ),

                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.04),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),

                                child: Stack(
                                  children: [

                                    Positioned(
                                      top: 0,
                                      left: 0,
                                      child: Container(
                                        padding:
                                        const EdgeInsets.symmetric(
                                          horizontal: 20,
                                          vertical: 10,
                                        ),
                                        decoration:
                                        const BoxDecoration(
                                          color: Color(0xFF424242),
                                          borderRadius:
                                          BorderRadius.only(
                                            topLeft:
                                            Radius.circular(20),
                                            bottomRight:
                                            Radius.circular(20),
                                          ),
                                        ),

                                        child: RichText(
                                          text: TextSpan(
                                            children: [
                                              const TextSpan(
                                                text: "Get ",
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 15,
                                                  fontWeight:
                                                  FontWeight.w600,
                                                ),
                                              ),
                                              TextSpan(
                                                text:
                                                "${promo["discountValue"]}% OFF",
                                                style:
                                                const TextStyle(
                                                  color:
                                                  Color(0xFFFF8A00),
                                                  fontSize: 15,
                                                  fontWeight:
                                                  FontWeight.w700,
                                                ),
                                              ),
                                              const TextSpan(
                                                text: " with ",
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 15,
                                                  fontWeight:
                                                  FontWeight.w600,
                                                ),
                                              ),
                                              TextSpan(
                                                text:
                                                promo["code"] ?? "",
                                                style:
                                                const TextStyle(
                                                  color:
                                                  Color(0xFFFF8A00),
                                                  fontSize: 15,
                                                  fontWeight:
                                                  FontWeight.w700,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),

                                    Padding(
                                      padding:
                                      const EdgeInsets.fromLTRB(
                                        16,
                                        52,
                                        16,
                                        10,
                                      ),
                                      child: Row(
                                        children: [

                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                              CrossAxisAlignment
                                                  .start,
                                              children: [

                                                Column(
                                                  crossAxisAlignment: CrossAxisAlignment
                                                      .start,
                                                  children: [

                                                    Text(
                                                      promo["title"] ?? "",
                                                      style: const TextStyle(
                                                        color: Colors.black87,
                                                        fontSize: 13,
                                                        fontWeight: FontWeight
                                                            .w400,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 4),

                                                    Text(
                                                      "Save up to ₹${promo["maxDiscount"] ??
                                                          0}",
                                                      style: const TextStyle(
                                                        color: Colors.green,
                                                        fontSize: 12,
                                                        fontWeight: FontWeight
                                                            .w400,
                                                      ),
                                                    ),
                                                  ],
                                                ),

                                                if (isExpired)
                                                  const Text(
                                                    "Promo code expired",
                                                    style: TextStyle(
                                                      color: Colors.red,
                                                      fontSize: 12,
                                                      fontWeight:
                                                      FontWeight.w600,
                                                    ),
                                                  )
                                                else
                                                  Column(
                                                    crossAxisAlignment: CrossAxisAlignment
                                                        .start,
                                                    children: [
                                                      Row(
                                                        children: [

                                                          /// Expiry text (only if available)
                                                          if (expiryTs !=
                                                              null) ...[
                                                            const Icon(
                                                              Icons.schedule,
                                                              size: 14,
                                                              color: Colors.red,
                                                            ),

                                                            const SizedBox(
                                                                width: 4),

                                                            Expanded(
                                                              child: Text(
                                                                getExpiryText(
                                                                    expiryTs),
                                                                style: const TextStyle(
                                                                  color: Colors
                                                                      .red,
                                                                  fontSize: 12,
                                                                  fontWeight: FontWeight
                                                                      .w600,
                                                                ),
                                                              ),
                                                            ),
                                                          ] else
                                                            const Spacer(),

                                                          /// Apply Button
                                                          GestureDetector(
                                                            onTap: (isExpired ||
                                                                !canApplyPromo)
                                                                ? null
                                                                : () {
                                                              if (isApplied) {
                                                                setState(() {
                                                                  appliedPromo =
                                                                  null;
                                                                });
                                                                return;
                                                              }

                                                              applyPromo(promo);
                                                            },
                                                            child: Container(
                                                              padding: const EdgeInsets
                                                                  .symmetric(
                                                                horizontal: 16,
                                                                vertical: 6,
                                                              ),
                                                              decoration: BoxDecoration(
                                                                gradient: !canApplyPromo
                                                                    ? const LinearGradient(
                                                                  colors: [
                                                                    Colors.grey,
                                                                    Colors.grey,
                                                                  ],
                                                                )
                                                                    : isApplied
                                                                    ? const LinearGradient(
                                                                  colors: [
                                                                    Color(
                                                                        0xFF22C55E),
                                                                    Color(
                                                                        0xFF16A34A),
                                                                  ],
                                                                )
                                                                    : const LinearGradient(
                                                                  colors: [
                                                                    Color(
                                                                        0xFFFF8A00),
                                                                    Color(
                                                                        0xFFFF5E00),
                                                                  ],
                                                                ),
                                                                borderRadius: BorderRadius
                                                                    .circular(
                                                                    30),
                                                              ),
                                                              child: Text(
                                                                isExpired
                                                                    ? "Expired"
                                                                    : isApplied
                                                                    ? "✓ Applied"
                                                                    : "Apply",
                                                                style: const TextStyle(
                                                                  color: Colors
                                                                      .white,
                                                                  fontWeight: FontWeight
                                                                      .w400,
                                                                  fontSize: 13,
                                                                ),
                                                              ),
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ],
                                                  ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          );
                        },
                      ),

                      const SizedBox(height: 10),

                      /// ================= CATEGORY =================
                      if (categories.isNotEmpty)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [

                            Text(
                              getCategoryTitle(service["name"]),
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                letterSpacing: -0.5,
                              ),
                            ),

                            GridView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: categories.length,
                              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                crossAxisSpacing: 14,
                                mainAxisSpacing: 14,
                                childAspectRatio: 0.68, // 🔥 FIX (was 0.75 → causing overflow)
                              ),
                              itemBuilder: (context, index) {
                                final doc = categories[index];
                                final data = doc.data() as Map<String, dynamic>;

                                final name = data["name"];
                                final price = categoryPrices[name] ?? 0;
                                final qty = selectedCategories[name] ?? 0;

                                return Container(
                                  padding: const EdgeInsets.all(2),

                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(24),

                                    /// ✅ LIGHT GREY BORDER
                                    border: Border.all(
                                      color: qty > 0
                                          ? const Color(0xFFFF8A00)
                                          : Colors.grey.shade300,
                                      width: 0.6,
                                    ),

                                    /// ✅ SHADOW ONLY WHEN QTY > 0
                                    boxShadow: qty > 0
                                        ? [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.08),
                                        blurRadius: 12,
                                        offset: const Offset(0, 4),
                                      ),
                                    ]
                                        : [],
                                  ),

                                  child: Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(22),
                                    ),

                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment
                                          .spaceBetween,
                                      children: [

                                        /// IMAGE
                                        Flexible(
                                          child: Image.asset(
                                            data["iconUrl"],
                                            height: 70,
                                            fit: BoxFit.contain,
                                            errorBuilder: (context, error,
                                                stackTrace) {
                                              return Icon(
                                                  Icons.image_not_supported);
                                            },
                                          ),
                                        ),

                                        const SizedBox(height: 1),

                                        /// TITLE
                                        Text(
                                          name,
                                          textAlign: TextAlign.center,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w400,
                                          ),
                                        ),

                                        const DashedDivider(
                                          height: 1,
                                          color: Color(0xFFDDDDDD),
                                        ),

                                        /// PRICE
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment
                                              .center,
                                          children: [
                                            Text(
                                              "₹$price",
                                              style: const TextStyle(
                                                fontSize: 18,
                                                fontWeight: FontWeight.w400,
                                                color: Colors.black54,
                                              ),
                                            ),

                                            if (widget.serviceId ==
                                                "solar_cleaning")
                                              const Text(
                                                " /panel",
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.black45,
                                                ),
                                              ),
                                          ],
                                        ),

                                        const SizedBox(height: 1),

                                        /// STEPPER
                                        Container(
                                          height: 38,
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(
                                                30),
                                            color: Colors.grey.shade100,
                                          ),
                                          child: Row(
                                            mainAxisAlignment: MainAxisAlignment
                                                .spaceAround,
                                            children: [

                                              /// ➖
                                              GestureDetector(
                                                onTap: () {
                                                  setState(() {
                                                    if (qty > 0) {
                                                      if (qty == 1) {
                                                        selectedCategories
                                                            .remove(name);
                                                      } else {
                                                        selectedCategories[name] =
                                                            qty - 1;
                                                      }
                                                    }
                                                  });
                                                },
                                                child: const Icon(
                                                    Icons.remove, size: 18),
                                              ),

                                              /// QTY
                                              Text(
                                                qty.toString(),
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),

                                              /// ➕
                                              GestureDetector(
                                                onTap: () {
                                                  setState(() {
                                                    selectedCategories[name] =
                                                        qty + 1;
                                                  });
                                                },
                                                child: const Icon(
                                                  Icons.add,
                                                  size: 18,
                                                  color: Color(0xFFFF8A00),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),

                            const SizedBox(height: 20),

                            /// dashed divider
                            SizedBox(
                              width: double.infinity,
                              child: LayoutBuilder(
                                builder: (context, constraints) {
                                  return Row(
                                    children: List.generate(
                                      (constraints.constrainWidth() / 6)
                                          .floor(),
                                          (index) =>
                                          Expanded(
                                            child: Padding(
                                              padding: const EdgeInsets
                                                  .symmetric(horizontal: 2),
                                              child: Divider(
                                                thickness: 1,
                                                color: Colors.grey,
                                              ),
                                            ),
                                          ),
                                    ),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(height: 20),
                          ],
                        ),

                      /// ================= ADDONS =================
                      StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection("services")
                            .doc(widget.serviceId)
                            .collection("addons")
                            .orderBy("sortOrder")
                            .snapshots(),
                        builder: (context, addSnap) {
                          if (!addSnap.hasData ||
                              addSnap.data!.docs.isEmpty) {
                            return const SizedBox();
                          }

                          return Container(
                            // margin: const EdgeInsets.only(top: 10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [

                                /// 🔥 TITLE
                                const Text(
                                  "Add-ons",
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: -0.5,
                                  ),
                                ),

                                const SizedBox(height: 4),

                                const Text(
                                  "Enhance your service!",
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.black54,
                                  ),
                                ),

                                const SizedBox(height: 16),

                                /// 🔥 ADD-ONS LIST
                                ...addSnap.data!.docs.map((doc) {
                                  final data = doc.data() as Map<String,
                                      dynamic>;
                                  addonsData[doc.id] = data;

                                  int qty = selectedAddons[doc.id] ?? 0;

                                  return StatefulBuilder(
                                    builder: (context, setLocalState) {
                                      bool expanded = data["expanded"] ?? false;
                                      return Container(
                                        margin: const EdgeInsets.only(
                                            bottom: 14),
                                        padding: const EdgeInsets.all(14),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.circular(
                                              18),

                                          /// 🔶 BORDER (dynamic)
                                          border: Border.all(
                                            color: qty > 0
                                                ? const Color(
                                                0xFFFF8A00) // Orange
                                                : Colors.grey.shade200,
                                            width: qty > 0 ? 1 : 1,
                                          ),

                                          /// 🔥 SHADOW (only when selected)
                                          boxShadow: qty > 0
                                              ? [
                                            BoxShadow(
                                              color: Colors.black.withOpacity(
                                                  0.08),
                                              blurRadius: 12,
                                              spreadRadius: 1,
                                              offset: const Offset(0, 4),
                                            ),
                                          ]
                                              : [],
                                        ),

                                        child: Container(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment
                                                .start,
                                            children: [

                                              /// 🔶 TOP ROW (ICON + TEXT)
                                              Row(
                                                crossAxisAlignment: CrossAxisAlignment
                                                    .start,
                                                children: [

                                                  /// ICON
                                                  // SizedBox(
                                                  //   height: 62,
                                                  //   width: 62,
                                                  //   child: data["iconUrl"] !=
                                                  //       null
                                                  //       ? Image.asset(
                                                  //     data["iconUrl"],
                                                  //     fit: BoxFit.contain,
                                                  //   )
                                                  //       : const Icon(
                                                  //     Icons.cleaning_services,
                                                  //     color: Color(0xFFFF8A00),
                                                  //   ),
                                                  // ),
                                                  Container(
                                                    height: 60,
                                                    width: 60,
                                                    padding: const EdgeInsets
                                                        .all(10),
                                                    decoration: BoxDecoration(
                                                      color: Colors.white,
                                                      borderRadius: BorderRadius
                                                          .circular(12),
                                                      boxShadow: [
                                                        BoxShadow(
                                                          color: Colors.black
                                                              .withOpacity(
                                                              0.05),
                                                          blurRadius: 8,
                                                        ),
                                                      ],
                                                    ),
                                                    child: Image.asset(
                                                      data["iconUrl"],
                                                      fit: BoxFit.contain,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 14),

                                                  /// TEXT
                                                  Expanded(
                                                    child: Column(
                                                      crossAxisAlignment: CrossAxisAlignment
                                                          .start,
                                                      children: [

                                                        Text(
                                                          data["name"],
                                                          style: const TextStyle(
                                                            fontSize: 15,
                                                            fontWeight: FontWeight
                                                                .w400,
                                                          ),
                                                        ),

                                                        const SizedBox(
                                                            height: 4),

                                                        if (data["desc"] !=
                                                            null)
                                                          Column(
                                                            crossAxisAlignment: CrossAxisAlignment
                                                                .start,
                                                            children: [
                                                              Text(
                                                                data["desc"],
                                                                maxLines: expanded
                                                                    ? null
                                                                    : 2,
                                                                overflow: expanded
                                                                    ? TextOverflow
                                                                    .visible
                                                                    : TextOverflow
                                                                    .ellipsis,
                                                                style: const TextStyle(
                                                                  fontSize: 13,
                                                                  color: Colors
                                                                      .black54,
                                                                ),
                                                              ),

                                                              const SizedBox(
                                                                  height: 2),

                                                              GestureDetector(
                                                                onTap: () {
                                                                  setLocalState(() {
                                                                    data["expanded"] =
                                                                    !expanded;
                                                                  });
                                                                },
                                                                child: Text(
                                                                  expanded
                                                                      ? "Read less"
                                                                      : "Read more",
                                                                  style: const TextStyle(
                                                                    color: Color(
                                                                        0xFFFF8A00),
                                                                    fontWeight: FontWeight
                                                                        .w600,
                                                                  ),
                                                                ),
                                                              ),
                                                            ],
                                                          ),
                                                      ],
                                                    ),
                                                  ),
                                                ],
                                              ),

                                              const SizedBox(height: 12),

                                              /// 🔸 DASHED DIVIDER
                                              Row(
                                                children: List.generate(
                                                  30,
                                                      (index) =>
                                                      Expanded(
                                                        child: Container(
                                                          height: 1,
                                                          color: index % 2 == 0
                                                              ? Colors.grey
                                                              .shade300
                                                              : Colors
                                                              .transparent,
                                                        ),
                                                      ),
                                                ),
                                              ),

                                              const SizedBox(height: 12),

                                              /// 🔻 BOTTOM ROW (PRICE + BUTTON)
                                              Row(
                                                mainAxisAlignment: MainAxisAlignment
                                                    .spaceBetween,
                                                children: [

                                                  /// PRICE
                                                  Text(
                                                    "+₹${data["price"]}",
                                                    style: const TextStyle(
                                                      fontSize: 16,
                                                      fontWeight: FontWeight
                                                          .w500,
                                                      color: Color(0xFF101010),
                                                    ),
                                                  ),

                                                  /// BUTTON / STEPPER
                                                  if (qty == 0)
                                                    GestureDetector(
                                                      onTap: () {
                                                        setState(() {
                                                          selectedAddons[doc
                                                              .id] = 1;
                                                        });
                                                      },
                                                      child: Container(
                                                        padding: const EdgeInsets
                                                            .symmetric(
                                                            horizontal: 16,
                                                            vertical: 6),
                                                        decoration: BoxDecoration(
                                                          gradient: const LinearGradient(
                                                            colors: [
                                                              Color(0xFFFF8A00),
                                                              Color(0xFFFF5E00),
                                                            ],
                                                          ),
                                                          borderRadius: BorderRadius
                                                              .circular(30),
                                                        ),
                                                        child: const Row(
                                                          children: [
                                                            Text(
                                                              "Add",
                                                              style: TextStyle(
                                                                color: Colors
                                                                    .white,
                                                                fontSize: 14,
                                                                fontWeight: FontWeight
                                                                    .w600,
                                                              ),
                                                            ),
                                                            SizedBox(width: 4),
                                                            Icon(Icons.add,
                                                                size: 16,
                                                                color: Colors
                                                                    .white),
                                                          ],
                                                        ),
                                                      ),
                                                    )
                                                  else
                                                    Container(
                                                      decoration: BoxDecoration(
                                                        borderRadius: BorderRadius
                                                            .circular(30),
                                                        border:
                                                        Border.all(
                                                            color: Colors.grey
                                                                .shade300),
                                                      ),
                                                      child: Row(
                                                        children: [

                                                          GestureDetector(
                                                            onTap: () {
                                                              setState(() {
                                                                if (qty == 1) {
                                                                  selectedAddons
                                                                      .remove(
                                                                      doc.id);
                                                                } else {
                                                                  selectedAddons[doc
                                                                      .id] =
                                                                      qty - 1;
                                                                }
                                                              });
                                                            },
                                                            child: const Padding(
                                                              padding: EdgeInsets
                                                                  .all(8),
                                                              child: Icon(
                                                                  Icons.remove,
                                                                  size: 16),
                                                            ),
                                                          ),

                                                          Text(
                                                            qty.toString(),
                                                            style: const TextStyle(
                                                                fontWeight: FontWeight
                                                                    .w600),
                                                          ),

                                                          GestureDetector(
                                                            onTap: () {
                                                              setState(() {
                                                                selectedAddons[doc
                                                                    .id] =
                                                                    qty + 1;
                                                              });
                                                            },
                                                            child: const Padding(
                                                              padding: EdgeInsets
                                                                  .all(8),
                                                              child: Icon(
                                                                Icons.add,
                                                                size: 16,
                                                                color: Color(
                                                                    0xFFFF8A00),
                                                              ),
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    },
                                  );
                                }).toList(),

                                const SizedBox(height: 20),
                              ],
                            ),
                          );
                        },
                      ),

                      const SizedBox(height: 20),

                      /// 📝 DESCRIPTION SECTION
                      if (service["description"] != null &&
                          service["description"]
                              .toString()
                              .isNotEmpty) ...[
                        const Text(
                          "Description",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.5, // Tighter tracking for a modern header look
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          service["description"],
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w400,
                            color: Colors.grey[700],
                            height: 1.5,
                            letterSpacing: 0.1,
                          ),
                        ),
                      ],

                      const SizedBox(height: 20),

                      /// dashed divider
                      SizedBox(
                        width: double.infinity,
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            return Row(
                              children: List.generate(
                                (constraints.constrainWidth() / 6)
                                    .floor(),
                                    (index) =>
                                    Expanded(
                                      child: Padding(
                                        padding: const EdgeInsets
                                            .symmetric(horizontal: 2),
                                        child: Divider(
                                          thickness: 1,
                                          color: Colors.grey,
                                        ),
                                      ),
                                    ),
                              ),
                            );
                          },
                        ),
                      ),

                      const SizedBox(height: 20),

                      ReviewSection(
                        serviceId: widget.serviceId,
                        onWriteReview: _writeReview,
                      ),

                      const SizedBox(height: 30),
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

  Widget priceBreakdown() {
    if (selectedPackageData == null) return const SizedBox();

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        children: [

          /// PACKAGE
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(selectedPackageData?["name"] ?? "Package"),
              Text("₹${selectedPackageData?["price"] ?? 0}"),
            ],
          ),

          /// CATEGORY
          ...selectedCategories.entries.map((e) {
            return Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text("${e.key} x${e.value}"),
                  const Text(""),
                ],
              ),
            );
          }),

          /// ADDONS
          ...selectedAddons.entries.map((e) {
            final addon = addonsData[e.key];
            if (addon == null) return const SizedBox();

            return Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text("${addon["name"]} x${e.value}"),
                Text("₹${addon["price"] * e.value}"),
              ],
            );
          }).toList(),

          const Divider(),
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
        border: Border.all(
          color: Colors.white.withOpacity(0.25),
        ),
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

  Widget _buildQuickInfo(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.white, size: 14),
          const SizedBox(width: 4),
          Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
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

class DashedDivider extends StatelessWidget {
  final double height;
  final Color color;

  const DashedDivider({
    this.height = 1,
    this.color = Colors.grey,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final boxWidth = constraints.constrainWidth();
        const dashWidth = 6.0;
        const dashSpace = 4.0;
        final dashCount = (boxWidth / (dashWidth + dashSpace)).floor();

        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(dashCount, (_) {
            return SizedBox(
              width: dashWidth,
              height: height,
              child: DecoratedBox(
                decoration: BoxDecoration(color: color),
              ),
            );
          }),
        );
      },
    );
  }
}