import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class TransactionDetailRow extends StatefulWidget {
  final String title;
  final String value;
  final bool isBold;
  final bool isCopyable;

  const TransactionDetailRow({
    super.key,
    required this.title,
    required this.value,
    this.isBold = false,
    this.isCopyable = false,
  });

  @override
  State<TransactionDetailRow> createState() =>
      _TransactionDetailRowState();
}

class _TransactionDetailRowState extends State<TransactionDetailRow> {
  bool copied = false;

  Future<void> _copy() async {
    await Clipboard.setData(
      ClipboardData(text: widget.value),
    );

    if (!mounted) return;

    setState(() {
      copied = true;
    });

    await Future.delayed(const Duration(seconds: 2));

    if (!mounted) return;

    setState(() {
      copied = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [

          /// Title
          Expanded(
            flex: 3,
            child: Text(
              widget.title,
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xFF64748B),
                fontWeight: FontWeight.w400,
              ),
            ),
          ),

          /// Value
          Expanded(
            flex: 5,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [

                Expanded(
                  child: Text(
                    widget.value,
                    textAlign: TextAlign.end,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      color: const Color(0xFF0F172A),
                      fontWeight: widget.isBold
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                ),

                if (widget.isCopyable) ...[
                  const SizedBox(width: 8),

                  InkWell(
                    borderRadius: BorderRadius.circular(30),
                    onTap: _copy,
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: AnimatedSwitcher(
                        duration:
                        const Duration(milliseconds: 250),
                        transitionBuilder:
                            (child, animation) =>
                            ScaleTransition(
                              scale: animation,
                              child: child,
                            ),
                        child: copied
                            ? Row(
                          key: const ValueKey("done"),
                          mainAxisSize: MainAxisSize.min,
                          children: const [

                            Icon(
                              Icons.check_circle_rounded,
                              color: Colors.green,
                              size: 14,
                            ),

                            SizedBox(width: 4),

                            Text(
                              "Copied",
                              style: TextStyle(
                                color: Colors.green,
                                fontWeight:
                                FontWeight.w600,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        )
                            : const Icon(
                          Icons.copy_rounded,
                          key: ValueKey("copy"),
                          size: 16,
                          color: Color(0xFF94A3B8),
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
    );
  }
}