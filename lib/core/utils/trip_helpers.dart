import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:tripmate/core/theme/app_colors.dart';
import 'package:tripmate/models/trip_model.dart';

/// Centralized helpers for trip-related UI formatting.
///
/// Using one shared implementation keeps date formats, status strings,
/// colors, and icons consistent across all trip screens.
class TripHelpers {
  TripHelpers._();

  static final DateFormat _displayDateFormat = DateFormat('dd/MM/yyyy');

  /// Format a date as dd/MM/yyyy.
  static String formatDate(DateTime date) {
    return _displayDateFormat.format(date);
  }

  /// Human-readable trip status label.
  static String statusLabel(TripModel trip) {
    if (trip.isCompleted) return 'Completed';
    if (trip.isCancelled) return 'Cancelled';
    return 'Planned';
  }

  /// Color associated with a trip status.
  static Color statusColor(TripModel trip) {
    if (trip.isCompleted) return const Color(0xFF2E8B57);
    if (trip.isCancelled) return const Color(0xFFC62828);
    return AppColors.primary;
  }

  /// Icon associated with a trip status.
  static IconData statusIcon(TripModel trip) {
    if (trip.isCompleted) return Icons.check_circle_outline;
    if (trip.isCancelled) return Icons.cancel_outlined;
    return Icons.event_note_outlined;
  }

  /// Format departure hour/minute as HH:mm.
  static String formatDepartureTime(int hour, int minute) {
    return '${hour.toString().padLeft(2, '0')}:'
        '${minute.toString().padLeft(2, '0')}';
  }
}
