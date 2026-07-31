import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_wash/providers/support_ticket_provider.dart';
import 'package:the_wash/features/support/screens/ticket_details/ticket_details_screen.dart';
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
            responseTime: "Within 30 minutes",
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
    final state =
    ref.watch(supportTicketControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Raise Support Ticket",
        ),
        centerTitle: true,
      ),
      body: Stack(
        children: [

          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: CreateTicketForm(
                controller: _controller,
              ),
            ),
          ),

          if (state.isLoading)
            Container(
              color: Colors.black26,
              child: const Center(
                child: Card(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [

                        CircularProgressIndicator(),

                        SizedBox(height: 20),

                        Text(
                          "Submitting Ticket...",
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),

      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: SubmitTicketButton(
            loading: state.isLoading,
            onPressed: _submitTicket,
          ),
        ),
      ),
    );
  }
}
