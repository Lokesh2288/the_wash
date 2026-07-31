import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../widgets/transactions/transaction_card.dart';
import '../widgets/transactions/transaction_details_bottom_sheet.dart';

class TransactionHistoryPage extends StatefulWidget {
  const TransactionHistoryPage({super.key});

  @override
  State<TransactionHistoryPage> createState() => _TransactionHistoryPageState();
}

class _TransactionHistoryPageState extends State<TransactionHistoryPage> {
  String selectedFilter = "all"; // "all", "success", "failed"
  String selectedDatePreset = "all_time"; // "all_time", "this_month", "last_30", "custom"
  DateTimeRange? selectedDateRange;
  int visibleCount = 10;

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
            color: Colors.black,
            size: 18,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          "Activity & Transactions",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Color(0xFF1F2937),
            letterSpacing: -0.4,
          ),
        ),
      ),
      body: Column(
        children: [
          // FILTER ROW 1: Status Filters
          // Container(
          //   height: 36,
          //   margin: const EdgeInsets.only(top: 8, bottom: 6),
          //   child: ListView(
          //     scrollDirection: Axis.horizontal,
          //     padding: const EdgeInsets.symmetric(horizontal: 16),
          //     children: [
          //       _TransactionTabChip(
          //         title: "All",
          //         selected: selectedFilter == "all",
          //         onTap: () => setState(() => selectedFilter = "all"),
          //       ),
          //       const SizedBox(width: 8),
          //       _TransactionTabChip(
          //         title: "Successful",
          //         selected: selectedFilter == "success",
          //         onTap: () => setState(() => selectedFilter = "success"),
          //       ),
          //       const SizedBox(width: 8),
          //       _TransactionTabChip(
          //         title: "Failed",
          //         selected: selectedFilter == "failed",
          //         onTap: () => setState(() => selectedFilter = "failed"),
          //       ),
          //     ],
          //   ),
          // ),

          // FILTER ROW 2: Date Filters (Urban Company/Uber Pill Style)
          Container(
            height: 36,
            margin: const EdgeInsets.only(bottom: 12),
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

          const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),

          /// TRANSACTIONS LIST
          Expanded(
            child: Container(
              color: const Color(0xFFF8FAFC),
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
                        color: Color(0xFF0F172A),
                      ),
                    );
                  }

                  final docs = snapshot.data!.docs.where((doc) {
                    final data = doc.data() as Map<String, dynamic>;

                    if (selectedFilter != "all" &&
                        data["status"] != selectedFilter) {
                      return false;
                    }

                    if (selectedDateRange != null &&
                        data["createdAt"] != null) {
                      final createdAt = (data["createdAt"] as Timestamp)
                          .toDate();

                      if (createdAt.isBefore(selectedDateRange!.start) ||
                          createdAt.isAfter(selectedDateRange!.end.add(
                              const Duration(days: 1)))) {
                        return false;
                      }
                    }

                    return true;
                  }).toList();

                  final visibleDocs = docs.take(visibleCount).toList();

                  if (docs.isEmpty) {
                    return const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.history_rounded, size: 48,
                              color: Color(0xFF94A3B8)),
                          SizedBox(height: 12),
                          Text(
                            "No transactions found",
                            style: TextStyle(
                              color: Color(0xFF64748B),
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    itemCount: visibleDocs.length +
                        (docs.length > visibleCount ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == visibleDocs.length) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 20),
                          child: Center(
                            child: TextButton(
                              onPressed: () =>
                                  setState(() => visibleCount += 10),
                              child: const Text(
                                "Load More",
                                style: TextStyle(
                                  color: Color(0xFFFF8A00),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        );
                      }

                      final data = visibleDocs[index].data() as Map<
                          String,
                          dynamic>;

                      return TransactionCard(
                        data: data,
                        onTap: () => _showTransactionDetails(context, data),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showTransactionDetails(BuildContext context,
      Map<String, dynamic> data) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => TransactionDetailsBottomSheet(data: data),
    );
  }
}

// Modern Minimalist Tab Chip
class _TransactionTabChip extends StatelessWidget {
  final String title;
  final bool selected;
  final VoidCallback onTap;

  const _TransactionTabChip({
    required this.title,
    required this.onTap,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Center(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 13,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected ? Colors.white : const Color(0xFF64748B),
            ),
          ),
        ),
      ),
    );
  }
}

// Urban Company / Uber Style Pill Date Filter Chip
class _DateFilterChip extends StatelessWidget {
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
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF424242) : Colors.white,
          border: Border.all(
            color: selected ? const Color(0xFF424242) : const Color(0xFFE2E8F0),
            width: selected ? 1.5 : 1.0,
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 14,
                color: selected ? const Color(0xFFFFFFFF) : const Color(
                    0xFF64748B),
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: selected ? const Color(0xFFFFFFFF) : const Color(
                    0xFF475569),
              ),
            ),
            if (hasActiveCustom && onClear != null) ...[
              const SizedBox(width: 4),
              GestureDetector(
                onTap: onClear,
                child: const Icon(
                  Icons.close_rounded,
                  size: 14,
                  color: Color(0xFFFFFFFF),
                ),
              ),
            ],
          ],
        ),
      ),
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
                color: const Color(0xFFE2E8F0),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            "Select Custom Date Range",
            style: TextStyle(fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0F172A)),
          ),
          const SizedBox(height: 16),
          ListTile(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            leading: const Icon(
                Icons.calendar_month_rounded, color: Color(0xFFFF8A00)),
            title: Text(
              _selectedRange == null
                  ? "Tap to select range"
                  : "${DateFormat('dd MMM yyyy').format(
                  _selectedRange!.start)} - ${DateFormat('dd MMM yyyy').format(
                  _selectedRange!.end)}",
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            trailing: const Icon(Icons.chevron_right_rounded),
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
                        primary: Color(0xFF0F172A),
                        onPrimary: Colors.white,
                        surface: Colors.white,
                        onSurface: Color(0xFF0F172A),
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
                backgroundColor: const Color(0xFF424242),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30)),
                elevation: 0,
              ),
              onPressed: _selectedRange == null
                  ? null
                  : () => Navigator.pop(context, _selectedRange),
              child: const Text(
                "Apply Filter",
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.2,),
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}