/// A generic Result type for handling success and error states
/// This provides a type-safe way to handle operations that can fail
sealed class Result<T> {
  const Result();

  /// Create a successful result
  factory Result.success(T data) = Success<T>;

  /// Create an error result
  factory Result.error(String message, [Object? error, StackTrace? stackTrace]) = Error<T>;

  /// Check if the result is successful
  bool get isSuccess => this is Success<T>;

  /// Check if the result is an error
  bool get isError => this is Error<T>;

  /// Get the data if successful, null otherwise
  T? get data => isSuccess ? (this as Success<T>).data : null;

  /// Get the error message if error, null otherwise
  String? get errorMessage => isError ? (this as Error<T>).message : null;

  /// Get the error object if error, null otherwise
  Object? get error => isError ? (this as Error<T>).error : null;

  /// Get the stack trace if error, null otherwise
  StackTrace? get stackTrace => isError ? (this as Error<T>).stackTrace : null;

  /// Transform the data if successful
  Result<R> map<R>(R Function(T) transform) {
    return switch (this) {
      Success<T>(data: final data) => Result.success(transform(data)),
      Error<T>() => Result.error(
          (this as Error<T>).message,
          (this as Error<T>).error,
          (this as Error<T>).stackTrace,
        ),
    };
  }

  /// Transform the data if successful, or return a default value
  R mapOr<R>(R defaultValue, R Function(T) transform) {
    return switch (this) {
      Success<T>(data: final data) => transform(data),
      Error<T>() => defaultValue,
    };
  }

  /// Transform the data if successful, or return a computed default value
  R mapOrElse<R>(R Function() defaultValue, R Function(T) transform) {
    return switch (this) {
      Success<T>(data: final data) => transform(data),
      Error<T>() => defaultValue(),
    };
  }

  /// Chain another operation if successful
  Result<R> andThen<R>(Result<R> Function(T) transform) {
    return switch (this) {
      Success<T>(data: final data) => transform(data),
      Error<T>() => Result.error(
          (this as Error<T>).message,
          (this as Error<T>).error,
          (this as Error<T>).stackTrace,
        ),
    };
  }

  /// Execute a function if the result is successful
  Result<T> onSuccess(void Function(T) callback) {
    if (isSuccess) {
      callback((this as Success<T>).data);
    }
    return this;
  }

  /// Execute a function if the result is an error
  Result<T> onError(void Function(String, Object?, StackTrace?) callback) {
    if (isError) {
      final error = this as Error<T>;
      callback(error.message, error.error, error.stackTrace);
    }
    return this;
  }

  /// Unwrap the data, throwing an exception if it's an error
  T unwrap() {
    return switch (this) {
      Success<T>(data: final data) => data,
      Error<T>(message: final message) => throw Exception('Unwrapped error: $message'),
    };
  }

  /// Unwrap the data or return a default value
  T unwrapOr(T defaultValue) {
    return switch (this) {
      Success<T>(data: final data) => data,
      Error<T>() => defaultValue,
    };
  }

  /// Unwrap the data or return a computed default value
  T unwrapOrElse(T Function() defaultValue) {
    return switch (this) {
      Success<T>(data: final data) => data,
      Error<T>() => defaultValue(),
    };
  }

  @override
  String toString() {
    return switch (this) {
      Success<T>(data: final data) => 'Success($data)',
      Error<T>(message: final message) => 'Error($message)',
    };
  }

  @override
  bool operator ==(Object other) {
    return switch (this) {
      Success<T>(data: final data) => other is Success<T> && other.data == data,
      Error<T>(message: final message) => other is Error<T> && other.message == message,
    };
  }

  @override
  int get hashCode {
    return switch (this) {
      Success<T>(data: final data) => data.hashCode,
      Error<T>(message: final message) => message.hashCode,
    };
  }
}

/// A successful result containing data
final class Success<T> extends Result<T> {

  const Success(this.data);
  @override
  final T data;

  @override
  String toString() => 'Success($data)';

  @override
  bool operator ==(Object other) => other is Success<T> && other.data == data;

  @override
  int get hashCode => data.hashCode;
}

/// An error result containing an error message and optional error object
final class Error<T> extends Result<T> {

  const Error(this.message, [this.error, this.stackTrace]);
  final String message;
  @override
  final Object? error;
  @override
  final StackTrace? stackTrace;

  @override
  String toString() => 'Error($message)';

  @override
  bool operator ==(Object other) => 
      other is Error<T> && 
      other.message == message && 
      other.error == error;

  @override
  int get hashCode => Object.hash(message, error);
}

/// Extension methods for Future<Result<T>>
extension FutureResultExtension<T> on Future<Result<T>> {
  /// Transform the result when the future completes
  Future<Result<R>> map<R>(R Function(T) transform) async {
    final result = await this;
    return result.map(transform);
  }

  /// Transform the result when the future completes, or return a default value
  Future<R> mapOr<R>(R defaultValue, R Function(T) transform) async {
    final result = await this;
    return result.mapOr(defaultValue, transform);
  }

  /// Transform the result when the future completes, or return a computed default value
  Future<R> mapOrElse<R>(R Function() defaultValue, R Function(T) transform) async {
    final result = await this;
    return result.mapOrElse(defaultValue, transform);
  }

  /// Chain another operation when the future completes
  Future<Result<R>> andThen<R>(Result<R> Function(T) transform) async {
    final result = await this;
    return result.andThen(transform);
  }

  /// Execute a function when the future completes successfully
  Future<Result<T>> onSuccess(void Function(T) callback) async {
    final result = await this;
    return result.onSuccess(callback);
  }

  /// Execute a function when the future completes with an error
  Future<Result<T>> onError(void Function(String, Object?, StackTrace?) callback) async {
    final result = await this;
    return result.onError(callback);
  }
}
