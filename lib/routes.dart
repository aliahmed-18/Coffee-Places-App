import 'package:flutter/material.dart';

import 'screens/auth/login_screen.dart';
import 'screens/auth/signup_screen.dart';
import 'screens/auth/splash_screen.dart';
import 'screens/customer/compare_screen.dart';
import 'screens/customer/customer_shell.dart';
import 'screens/customer/edit_profile_screen.dart';
import 'screens/customer/saved_lists_screen.dart';
import 'screens/owner/availability_screen.dart';
import 'screens/owner/edit_branch_screen.dart';
import 'screens/owner/owner_reviews_screen.dart';
import 'screens/owner/owner_shell.dart';
import 'screens/shared/booking_form_screen.dart';
import 'screens/shared/cafe_details_screen.dart';
import 'screens/shared/write_review_screen.dart';

/// Arguments for the booking form (new booking or reschedule).
class BookingArgs {
  final String cafeId;
  final String? rescheduleBookingId;
  const BookingArgs(this.cafeId, {this.rescheduleBookingId});
}

/// All named routes of the app (Slide 05 – Navigation with named routes
/// and onGenerateRoute to pass arguments).
class AppRoutes {
  static const splash = '/';
  static const login = '/login';
  static const signup = '/signup';
  static const customerHome = '/customer';
  static const ownerHome = '/owner';
  static const cafeDetails = '/cafe';
  static const compare = '/compare';
  static const savedLists = '/saved-lists';
  static const bookingForm = '/book';
  static const writeReview = '/review';
  static const editProfile = '/edit-profile';
  static const editBranch = '/edit-branch';
  static const availability = '/availability';
  static const ownerReviews = '/owner-reviews';

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    final args = settings.arguments;
    switch (settings.name) {
      case splash:
        return _fade(const SplashScreen(), settings);
      case login:
        return _fade(const LoginScreen(), settings);
      case signup:
        return _slide(const SignupScreen(), settings);
      case customerHome:
        return _fade(const CustomerShell(), settings);
      case ownerHome:
        return _fade(const OwnerShell(), settings);
      case cafeDetails:
        return _slide(CafeDetailsScreen(cafeId: args as String), settings);
      case compare:
        return _slide(const CompareScreen(), settings);
      case savedLists:
        return _slide(const SavedListsScreen(), settings);
      case bookingForm:
        return _slide(BookingFormScreen(args: args as BookingArgs), settings);
      case writeReview:
        return _slide(WriteReviewScreen(cafeId: args as String), settings);
      case editProfile:
        return _slide(const EditProfileScreen(), settings);
      case editBranch:
        return _slide(const EditBranchScreen(), settings);
      case availability:
        return _slide(const AvailabilityScreen(), settings);
      case ownerReviews:
        return _slide(const OwnerReviewsScreen(), settings);
      default:
        return _fade(const SplashScreen(), settings);
    }
  }

  /// Custom page transition: fade (PageRouteBuilder – Slide 12).
  static Route _fade(Widget page, RouteSettings s) => PageRouteBuilder(
        settings: s,
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, _, _) => page,
        transitionsBuilder: (_, a, _, child) =>
            FadeTransition(opacity: CurvedAnimation(parent: a, curve: Curves.easeOut), child: child),
      );

  /// Custom page transition: slide up + fade.
  static Route _slide(Widget page, RouteSettings s) => PageRouteBuilder(
        settings: s,
        transitionDuration: const Duration(milliseconds: 380),
        reverseTransitionDuration: const Duration(milliseconds: 300),
        pageBuilder: (_, _, _) => page,
        transitionsBuilder: (_, a, _, child) {
          final curved = CurvedAnimation(parent: a, curve: Curves.easeOutCubic);
          return SlideTransition(
            position: Tween(begin: const Offset(0, 0.06), end: Offset.zero).animate(curved),
            child: FadeTransition(opacity: curved, child: child),
          );
        },
      );
}
