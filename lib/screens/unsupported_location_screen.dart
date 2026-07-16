import 'package:flutter/material.dart';
import 'package:the_wash/screens/map_address_picker.dart';

class UnsupportedLocationScreen extends StatelessWidget {
  final VoidCallback onRetry;

  const UnsupportedLocationScreen({
    super.key,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB), // Modern off-white background
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(),

              // Modernized Icon Container
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF3E0), // Soft orange tint
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.location_off_rounded,
                  size: 64,
                  color: Color(0xFFFF5E00),
                ),
              ),
              const SizedBox(height: 32),

              // Headline
              const Text(
                "Service Not Available",
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1A1A),
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 12),

              // Subtitle
              const Text(
                "We aren't operating in your area just yet. Try selecting a different location on the map.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  color: Color(0xFF666666),
                  height: 1.5,
                ),
              ),

              const Spacer(),

              // Primary Action: Select Location (Gradient)
              Container(
                width: double.infinity,
                height: 54,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFFFF8A00),
                      Color(0xFFFF5E00),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  // Modern less-rounded geometry
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFFF5E00).withOpacity(0.2),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const MapAddressPicker(),
                      ),
                    );
                  },
                  icon: const Icon(
                      Icons.map_outlined, color: Colors.white, size: 20),
                  label: const Text(
                    "Select Location on Map",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    surfaceTintColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Secondary Action: Retry (Clean text button style)
              SizedBox(
                width: double.infinity,
                height: 54,
                child: TextButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(
                      Icons.refresh_rounded, color: Color(0xFFFF5E00),
                      size: 20),
                  label: const Text(
                    "Try Checking Location Again",
                    style: TextStyle(
                      color: Color(0xFFFF5E00),
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: TextButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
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