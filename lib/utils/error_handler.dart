import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../config/environment.dart';

class AppError {
  AppError({
    required this.code,
    required this.message,
    this.details,
    this.stackTrace,
  });

  final String code;
  final String message;
  final String? details;
  final StackTrace? stackTrace;

  @override
  String toString() {
    return 'AppError(code: $code, message: $message, details: $details)';
  }
}

class ErrorHandler {
  static AppError handleError(dynamic error, [StackTrace? stackTrace]) {
    if (Environment.enableDebugLogging) {
      print('Error: $error');
      print('StackTrace: $stackTrace');
    }

    if (error is AppError) {
      return error;
    }

    if (error is firebase_auth.FirebaseAuthException) {
      return _handleFirebaseAuthError(error);
    }

    if (error is FirebaseException) {
      return _handleFirebaseError(error);
    }

    if (error is FirebaseException && error.plugin == 'firebase_storage') {
      return _handleStorageError(error);
    }

    if (error is Exception) {
      return _handleGenericException(error);
    }

    return AppError(
      code: 'UNKNOWN_ERROR',
      message: 'An unknown error occurred',
      details: error.toString(),
      stackTrace: stackTrace,
    );
  }

  static AppError _handleFirebaseAuthError(firebase_auth.FirebaseAuthException error) {
    switch (error.code) {
      case 'weak-password':
        return AppError(
          code: 'WEAK_PASSWORD',
          message: 'The password provided is too weak. Please choose a stronger password.',
        );
      case 'email-already-in-use':
        return AppError(
          code: 'EMAIL_ALREADY_IN_USE',
          message: 'An account already exists for this email address.',
        );
      case 'user-not-found':
        return AppError(
          code: 'USER_NOT_FOUND',
          message: 'No user found with this email address.',
        );
      case 'wrong-password':
        return AppError(
          code: 'WRONG_PASSWORD',
          message: 'Incorrect password. Please try again.',
        );
      case 'invalid-email':
        return AppError(
          code: 'INVALID_EMAIL',
          message: 'The email address is not valid.',
        );
      case 'user-disabled':
        return AppError(
          code: 'USER_DISABLED',
          message: 'This account has been disabled.',
        );
      case 'too-many-requests':
        return AppError(
          code: 'TOO_MANY_REQUESTS',
          message: 'Too many failed attempts. Please try again later.',
        );
      case 'operation-not-allowed':
        return AppError(
          code: 'OPERATION_NOT_ALLOWED',
          message: 'This operation is not allowed.',
        );
      case 'network-request-failed':
        return AppError(
          code: 'NETWORK_ERROR',
          message: 'Network error. Please check your internet connection.',
        );
      default:
        return AppError(
          code: 'AUTH_ERROR',
          message: 'Authentication error: ${error.message}',
        );
    }
  }

  static AppError _handleFirebaseError(FirebaseException error) {
    switch (error.code) {
      case 'permission-denied':
        return AppError(
          code: 'PERMISSION_DENIED',
          message: 'You don\'t have permission to perform this action.',
        );
      case 'unavailable':
        return AppError(
          code: 'SERVICE_UNAVAILABLE',
          message: 'Service is temporarily unavailable. Please try again later.',
        );
      case 'deadline-exceeded':
        return AppError(
          code: 'TIMEOUT',
          message: 'Request timed out. Please try again.',
        );
      case 'resource-exhausted':
        return AppError(
          code: 'QUOTA_EXCEEDED',
          message: 'Quota exceeded. Please try again later.',
        );
      case 'unauthenticated':
        return AppError(
          code: 'UNAUTHENTICATED',
          message: 'Please log in to continue.',
        );
      case 'not-found':
        return AppError(
          code: 'NOT_FOUND',
          message: 'The requested resource was not found.',
        );
      case 'already-exists':
        return AppError(
          code: 'ALREADY_EXISTS',
          message: 'This resource already exists.',
        );
      case 'failed-precondition':
        return AppError(
          code: 'FAILED_PRECONDITION',
          message: 'Operation failed due to a precondition.',
        );
      case 'aborted':
        return AppError(
          code: 'ABORTED',
          message: 'Operation was aborted. Please try again.',
        );
      case 'out-of-range':
        return AppError(
          code: 'OUT_OF_RANGE',
          message: 'Value is out of range.',
        );
      case 'unimplemented':
        return AppError(
          code: 'UNIMPLEMENTED',
          message: 'This feature is not implemented yet.',
        );
      case 'internal':
        return AppError(
          code: 'INTERNAL_ERROR',
          message: 'Internal server error. Please try again later.',
        );
      case 'unavailable':
        return AppError(
          code: 'UNAVAILABLE',
          message: 'Service is unavailable. Please try again later.',
        );
      case 'data-loss':
        return AppError(
          code: 'DATA_LOSS',
          message: 'Data loss occurred. Please try again.',
        );
      default:
        return AppError(
          code: 'FIREBASE_ERROR',
          message: 'Firebase error: ${error.message}',
        );
    }
  }

