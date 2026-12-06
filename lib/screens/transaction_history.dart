import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../widgets/transactions/transaction_card.dart';
import '../widgets/transactions/transaction_details_bottom_sheet.dart';

class TransactionHistoryPage extends StatefulWidget {
  /// When provided, only transactions belonging to this booking are shown.
  final String? bookingId;

  const TransactionHistoryPage({super.key, this.bookingId});

  @override
  State<TransactionHistoryPage> createState() => _TransactionHistoryPageState();
}

class _TransactionHistoryPageState extends State<TransactionHistoryPage> {
  static const Color _primaryOrange = Color(0xFFFF5500);
  static const Color _bgSurface = Color(0xFFF8F9FA);
  static const Color _inkDark = Color(0xFF1C1C1C);
  static const Color _mutedText = Color(0xFF696969);
  static const Color _borderColor = Color(0xFFE5E7EB);

  final TextEditingController _searchController = TextEditingController();
  final GlobalKey _filterIconKey = GlobalKey();

  String searchQuery = "";
  String selectedFilter = "all"; // "all", "refund", "cashback", "success", "failed"
  String selectedDatePreset =
      "all_time"; // "all_time", "this_month", "last_30", "custom"
  DateTimeRange? selectedDateRange;
  int visibleCount = 10;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // Modern preset handler like Uber / Urban Company
  void _applyDatePreset(String preset) async {
    final now = DateTime.now();
    if (preset == "all_time") {
      setState(() {
        selectedDatePreset = "all_time";
        selectedDateRange = null;
        visibleCount = 10;
      });
    } else if (preset == "this_month") {
      final start = DateTime(now.year, now.month, 1);
      setState(() {
        selectedDatePreset = "this_month";
        selectedDateRange = DateTimeRange(start: start, end: now);
        visibleCount = 10;
      });
    } else if (preset == "last_30") {
      final start = now.subtract(const Duration(days: 30));
      setState(() {
        selectedDatePreset = "last_30";
        selectedDateRange = DateTimeRange(start: start, end: now);
        visibleCount = 10;
      });
    } else if (preset == "custom") {
      await _showCustomDateBottomSheet();
    }
  }

