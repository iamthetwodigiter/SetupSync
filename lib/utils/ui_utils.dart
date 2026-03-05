import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';

class UIUtils {
  static String formatError(dynamic error) {
    if (error is PlatformException) {
      if (error.code == 'ACTIVITY_NOT_FOUND') {
        return 'The required application or action could not be started. Please ensure the app is installed.';
      }
      return error.message ?? 'A system error occurred.';
    }

    if (error is DioException) {
      switch (error.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.receiveTimeout:
          return 'The connection timed out. Please check your internet and try again.';
        case DioExceptionType.badResponse:
          if (error.response?.statusCode == 404) {
             return 'The requested resource was not found on the server.';
          }
          if (error.response?.statusCode == 403) {
             return 'Access denied. You might have hit a rate limit (especially for GitHub).';
          }
          return 'Server responded with an error. Status: ${error.response?.statusCode}';
        case DioExceptionType.connectionError:
          return 'Could not connect to the server. Verification of records failed.';
        default:
          return 'A network error occurred while reaching out to download sources.';
      }
    }

    if (error is FileSystemException) {
      if (error.osError?.errorCode == 9) {
        return 'Access denied to the storage. Please ensure SetupSync has full file access permissions.';
      }
      if (error.osError?.errorCode == 28) {
        return 'Storage is full. Please free up some space and try again.';
      }
      return 'File system error: ${error.message}';
    }

    final errStr = error.toString().toLowerCase();
    if (errStr.contains('insufficient storage')) return error.toString().replaceFirst('Exception: ', '');
    if (errStr.contains('not found')) return error.toString().replaceFirst('Exception: ', '');
    if (errStr.contains('corrupted')) return 'The process data or archive appears to be corrupted. Please retry the step.';

    return 'An unexpected error occurred. Please try again or check the activity logs.';
  }
}
