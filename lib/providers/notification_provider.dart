import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/notification_model.dart';

class NotificationProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String? _uid;

  List<NotificationModel> _notifications = [];
  StreamSubscription? _subscription;
  bool _isLoading = false;

  List<NotificationModel> get notifications => _notifications;
  int get unreadCount => _notifications.where((n) => !n.isRead).length;
  bool get isLoading => _isLoading;

  NotificationProvider(this._uid) {
    if (_uid != null) {
      _startListener();
    }
  }

  void _startListener() {
    _isLoading = true;
    _subscription = _firestore
        .collection('notifications')
        .where('recipientUid', isEqualTo: _uid)
        .limit(50)
        .snapshots()
        .listen(
          (snapshot) {
            _notifications =
                snapshot.docs
                    .map((doc) => NotificationModel.fromMap(doc.data(), doc.id))
                    .toList()
                  ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
            if (_notifications.length > 20) {
              _notifications = _notifications.take(20).toList();
            }
            _isLoading = false;
            notifyListeners();
          },
          onError: (e) {
            debugPrint('Error listening to notifications: $e');
            _isLoading = false;
            notifyListeners();
          },
        );
  }

  Future<void> markAsRead(String id) async {
    try {
      await _firestore.collection('notifications').doc(id).update({
        'isRead': true,
      });
    } catch (e) {
      debugPrint('Error marking notification as read: $e');
    }
  }

  Future<void> markAllAsRead() async {
    final batch = _firestore.batch();
    for (final notif in _notifications.where((n) => !n.isRead)) {
      batch.update(_firestore.collection('notifications').doc(notif.id), {
        'isRead': true,
      });
    }
    await batch.commit();
  }

  Future<void> deleteNotification(String id) async {
    try {
      await _firestore.collection('notifications').doc(id).delete();
    } catch (e) {
      debugPrint('Error deleting notification: $e');
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