  // Modern Bottom Sheet Picker
  Future<void> _showCustomDateBottomSheet() async {
    final picked = await showModalBottomSheet<DateTimeRange>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) =>
          _CustomDateRangeBottomSheet(
            initialRange: selectedDateRange,
          ),
    );

    if (picked != null) {
      setState(() {
        selectedDatePreset = "custom";
        selectedDateRange = picked;
        visibleCount = 10;
      });
    }
  }

  Future<void> _openFilterMenu() async {
    const options = [
      ("all", "All"),
      ("refund", "Refund"),
      ("cashback", "Cashback"),
      ("success", "Success"),
      ("failed", "Failed"),
    ];

    final RenderBox? buttonBox =
    _filterIconKey.currentContext?.findRenderObject() as RenderBox?;
    final RenderBox? overlayBox =
    Overlay
        .of(context)
        .context
        .findRenderObject() as RenderBox?;

    if (buttonBox == null || overlayBox == null) return;

    final Offset topRight = buttonBox.localToGlobal(
      Offset(buttonBox.size.width, buttonBox.size.height + 6),
      ancestor: overlayBox,
    );

    final selected = await showMenu<String>(
      context: context,
      color: Colors.white,
      elevation: 6,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: _borderColor),
      ),
      position: RelativeRect.fromLTRB(
        topRight.dx - 180,
        topRight.dy,
        overlayBox.size.width - topRight.dx,
        0,
      ),
      items: [
        for (int i = 0; i < options.length; i++) ...[
          PopupMenuItem<String>(
            value: options[i].$1,
            height: 44,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  options[i].$2,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: selectedFilter == options[i].$1
                        ? FontWeight.w700
                        : FontWeight.w500,
                    color: selectedFilter == options[i].$1
                        ? _primaryOrange
                        : _inkDark,
                  ),
                ),
                if (selectedFilter == options[i].$1)
                  const Icon(
                    Icons.check_rounded,
                    size: 18,
                    color: _primaryOrange,
                  ),
              ],
            ),
          ),
          if (i < options.length - 1)
            const PopupMenuDivider(height: 1),
        ],
      ],
    );

    if (selected != null && selected != selectedFilter) {
      setState(() {
        selectedFilter = selected;
        visibleCount = 10;
      });
    }
  }

  bool _matchesCategoryFilter(Map<String, dynamic> data, String filter) {
    if (filter == "all") return true;

    final status = (data["status"] ?? "").toString().toLowerCase();
    final type = (data["type"] ?? data["category"] ?? "")
        .toString()
        .toLowerCase();
    final title = (data["title"] ?? "").toString().toLowerCase();

    switch (filter) {
      case "refund":
        return status == "refund" ||
            type.contains("refund") ||
            title.contains("refund");
      case "cashback":
        return status == "cashback" ||
            type.contains("cashback") ||
            title.contains("cashback");
      case "success":
        return status == "success" || status == "completed";
      case "failed":
        return status == "failed" || status == "failure";
      default:
        return status == filter;
    }
  }

  bool _matchesSearch(Map<String, dynamic> data, String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;

    final title = (data["title"] ?? "").toString().toLowerCase();
    final subtitle = (data["subtitle"] ??
        data["paymentMethod"] ??
        data["method"] ??
        "")
        .toString()
        .toLowerCase();
    final amount = (data["amount"] ?? "").toString().toLowerCase();

    return title.contains(q) || subtitle.contains(q) || amount.contains(q);
  }

  @override
  Widget build(BuildContext context) {
    final bool hasActiveStatusFilter = selectedFilter != "all";

    return Scaffold(
      backgroundColor: _bgSurface,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        surfaceTintColor: Colors.white,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: _inkDark,
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.bookingId == null
              ? "Activity & Transactions"
              : "Booking Transactions",
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: _inkDark,
            letterSpacing: -0.2,
          ),
        ),
      ),
      body: Column(
        children: [

          /// SEARCH FIELD + FILTER ICON
          Container(
            width: double.infinity,
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    onChanged: (value) =>
                        setState(() {
                          searchQuery = value;
                          visibleCount = 10;
                        }),
                    style: const TextStyle(fontSize: 14, color: _inkDark),
                    decoration: InputDecoration(
                      hintText: "Search transactions",
                      hintStyle:
                      const TextStyle(color: _mutedText, fontSize: 14),
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: _mutedText,
                        size: 20,
                      ),
                      suffixIcon: searchQuery.isNotEmpty
                          ? IconButton(
                        icon: const Icon(
                          Icons.close_rounded,
                          color: _mutedText,
                          size: 18,
                        ),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => searchQuery = "");
                        },
                      )
                          : null,
                      filled: true,
                      fillColor: Colors.white,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: _borderColor),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: _primaryOrange),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                InkWell(
                  key: _filterIconKey,
                  onTap: _openFilterMenu,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: hasActiveStatusFilter
                          ? const Color(0xFFFFF2EC)
                          : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: hasActiveStatusFilter
                            ? _primaryOrange
                            : _borderColor,
                      ),
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Icon(
                          Icons.filter_alt_outlined,
                          size: 21,
                          color: hasActiveStatusFilter
                              ? _primaryOrange
                              : _inkDark,
                        ),
                        if (hasActiveStatusFilter)
                          Positioned(
                            top: 8,
                            right: 8,
                            child: Container(
                              width: 7,
                              height: 7,
                              decoration: const BoxDecoration(
                                color: _primaryOrange,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          /// ORIGINAL DATE FILTER PILLS BAR
          Container(
            width: double.infinity,
            color: Colors.white,
            padding: const EdgeInsets.only(top: 2, bottom: 10),
            child: SizedBox(
              height: 34,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  _DateFilterChip(
                    label: "All Time",
                    icon: Icons.history_rounded,
                    selected: selectedDatePreset == "all_time",
                    onTap: () => _applyDatePreset("all_time"),
                  ),
                  const SizedBox(width: 8),
                  _DateFilterChip(
                    label: "This Month",
                    selected: selectedDatePreset == "this_month",
                    onTap: () => _applyDatePreset("this_month"),
                  ),
                  const SizedBox(width: 8),
                  _DateFilterChip(
                    label: "Last 30 Days",
                    selected: selectedDatePreset == "last_30",
                    onTap: () => _applyDatePreset("last_30"),
                  ),
                  const SizedBox(width: 8),
                  _DateFilterChip(
                    label: selectedDatePreset == "custom" &&
                        selectedDateRange != null
                        ? "${DateFormat('dd MMM').format(
                        selectedDateRange!.start)} - ${DateFormat('dd MMM')
                        .format(selectedDateRange!.end)}"
                        : "Custom Range",
                    icon: Icons.calendar_today_rounded,
                    selected: selectedDatePreset == "custom",
                    onTap: () => _applyDatePreset("custom"),
                    hasActiveCustom: selectedDatePreset == "custom",
                    onClear: () => _applyDatePreset("all_time"),
                  ),
                ],
              ),
            ),
          ),

          const Divider(height: 1, thickness: 1, color: _borderColor),

          /// TRANSACTIONS LIST
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collectionGroup("transactions")
                  .where(
                "userId",
                isEqualTo: FirebaseAuth.instance.currentUser!.uid,
              )
                  .orderBy("createdAt", descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: _primaryOrange,
                    ),
                  );
                }

                final docs = snapshot.data!.docs.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;

                  // Collection-group transactions are stored under
                  // bookings/{bookingId}/transactions/{transactionId}.
                  // Filter by the parent booking document when opened from
                  // a Booking Details screen.
                  if (widget.bookingId != null &&
                      doc.reference.parent.parent?.id != widget.bookingId) {
                    return false;
                  }

                  if (!_matchesCategoryFilter(data, selectedFilter)) {
                    return false;
                  }

                  if (!_matchesSearch(data, searchQuery)) {
                    return false;
                  }

                  if (selectedDateRange != null &&
                      data["createdAt"] != null) {
                    final createdAt =
                    (data["createdAt"] as Timestamp).toDate();

                    if (createdAt.isBefore(selectedDateRange!.start) ||
                        createdAt.isAfter(
                          selectedDateRange!.end.add(const Duration(days: 1)),
                        )) {
                      return false;
                    }
                  }

                  return true;
                }).toList();

                final visibleDocs = docs.take(visibleCount).toList();
                final bool hasMore = docs.length > visibleCount;

                if (docs.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: _borderColor),
                        ),
                        child: const Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.history_rounded,
                              size: 42,
                              color: Color(0xFF9CA3AF),
                            ),
                            SizedBox(height: 12),
                            Text(
                              "No transactions found",
                              style: TextStyle(
                                color: _inkDark,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              "Try switching filters, search terms, or date range.",
                              style: TextStyle(
                                color: _mutedText,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  itemCount: visibleDocs.length + (hasMore ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == visibleDocs.length) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: TextButton(
                            onPressed: () =>
                                setState(() => visibleCount += 10),
                            style: TextButton.styleFrom(
                              foregroundColor: _primaryOrange,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                            ),
                            child: const Text(
                              "Load more",
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                decoration: TextDecoration.underline,
                                decorationColor: _primaryOrange,
                              ),
                            ),
                          ),
                        ),
                      );
                    }

                    final data =
                    visibleDocs[index].data() as Map<String, dynamic>;

                    String? monthHeader;
                    bool isFirstInMonth = true;
                    bool isLastInMonth = true;

                    if (data["createdAt"] != null) {
                      final currentDate =
                      (data["createdAt"] as Timestamp).toDate();
                      final currentMonthLabel =
                      DateFormat('MMM yyyy').format(currentDate);

                      if (index == 0) {
                        monthHeader = currentMonthLabel;
                      } else {
                        final prevData = visibleDocs[index - 1].data()
                        as Map<String, dynamic>;
                        if (prevData["createdAt"] != null) {
                          final prevDate =
                          (prevData["createdAt"] as Timestamp).toDate();
                          final prevMonthLabel =
                          DateFormat('MMM yyyy').format(prevDate);
                          if (currentMonthLabel != prevMonthLabel) {
                            monthHeader = currentMonthLabel;
                          } else {
                            isFirstInMonth = false;
                          }
                        }
                      }

                      if (index + 1 < visibleDocs.length) {
                        final nextData = visibleDocs[index + 1].data()
                        as Map<String, dynamic>;
                        if (nextData["createdAt"] != null) {
                          final nextDate =
                          (nextData["createdAt"] as Timestamp).toDate();
                          final nextMonthLabel =
                          DateFormat('MMM yyyy').format(nextDate);
                          if (currentMonthLabel == nextMonthLabel) {
                            isLastInMonth = false;
                          }
                        }
                      }
                    }

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (monthHeader != null)
                          Padding(
                            padding: EdgeInsets.only(
                              top: index == 0 ? 2 : 16,
                              bottom: 8,
                            ),
                            child: Text(
                              monthHeader,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: _inkDark,
                              ),
                            ),
                          ),
                        TransactionCard(
                          data: data,
                          isFirstInGroup: isFirstInMonth,
                          isLastInGroup: isLastInMonth,
                          onTap: () => _showTransactionDetails(context, data),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showTransactionDetails(BuildContext context,
      Map<String, dynamic> data,) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => TransactionDetailsBottomSheet(data: data),
    );
  }
}

