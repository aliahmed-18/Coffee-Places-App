import 'package:flutter/material.dart';

import '../models/booking.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'common.dart';
import 'photo_widgets.dart';

/// Visual Scheduled → In Progress → Completed tracker.
class StatusStepper extends StatelessWidget {
  final String status;
  const StatusStepper({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    if (status == BookingStatus.cancelled) {
      return const Pill('Cancelled', icon: Icons.cancel_rounded, color: AppColors.berry);
    }
    final current = BookingStatus.flow.indexOf(status);
    return Row(children: [
      for (var i = 0; i < BookingStatus.flow.length; i++) ...[
        if (i > 0)
          Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 400),
              height: 3,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                color: i <= current ? BookingStatus.color(BookingStatus.flow[i]) : AppColors.divider,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
        Column(mainAxisSize: MainAxisSize.min, children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 400),
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: i <= current ? BookingStatus.color(BookingStatus.flow[i]) : Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: i <= current ? Colors.transparent : AppColors.divider, width: 2),
            ),
            child: Icon(BookingStatus.icon(BookingStatus.flow[i]),
                size: 15, color: i <= current ? Colors.white : AppColors.textMuted),
          ),
          const SizedBox(height: 4),
          Text(BookingStatus.flow[i],
              style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: i == current ? FontWeight.w900 : FontWeight.w600,
                  color: i <= current ? AppColors.textDark : AppColors.textMuted)),
        ]),
      ],
    ]);
  }
}

/// Booking summary card used by customers and baristas.
class BookingCard extends StatelessWidget {
  final Booking booking;
  final bool showCustomer;
  final List<Widget> actions;
  final VoidCallback? onTap;
  const BookingCard({
    super.key,
    required this.booking,
    this.showCustomer = false,
    this.actions = const [],
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final b = booking;
    final color = BookingStatus.color(b.status);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Container(width: 5, color: color),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(
                      child: Text(showCustomer ? b.customerName : b.cafeName,
                          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                    ),
                    Pill(b.status, icon: BookingStatus.icon(b.status), color: color),
                  ]),
                  const SizedBox(height: 6),
                  Wrap(spacing: 14, runSpacing: 4, children: [
                    _info(Icons.event_rounded, Fmt.weekdayDate(b.date)),
                    _info(Icons.schedule_rounded, Fmt.hoursRange(b.startHour, b.endHour)),
                    _info(Icons.group_rounded, '${b.partySize} guests'),
                    if (b.isRecurring) _info(Icons.repeat_rounded, 'Weekly'),
                    if (b.rescheduleCount > 0) _info(Icons.update_rounded, 'Rescheduled ×${b.rescheduleCount}'),
                    if (b.createdBy == 'owner') _info(Icons.storefront_rounded, 'Added by barista'),
                  ]),
                  if (b.note.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text('“${b.note}”', style: const TextStyle(color: AppColors.textMuted, fontStyle: FontStyle.italic)),
                  ],
                  if (b.status != BookingStatus.cancelled) ...[
                    const SizedBox(height: 12),
                    StatusStepper(status: b.status),
                  ],
                  if (b.proofPhoto != null) ...[
                    const SizedBox(height: 10),
                    GestureDetector(
                      onTap: () => openPhoto(context, b.proofPhoto!, 'proof-${b.id}'),
                      child: Row(children: [
                        Hero(
                          tag: 'proof-${b.id}',
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.memory(b.proofPhoto!, width: 48, height: 48, fit: BoxFit.cover),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text('Proof photo', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.mint)),
                      ]),
                    ),
                  ],
                  if (actions.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Wrap(alignment: WrapAlignment.end, spacing: 4, children: actions),
                  ],
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _info(IconData i, String t) => Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(i, size: 15, color: AppColors.mocha),
        const SizedBox(width: 4),
        Text(t, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
      ]);
}
