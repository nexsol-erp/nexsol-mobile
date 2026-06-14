/// Typed errors for the TradeLink app.
sealed class AppError {
  const AppError(this.message);
  final String message;
}

/// Network / connectivity error
class NetworkError extends AppError {
  const NetworkError(
      [super.message = 'No internet connection. Please check your network.']);
}

/// Server returned a non-2xx response
class ServerError extends AppError {
  const ServerError({required this.statusCode, required String message})
      : super(message);
  final int statusCode;
}

/// JWT expired or not present — user must log in again
class UnauthorizedError extends AppError {
  const UnauthorizedError(
      [super.message = 'Your session has expired. Please log in again.']);
}

/// Server returned success:false with a message
class ApiError extends AppError {
  const ApiError(super.message);
}

/// Timeout waiting for server response
class TimeoutError extends AppError {
  const TimeoutError([super.message = 'Request timed out. Please try again.']);
}

/// Catch-all for unknown errors
class UnknownError extends AppError {
  const UnknownError([super.message = 'An unexpected error occurred.']);
}
