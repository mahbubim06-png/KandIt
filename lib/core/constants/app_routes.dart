/// Application route paths used by GoRouter and navigation callers.
abstract final class AppRoutes {
  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String signup = '/signup';
  static const String forgotPassword = '/forgot-password';
  static const String home = '/home';
  static const String search = '/search';
  static const String report = '/report';
  static const String matches = '/matches';
  static const String profile = '/profile';
  static const String editProfile = '/edit-profile';
  static const String notifications = '/notifications';
  static const String nearbyItems = '/nearby';
  static const String locationPicker = '/pick-location';
  static const String assistant = '/assistant';
  static const String myReports = '/my-reports';
  static const String helpFeedback = '/help-feedback';
  static const String terms = '/terms';
  static const String privacy = '/privacy';
  static const String itemDetails = '/items/:id';

  /// Concrete path for an item detail screen.
  static String itemDetailsPath(String id) => '/items/$id';
}
