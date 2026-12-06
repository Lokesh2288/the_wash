import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_wash/providers/support_ticket_provider.dart';
import 'package:the_wash/features/support/screens/ticket_details/ticket_details_screen.dart';
import '../../theme/support_theme.dart';
import '../../widgets/ticket_success_dialog.dart';
import 'submit_ticket_button.dart';
import 'create_ticket_controller.dart';
import 'create_ticket_form.dart';

class CreateTicketScreen extends ConsumerStatefulWidget {
  const CreateTicketScreen({
    super.key,
    this.bookingId,
    this.bookingNumber,
  });

  final String? bookingId;
  final String? bookingNumber;

  @override
  ConsumerState<CreateTicketScreen> createState() =>
      _CreateTicketScreenState();
}

class _CreateTicketScreenState extends ConsumerState<CreateTicketScreen> {
  late final CreateTicketController _controller;

  @override
  void initState() {
    super.initState();

    _controller = CreateTicketController(
      ref: ref,
      bookingId: widget.bookingId,
      bookingNumber: widget.bookingNumber,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submitTicket() async {
    FocusScope.of(context).unfocus();

    if (!_controller.validate(context)) return;

    final result = await _controller.submitTicket(context);

    if (!mounted || result == null) return;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          TicketSuccessDialog(
            ticketId: result.ticketId,
            ticketNumber: result.ticketNumber,
            responseTime: 'Within 30 minutes',
            onViewTickets: () {
              Navigator.pop(context);

              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      TicketDetailsScreen(
                        ticketId: result.ticketId,
                      ),
                ),
              );
            },
            onGoHome: () {
              Navigator.pop(context);

              Navigator.popUntil(
                context,
                    (route) => route.isFirst,
              );
            },
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(supportTicketControllerProvider);

    return Scaffold(
      backgroundColor: SupportColors.background,
      appBar: AppBar(
        backgroundColor: SupportColors.card,
        foregroundColor: SupportColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        title: const Text(
          'Raise Support Ticket',
          style: SupportTextStyles.heading,
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            height: 1,
            color: SupportColors.divider,
          ),
        ),
      ),
      body: Stack(
        children: [
          SafeArea(
            child: SingleChildScrollView(
              keyboardDismissBehavior:
              ScrollViewKeyboardDismissBehavior.onDrag,
              padding: SupportSpacing.page,
              child: CreateTicketForm(
                controller: _controller,
              ),
            ),
          ),
          if (state.isLoading)
            Positioned.fill(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 3, sigmaY: 3),
                child: Container(
                  color: Colors.black.withOpacity(0.28),
                  child: Center(
                    child: Container(
                      margin: const EdgeInsets.symmetric(
                        horizontal: SupportSpacing.lg,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: SupportSpacing.lg,
                        vertical: SupportSpacing.lg,
                      ),
                      decoration: BoxDecoration(
                        color: SupportColors.card,
                        borderRadius: SupportRadius.lg,
                        border: Border.all(
                          color: SupportColors.divider,
                        ),
                        boxShadow: SupportShadows.card,
                      ),
                      child: const Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(
                            color: SupportColors.primary,
                          ),
                          SizedBox(height: SupportSpacing.md),
                          Text(
                            'Submitting Ticket...',
                            style: SupportTextStyles.subtitle,
                          ),
                          SizedBox(height: SupportSpacing.xs),
                          Text(
                            'Please wait while we log your request.',
                            style: SupportTextStyles.caption,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: SupportColors.card,
          border: const Border(
            top: BorderSide(
              color: SupportColors.divider,
              width: 1,
            ),
          ),
          boxShadow: SupportShadows.card,
        ),
        child: SafeArea(
          child: Padding(
            padding: SupportSpacing.page,
            child: SubmitTicketButton(
              loading: state.isLoading,
              onPressed: _submitTicket,
            ),
          ),
        ),
      ),
    );
  }
}