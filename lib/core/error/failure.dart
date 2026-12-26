/// App-wide failure types.
///
/// Pure Dart on purpose: the domain layer imports this file, so it must not
/// depend on Flutter, Firebase or any other package.
///
/// Flow: a datasource throws whatever Firebase throws, the repository
/// implementation (data layer) converts it with `mapToFailure`, use cases and
/// Riverpod notifiers let the [Failure] propagate, and the UI shows [message].
sealed class Failure implements Exception {
  const Failure(this.message, {this.cause});

  /// Short, user-friendly text that can be shown directly in the UI.
  final String message;

  /// The original error, kept for logging and debugging only.
  final Object? cause;

  @override
  String toString() => '$runtimeType: $message';
}

/// Sign-in, sign-up and account problems (wrong password, email in use, ...).
final class AuthFailure extends Failure {
  const AuthFailure(super.message, {super.cause});
}

/// Interactive sign-in (such as Google Sign-In) was cancelled by the user.
final class AuthCancelledFailure extends Failure {
  const AuthCancelledFailure(super.message, {super.cause});
}

/// No connection, timeouts, or the backend being unreachable.
final class NetworkFailure extends Failure {
  const NetworkFailure(super.message, {super.cause});
}

/// The signed-in user is not allowed to do this (Firestore / Storage rules).
final class PermissionFailure extends Failure {
  const PermissionFailure(super.message, {super.cause});
}

/// A document or file that was expected to exist does not.
final class NotFoundFailure extends Failure {
  const NotFoundFailure(super.message, {super.cause});
}

/// Invalid input or a conflicting state (for example, a duplicate claim).
final class ValidationFailure extends Failure {
  const ValidationFailure(super.message, {super.cause});
}

/// Anything that does not fit the categories above.
final class UnknownFailure extends Failure {
  const UnknownFailure(super.message, {super.cause});
}