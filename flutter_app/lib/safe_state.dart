import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

/// Shared by the screens that talk to the backend.
mixin SafeState<T extends StatefulWidget> on State<T> {
  /// The screen may be closed before a request ends: ignore late updates.
  @override
  void setState(VoidCallback fn) {
    if (mounted) super.setState(fn);
  }

  /// Runs a request and shows a message instead of crashing when it fails.
  Future<void> guard(Future<void> Function() action) async {
    try {
      await action();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text("Server unreachable")));
    }
  }
}

/// Decodes a JSON response as UTF-8 (accents).
dynamic decodeBody(http.Response res) => jsonDecode(utf8.decode(res.bodyBytes));

/// Error reason sent by the backend, or [fallback].
String errorMessage(http.Response res, String fallback) {
  try {
    final message = decodeBody(res)["message"];
    if (message is String && message.isNotEmpty) return message;
  } catch (_) {
    // Not a JSON error body.
  }
  return "$fallback (${res.statusCode})";
}
