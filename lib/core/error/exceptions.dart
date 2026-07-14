/// Custom exceptions for the application
///
/// These exceptions provide better error context and debugging information
/// compared to generic Dart exceptions.
library;

/// Exception thrown when a server request fails
///
/// Includes HTTP status code and optional error details for debugging.
class ServerException implements Exception {
  const ServerException({required this.message, this.statusCode, this.details});

  final String message;
  final int? statusCode;
  final String? details;

  @override
  String toString() {
    final buffer = StringBuffer('ServerException: $message');
    if (statusCode != null) {
      buffer.write(' (Status: $statusCode)');
    }
    if (details != null && details!.isNotEmpty) {
      buffer.write(' - $details');
    }
    return buffer.toString();
  }
}

/// Exception thrown when local cache operations fail
///
/// Includes Hive storage errors, file system errors, etc.
class CacheException implements Exception {
  const CacheException({required this.message, this.details});

  final String message;
  final String? details;

  @override
  String toString() {
    final buffer = StringBuffer('CacheException: $message');
    if (details != null && details!.isNotEmpty) {
      buffer.write(' - $details');
    }
    return buffer.toString();
  }
}

/// Exception thrown when data parsing or validation fails
///
/// Used for JSON parsing errors, data format issues, etc.
class DataException implements Exception {
  const DataException({required this.message, this.details});

  final String message;
  final String? details;

  @override
  String toString() {
    final buffer = StringBuffer('DataException: $message');
    if (details != null && details!.isNotEmpty) {
      buffer.write(' - $details');
    }
    return buffer.toString();
  }
}
