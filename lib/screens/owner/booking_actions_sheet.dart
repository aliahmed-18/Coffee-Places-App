import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/booking.dart';
import '../../providers/booking_provider.dart';
import '../../routes.dart';
import '../../theme/app_theme.dart';
import '../../widgets/booking_widgets.dart';
import '../../widgets/common.dart';
import '../../widgets/photo_widgets.dart';

/// Barista actions on a booking: advance status (with proof photo),
/// reschedule, cancel.
Future<void> showBookingActions(BuildContext context, Booking booking) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (_) => _BookingActions(bookingId: booking.id),
  );
}

class _BookingActions extends StatelessWidget {
  final String bookingId;
  const _BookingActions({required this.bookingId});

  Future<void> _advance(BuildContext context, Booking b) async {
    final bp = context.read<BookingProvider>();
    final next = BookingProvider.nextStatus(b.status);
    if (next == null) return;
    if (next == BookingStatus.completed) {
      // Ask for a proof photo of the completed session
      final choice = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Complete session'),
          content: const Text(
              'Attach a proof photo (e.g. the served table or receipt). This completes the booking and adds to the session counter.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, 'skip'), child: const Text('Skip photo')),
            FilledButton.icon(
              onPressed: () => Navigator.pop(ctx, 'photo'),
              icon: const Icon(Icons.add_a_photo_rounded, size: 18),
              label: const Text('Add photo'),
            ),
          ],
        ),
      );
      if (choice == null || !context.mounted) return;
      final photo = choice == 'photo' ? await pickPhoto(context) : null;
      if (choice == 'photo' && photo == null) return;
      await bp.advanceStatus(b, proofPhoto: photo);
      if (context.mounted) showSnack(context, 'Session completed · counter updated');
    } else {
      await bp.advanceStatus(b);
      if (context.mounted) showSnack(context, 'Status → $next');
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = context.watch<BookingProvider>().byId(bookingId);
    if (b == null) return const SizedBox(height: 120);
    final next = BookingProvider.nextStatus(b.status);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Text('Booking', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
          const SizedBox(height: 12),
          BookingCard(booking: b, showCustomer: true),
          const SizedBox(height: 16),
          if (next != null && b.status != BookingStatus.cancelled)
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: BookingStatus.color(next)),
              onPressed: () => _advance(context, b),
              icon: Icon(BookingStatus.icon(next)),
              label: Text(next == BookingStatus.inProgress ? 'Check in · Start session' : 'Mark as completed'),
            ),
          if (b.status == BookingStatus.completed && b.proofPhoto == null)
            OutlinedButton.icon(
              onPressed: () async {
                final p = await pickPhoto(context);
                if (p != null && context.mounted) await context.read<BookingProvider>().setProofPhoto(b, p);
              },
              icon: const Icon(Icons.add_a_photo_rounded),
              label: const Text('Attach proof photo'),
            ),
          if (b.status == BookingStatus.scheduled) ...[
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    Navigator.of(context).pushNamed(AppRoutes.bookingForm,
                        arguments: BookingArgs(b.cafeId, rescheduleBookingId: b.id));
                  },
                  icon: const Icon(Icons.edit_calendar_rounded),
                  label: const Text('Reschedule'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(foregroundColor: AppColors.berry),
                  onPressed: () async {
                    final ok = await confirmDialog(context,
                        title: 'Cancel booking?',
                        message: 'The table for ${b.customerName} will be released.',
                        confirm: 'Cancel booking',
                        danger: true);
                    if (ok && context.mounted) {
                      await context.read<BookingProvider>().cancel(b);
                      if (context.mounted) showSnack(context, 'Booking cancelled');
                    }
                  },
                  icon: const Icon(Icons.close_rounded),
                  label: const Text('Cancel'),
                ),
              ),
            ]),
          ],
          if (b.status == BookingStatus.cancelled)
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(foregroundColor: AppColors.berry),
              onPressed: () async {
                Navigator.pop(context);
                await context.read<BookingProvider>().delete(b);
              },
              icon: const Icon(Icons.delete_outline_rounded),
              label: const Text('Remove from calendar'),
            ),
        ]),
      ),
    );
  }
}
