import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ServiceOtpBottomSheet extends StatelessWidget {
  final String otp;
  final String? agentName;
  final String? agentPhoto;
  final String? vehicleType;
  final String? vehicleNumber;
  final double? rating;
  final int? totalReviews;
  final String? serviceName;

  const ServiceOtpBottomSheet({
    super.key,
    required this.otp,
    this.agentName,
    this.agentPhoto,
    this.vehicleType,
    this.vehicleNumber,
    this.rating,
    this.totalReviews,
    this.serviceName,
  });

  static Future<void> show(
      BuildContext context, {
        required String otp,
        String? agentName,
        String? agentPhoto,
        String? vehicleType,
        String? vehicleNumber,
        double? rating,
        int? totalReviews,
        String? serviceName,
      }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ServiceOtpBottomSheet(
        otp: otp,
        agentName: agentName,
        agentPhoto: agentPhoto,
        vehicleType: vehicleType,
        vehicleNumber: vehicleNumber,
        rating: rating,
        totalReviews: totalReviews,
        serviceName: serviceName,
      ),
    );
  }

  Future<void> _copyOtp(BuildContext context, String cleanOtp) async {
    if (cleanOtp.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: cleanOtp));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Service OTP copied to clipboard'),
          duration: Duration(seconds: 2),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final cleanOtp = otp.trim();
    final digits = cleanOtp.isNotEmpty
        ? cleanOtp.split('')
        : const ['-', '-', '-', '-'];

    final cleanName = agentName?.trim() ?? '';
    final cleanPhoto = agentPhoto?.trim() ?? '';
    final cleanVehicleType = vehicleType?.trim() ?? '';
    final cleanVehicleNumber = vehicleNumber?.trim().toUpperCase() ?? '';
    final hasAgentDetails = cleanName.isNotEmpty ||
        cleanVehicleType.isNotEmpty ||
        cleanVehicleNumber.isNotEmpty;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Drag handle
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              const SizedBox(height: 18),

              // Top status pill ("Agent Arrived")
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF4E8),
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(
                      color: const Color(0xFFFF5E00).withOpacity(0.25)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.verified_user_rounded,
                      size: 15,
                      color: Color(0xFFFF6B00),
                    ),
                    SizedBox(width: 6),
                    Text(
                      'AGENT HAS ARRIVED',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.7,
                        color: Color(0xFFFF6B00),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Title & subtitle
              const Text(
                'Share Service OTP to Start',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF111827),
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                cleanName.isNotEmpty
                    ? 'Tell this code to $cleanName before starting ${(serviceName?.trim().isNotEmpty ?? false) ? serviceName!.trim() : 'your service'}.'
                    : 'Tell this one-time code to your service professional before starting.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.45,
                  color: Color(0xFF6B7280),
                ),
              ),
              const SizedBox(height: 20),

              // Rapido/Jugnoo-style boxed digit tiles
              Container(
                width: double.infinity,
                padding:
                const EdgeInsets.symmetric(vertical: 18, horizontal: 14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF9FAFB),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                ),
                child: Column(
                  children: [
                    const Text(
                      'SERVICE PIN / OTP',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 1.1,
                        color: Color(0xFF6B7280),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 10,
                      runSpacing: 10,
                      children: digits.map((digit) {
                        return Container(
                          width: 48,
                          height: 56,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: const Color(0xFFFF5E00).withOpacity(0.55),
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.04),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Text(
                            digit,
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF111827),
                              letterSpacing: 0,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),

              // Uber / Ola / Jugnoo style Agent + Vehicle + Rating Card
              if (hasAgentDetails) ...[
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.03),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      // Circular Agent Photo (matching reference image)
                      CircleAvatar(
                        radius: 26,
                        backgroundColor: const Color(0xFFF3F4F6),
                        backgroundImage: cleanPhoto.isNotEmpty
                            ? CachedNetworkImageProvider(cleanPhoto)
                            : null,
                        child: cleanPhoto.isEmpty
                            ? const Icon(
                          Icons.person_rounded,
                          color: Color(0xFF9CA3AF),
                          size: 28,
                        )
                            : null,
                      ),
                      const SizedBox(width: 13),

                      // Agent Name + Vehicle Type/Number + Rating & Reviews
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // 1. Agent Name (Muted clean top line like reference)
                            Text(
                              cleanName.isNotEmpty
                                  ? cleanName
                                  : 'Service Professional',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFF4B5563),
                              ),
                            ),

                            // 2. Bold Vehicle Type & License Plate ("Red Toyota Prius   ABC 1234")
                            if (cleanVehicleType.isNotEmpty ||
                                cleanVehicleNumber.isNotEmpty) ...[
                              const SizedBox(height: 3),
                              Row(
                                children: [
                                  if (cleanVehicleType.isNotEmpty)
                                    Flexible(
                                      child: Text(
                                        cleanVehicleType,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 15.5,
                                          fontWeight: FontWeight.w500,
                                          color: Color(0xFF1F2937),
                                          letterSpacing: -0.2,
                                        ),
                                      ),
                                    ),
                                  if (cleanVehicleType.isNotEmpty &&
                                      cleanVehicleNumber.isNotEmpty)
                                    const SizedBox(width: 10),
                                  if (cleanVehicleNumber.isNotEmpty)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF3F4F6),
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(
                                          color: const Color(0xFFD1D5DB),
                                        ),
                                      ),
                                      child: Text(
                                        cleanVehicleNumber,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                          color: Color(0xFF111827),
                                          letterSpacing: 0.6,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],

                            // 3. Rating & Review Count (matching BookingDetailsPage)
                            if (rating != null && rating! > 0) ...[
                              const SizedBox(height: 5),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.star_rounded,
                                    color: Color(0xFFFFA000),
                                    size: 16,
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    rating!.toStringAsFixed(1),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.black87,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  if (totalReviews != null) ...[
                                    const SizedBox(width: 4),
                                    Text(
                                      '($totalReviews ${totalReviews == 1 ? 'Review' : 'Reviews'})',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Colors.black54,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 14),

              // Safety hint row
              Container(
                width: double.infinity,
                padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F4F6),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 18,
                      color: Color(0xFF4B5563),
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Only share this OTP once the professional is at your location.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF4B5563),
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Primary & secondary actions
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF111827),
                          side: const BorderSide(color: Color(0xFFD1D5DB)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30),
                          ),
                        ),
                        onPressed: cleanOtp.isEmpty
                            ? null
                            : () => _copyOtp(context, cleanOtp),
                        icon: const Icon(Icons.copy_rounded, size: 18),
                        label: const Text(
                          'Copy OTP',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFF5500),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30),
                          ),
                        ),
                        onPressed: () => Navigator.pop(context),
                        child: const Text(
                          'Done',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}