// Pill Date Filter Chip matching ChangeLanguageScreen & NotificationsScreen
class _DateFilterChip extends StatelessWidget {
  static const Color _primaryOrange = Color(0xFFFF5500);
  static const Color _bgSurface = Color(0xFFF8F9FA);
  static const Color _inkDark = Color(0xFF1C1C1C);
  static const Color _borderColor = Color(0xFFE5E7EB);

  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;
  final bool hasActiveCustom;
  final VoidCallback? onClear;

  const _DateFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.hasActiveCustom = false,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              size: 14,
              color: selected ? Colors.white : _inkDark,
            ),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : _inkDark,
            ),
          ),
          if (hasActiveCustom && onClear != null) ...[
            const SizedBox(width: 4),
            GestureDetector(
              onTap: onClear,
              child: const Icon(
                Icons.close_rounded,
                size: 14,
                color: Colors.white,
              ),
            ),
          ],
        ],
      ),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: _primaryOrange,
      backgroundColor: _bgSurface,
      side: BorderSide(
        color: selected ? _primaryOrange : _borderColor,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(999),
      ),
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.compact,
    );
  }
}

// Bottom Sheet Picker Dialog
class _CustomDateRangeBottomSheet extends StatefulWidget {
  final DateTimeRange? initialRange;

