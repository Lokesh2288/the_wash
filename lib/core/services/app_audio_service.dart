import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

class AppAudioService {
  AppAudioService._();

  static final AppAudioService instance = AppAudioService._();

  final AudioPlayer _player = AudioPlayer();

  bool _isDisposed = false;

  Future<void> _play(String asset, {double volume = 0.75}) async {
    if (_isDisposed) return;

    try {
      await _player.stop();
      await _player.setVolume(volume);

      await _player.play(
        AssetSource('sounds/$asset'),
      );
    } catch (e) {
      debugPrint('App audio playback error: $e');
    }
  }

  // Booking successfully placed.
  Future<void> playBookingSuccess() async {
    await _play('booking_success.wav');
  }

  // Payment successfully completed.
  Future<void> playPaymentSuccess() async {
    await _play('payment_success.wav');
  }

  // Refund successfully processed.
  Future<void> playRefundSuccess() async {
    await _play('refund_success.wav');
  }

  Future<void> stop() async {
    if (_isDisposed) return;

    try {
      await _player.stop();
    } catch (e) {
      debugPrint('Audio stop error: $e');
    }
  }

  Future<void> dispose() async {
    if (_isDisposed) return;

    _isDisposed = true;
    await _player.dispose();
  }
}