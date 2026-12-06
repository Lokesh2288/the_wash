import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ServiceOtpBottomSheet extends StatefulWidget {
  final String otp;
  final String? providerName;

  const ServiceOtpBottomSheet({
    super.key,
    required this.otp,
    this.providerName,
  });

  static Future<void> show(BuildContext context, {
    required String otp,
    String? providerName,
  }) {
    HapticFeedback.lightImpact();

    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      builder: (_) =>
          ServiceOtpBottomSheet(
            otp: otp,
            providerName: providerName,
          ),
    );
  }

  @override
  State<ServiceOtpBottomSheet> createState() =>
      _ServiceOtpBottomSheetState();
}

class _ServiceOtpBottomSheetState extends State<ServiceOtpBottomSheet> {
  static const Color _orange = Color(0xFFFF8A00);
  static const Color _text = Color(0xFF202124);
  static const Color _secondary = Color(0xFF737373);
  static const Color _border = Color(0xFFE5E7EB);
  static const Color _background = Color(0xFFF8F9FA);
  static const Color _green = Color(0xFF16A34A);

  bool _isCopied = false;

  Future<void> _copyToClipboard() async {
    await Clipboard.setData(
      ClipboardData(text: widget.otp),
    );

    if (!mounted) return;

    HapticFeedback.selectionClick();

    setState(() => _isCopied = true);

    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() => _isCopied = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = widget.providerName?.trim();

    final instruction = provider != null && provider.isNotEmpty
        ? 'Share this PIN with $provider when they arrive.'
        : 'Share this PIN with your service provider when they arrive.';

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery
              .of(context)
              .viewInsets
              .bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildHeader(),

            const Divider(
              height: 1,
              color: _border,
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(22, 26, 22, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Instruction
                  Text(
                    instruction,
                    style: const TextStyle(
                      fontSize: 14,
                      color: _secondary,
                      height: 1.5,
                    ),
                  ),

                  const SizedBox(height: 12),

                  // OTP Display
                  _buildOtpView(),

                  const SizedBox(height: 18),

                  // Security information
                  _buildSecurityNotice(),

                  const SizedBox(height: 24),

                  // Copy Button
                  _buildCopyButton(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 12, 12, 12),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'Service Start Pin',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: _text,
              ),
            ),
          ),

          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(
              Icons.close_rounded,
              color: _secondary,
              size: 22,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOtpView() {
    final digits = widget.otp.split('');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 22,
      ),
      decoration: BoxDecoration(
        color: _background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _border),
      ),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: digits.map((digit) {
          return Container(
            width: digits.length > 6 ? 38 : 46,
            height: 54,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: _border),
            ),
            child: Text(
              digit,
              style: const TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.w700,
                color: _text,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildSecurityNotice() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          Icons.info_outline_rounded,
          size: 17,
          color: _secondary,
        ),

        const SizedBox(width: 9),

        const Expanded(
          child: Text(
            'Never share this PIN over a phone call.',
            style: TextStyle(
              fontSize: 12,
              height: 1.5,
              color: _secondary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCopyButton() {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton.icon(
        onPressed: _copyToClipboard,
        icon: Icon(
          _isCopied
              ? Icons.check_rounded
              : Icons.copy_rounded,
          size: 18,
        ),
        label: Text(
          _isCopied ? 'Copied' : 'Copy Service PIN',
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: _orange,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(30),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}