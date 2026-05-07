import 'package:flutter/material.dart';

// App branding strings
class AppBranding {
  static const String appName = 'Campus Connect';
  static const String subtitle = 'Your private student network';
  static const String collegeName = 'MKSSS’s Cummins College of Engineering for Women';
  static const String domain = '@cumminscollege.in';
}

// App Colors
class AppColors {
  static const primary = Color(0xFFFF8A65); // Refined Orange
  static const accent = Color(0xFFFFA726); // Soft Amber
  static const background = Color(0xFF0A0A0A); // Deep Black
  static const surface = Color(0xFF161618); // Modern Dark Grey
  static const card = Color(0xFF1E1E20); // Slightly lighter card
  static const error = Color(0xFFE57373);
  static const success = Color(0xFF81C784);
  
  static const textPrimary = Colors.white;
  static const textSecondary = Colors.white60;
  static const border = Colors.white10;

  static Color accessibleForeground(Color background) {
    return Colors.white;
  }
}

// Post Categories
class PostCategory {
  static const notes = 'Notes';
  static const jobs = 'Jobs';
  static const events = 'Events';
  static const lostFound = 'Lost & Found';
  static const announcements = 'Announcements';
  static const help = 'Help';

  static const List<String> all = [
    announcements,
    notes,
    jobs,
    events,
    lostFound,
    help,
  ];

  static IconData getIcon(String category) {
    switch (category) {
      case notes:
        return Icons.book_rounded;
      case jobs:
        return Icons.work_rounded;
      case events:
        return Icons.event_rounded;
      case lostFound:
        return Icons.search_rounded;
      case announcements:
        return Icons.campaign_rounded;
      case help:
        return Icons.help_outline_rounded;
      default:
        return Icons.article_rounded;
    }
  }

  static Color getColor(String category) {
    switch (category) {
      case notes:
        return const Color(0xFF64B5F6);
      case jobs:
        return const Color(0xFF81C784);
      case events:
        return const Color(0xFFBA68C8);
      case lostFound:
        return const Color(0xFFE57373);
      case announcements:
        return const Color(0xFFFFB74D);
      case help:
        return const Color(0xFF90A4AE);
      default:
        return AppColors.primary;
    }
  }
}

// Text Styles
class AppTextStyles {
  // Styles will be provided by Theme.of(context).textTheme
}

// Spacing
class AppSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 16.0;
  static const lg = 24.0;
  static const xl = 32.0;
}
