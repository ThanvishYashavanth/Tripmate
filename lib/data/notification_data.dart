class NotificationData {
  NotificationData._();

  // Customer trip reminders.

  static const String tripUpcomingTitle = 'Your trip is coming up!';

  static String tripUpcomingMessage(String tripTitle) {
    return 'Your trip "$tripTitle" is just 3 days away. '
        'Review your itinerary and get ready!';
  }

  static const String departureReminderTitle = 'Time to get ready!';

  static String departureReminderMessage(String tripTitle) {
    return 'Your trip "$tripTitle" starts in 30 minutes. '
        'Get ready for your journey!';
  }

  static const String tripStartingTitle = 'Your trip starts today!';

  static String tripStartingMessage(String tripTitle) {
    return 'Your trip "$tripTitle" begins now. Have a great journey!';
  }

  static const String tripCompletedTitle = 'Trip completed!';

  static String tripCompletedMessage(String tripTitle) {
    return 'Your trip "$tripTitle" has ended. '
        'Review your expenses and look back at your journey!';
  }

  // Vendor application notifications.

  static const String vendorApprovedTitle = 'Vendor Application Approved';

  static const String vendorApprovedMessage =
      'Your vendor application has been approved. '
      'You can now access your vendor dashboard.';

  static const String vendorRejectedTitle = 'Vendor Application Not Approved';

  static const String vendorRejectedMessage =
      'Your vendor application was not approved. '
      'Please review your application details.';
}
