import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

class PushTokenService {
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  StreamSubscription<String>? _tokenSubscription;

  Future<void> start(String uid) async {
    try {
      final settings = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        return;
      }

      final token = await _messaging.getToken();
      if (token != null && token.isNotEmpty) {
        await _saveToken(uid, token);
      }

      await _tokenSubscription?.cancel();
      _tokenSubscription = _messaging.onTokenRefresh.listen((newToken) {
        if (newToken.isNotEmpty) {
          _saveToken(uid, newToken);
        }
      });
    } catch (e) {
      debugPrint('PushTokenService start failed: $e');
    }
  }

  Future<void> stop() async {
    await _tokenSubscription?.cancel();
    _tokenSubscription = null;
  }

  Future<void> _saveToken(String uid, String token) async {
    await _firestore.collection('users').doc(uid).set({
      'pushTokens': FieldValue.arrayUnion([token]),
      'pushTokensUpdatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}