  const _CustomDateRangeBottomSheet({this.initialRange});

  @override
  State<_CustomDateRangeBottomSheet> createState() =>
      _CustomDateRangeBottomSheetState();
}

class _CustomDateRangeBottomSheetState
    extends State<_CustomDateRangeBottomSheet> {
  static const Color _primaryOrange = Color(0xFFFF5500);
  static const Color _primaryOrangeSoft = Color(0xFFFFF2EC);
  static const Color _inkDark = Color(0xFF1C1C1C);
  static const Color _borderColor = Color(0xFFE5E7EB);

  DateTimeRange? _selectedRange;

  @override
  void initState() {
    super.initState();
    _selectedRange = widget.initialRange;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: _borderColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            "Select Custom Date Range",
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: _inkDark,
            ),
          ),
          const SizedBox(height: 16),
          ListTile(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: _borderColor),
            ),
            tileColor: _primaryOrangeSoft.withValues(alpha: 0.35),
            leading: const Icon(
              Icons.calendar_month_rounded,
              color: _primaryOrange,
            ),
            title: Text(
              _selectedRange == null
                  ? "Tap to select range"
                  : "${DateFormat('dd MMM yyyy').format(
                  _selectedRange!.start)} - ${DateFormat('dd MMM yyyy').format(
                  _selectedRange!.end)}",
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: _inkDark,
              ),
            ),
            trailing: const Icon(Icons.chevron_right_rounded, color: _inkDark),
            onTap: () async {
              final picked = await showDateRangePicker(
                context: context,
                firstDate: DateTime(2022),
                lastDate: DateTime.now(),
                initialDateRange: _selectedRange,
                builder: (context, child) {
                  return Theme(
                    data: Theme.of(context).copyWith(
                      colorScheme: const ColorScheme.light(
                        primary: _primaryOrange,
                        onPrimary: Colors.white,
                        surface: Colors.white,
                        onSurface: _inkDark,
                      ),
                    ),
                    child: child!,
                  );
                },
              );
              if (picked != null) {
                setState(() => _selectedRange = picked);
              }
            },
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _primaryOrange,
                disabledBackgroundColor: _borderColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: 0,
              ),
              onPressed: _selectedRange == null
                  ? null
                  : () => Navigator.pop(context, _selectedRange),
              child: const Text(
                "Apply Filter",
                style: TextStyle(
                  fontSize: 15.5,
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.2,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}