  static AppError _handleStorageError(FirebaseException error) {
    switch (error.code) {
      case 'object-not-found':
        return AppError(
          code: 'FILE_NOT_FOUND',
          message: 'The requested file was not found.',
        );
      case 'bucket-not-found':
        return AppError(
          code: 'BUCKET_NOT_FOUND',
          message: 'Storage bucket not found.',
        );
      case 'project-not-found':
        return AppError(
          code: 'PROJECT_NOT_FOUND',
          message: 'Firebase project not found.',
        );
      case 'quota-exceeded':
        return AppError(
          code: 'QUOTA_EXCEEDED',
          message: 'Storage quota exceeded.',
        );
      case 'unauthenticated':
        return AppError(
          code: 'UNAUTHENTICATED',
          message: 'Please log in to upload files.',
        );
      case 'unauthorized':
        return AppError(
          code: 'UNAUTHORIZED',
          message: 'You don\'t have permission to upload files.',
        );
      case 'retry-limit-exceeded':
        return AppError(
          code: 'RETRY_LIMIT_EXCEEDED',
          message: 'Upload failed after multiple attempts.',
        );
      case 'invalid-checksum':
        return AppError(
          code: 'INVALID_CHECKSUM',
          message: 'File upload failed due to corruption.',
        );
      case 'cancelled':
        return AppError(
          code: 'CANCELLED',
          message: 'Upload was cancelled.',
        );
      case 'unknown':
        return AppError(
          code: 'UNKNOWN_STORAGE_ERROR',
          message: 'Unknown storage error occurred.',
        );
      default:
        return AppError(
          code: 'STORAGE_ERROR',
          message: 'Storage error: ${error.message}',
        );
    }
  }

  static AppError _handleGenericException(Exception error) {
    if (error.toString().contains('SocketException')) {
      return AppError(
        code: 'NETWORK_ERROR',
        message: 'Network error. Please check your internet connection.',
      );
    }

    if (error.toString().contains('TimeoutException')) {
      return AppError(
        code: 'TIMEOUT',
        message: 'Request timed out. Please try again.',
      );
    }

    if (error.toString().contains('FormatException')) {
      return AppError(
        code: 'FORMAT_ERROR',
        message: 'Invalid data format.',
      );
    }

    return AppError(
      code: 'GENERIC_ERROR',
      message: 'An error occurred: ${error.toString()}',
    );
  }

  static void showErrorSnackBar(BuildContext context, AppError error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error.message),
        backgroundColor: Theme.of(context).colorScheme.error,
        action: SnackBarAction(
          label: 'Dismiss',
          textColor: Colors.white,
          onPressed: () {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
          },
        ),
      ),
    );
  }

  static void showErrorDialog(BuildContext context, AppError error) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Error'),
        content: Text(error.message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  static String getErrorMessage(AppError error) {
    return error.message;
  }

  static String getErrorCode(AppError error) {
    return error.code;
  }

  static bool isNetworkError(AppError error) {
    return error.code == 'NETWORK_ERROR' || 
           error.code == 'TIMEOUT' ||
           error.code == 'SERVICE_UNAVAILABLE';
  }

  static bool isAuthError(AppError error) {
    return error.code.startsWith('AUTH_') || 
           error.code == 'UNAUTHENTICATED' ||
           error.code == 'UNAUTHORIZED';
  }

  static bool isRetryableError(AppError error) {
    return isNetworkError(error) || 
           error.code == 'TIMEOUT' ||
           error.code == 'SERVICE_UNAVAILABLE' ||
           error.code == 'INTERNAL_ERROR';
  }
}
