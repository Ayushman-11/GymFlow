import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';
import '../models/gym_model.dart';
import '../models/member_model.dart';
import '../models/notification_model.dart';
import '../services/push_token_service.dart';

enum AuthStatus { initial, loading, authenticated, unauthenticated, error }

class AuthProvider extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final PushTokenService _pushTokenService = PushTokenService();

  AuthStatus _status = AuthStatus.initial;
  GymFlowUser? _user;
  String? _errorMessage;
  bool _isSigningUp = false;

  AuthStatus get status => _status;
  GymFlowUser? get user => _user;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated =>
      _status == AuthStatus.authenticated && _user != null;
  bool get isOwner => _user?.isOwner ?? false;
  bool get isMember => _user?.isMember ?? false;

  AuthProvider() {
    _auth.authStateChanges().listen(_onAuthStateChanged);
  }

  String _normalizePhone(String? value) {
    final digits = (value ?? '').replaceAll(RegExp(r'[^0-9+]'), '');
    if (digits.isEmpty) return '';
    if (digits.startsWith('+')) return digits;
    if (digits.length == 10) return '+91$digits';
    return '+$digits';
  }

  Future<void> _onAuthStateChanged(User? firebaseUser) async {
    if (_isSigningUp) return;
    if (firebaseUser == null) {
      await _pushTokenService.stop();
      _user = null;
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return;
    }
    await _loadUserData(firebaseUser.uid);
  }

  Future<void> _loadUserData(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists && doc.data() != null) {
        try {
          _user = GymFlowUser.fromMap(doc.data()!, uid);
          _status = AuthStatus.authenticated;
          await _pushTokenService.start(uid);
        } catch (e) {
          debugPrint('Error parsing user data: $e');
          _status = AuthStatus.error;
          _errorMessage = 'Error parsing user profile.';
        }
      } else {
        debugPrint('User document does not exist for uid: $uid');
        final recovered = await _recoverMissingUserProfile(uid);
        if (recovered != null) {
          _user = recovered;
          _status = AuthStatus.authenticated;
          _errorMessage = null;
          await _pushTokenService.start(uid);
        } else {
          await _auth.signOut();
          _status = AuthStatus.unauthenticated;
          _errorMessage =
              'User profile missing. Please create a new Gym Account.';
        }
      }
    } catch (e) {
      debugPrint('Firestore error in _loadUserData: $e');
      _status = AuthStatus.error;
      _errorMessage = e.toString();
    }
    notifyListeners();
  }

  Future<bool> signIn({required String email, required String password}) async {
    _status = AuthStatus.loading;
    _errorMessage = null;
    notifyListeners();
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
      return true;
    } on FirebaseAuthException catch (e) {
      _status = AuthStatus.unauthenticated;
      _errorMessage = _mapAuthError(e.code);
      notifyListeners();
      return false;
    }
  }

  Future<bool> signUp({
    required String email,
    required String password,
    required String name,
    required UserRole role,
    String? phone,
    String? gymName,
    String? gymLocation,
    String? gymId,
    MembershipPlan? selectedPlan,
  }) async {
    _status = AuthStatus.loading;
    _errorMessage = null;
    _isSigningUp = true;
    notifyListeners();
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      final uid = cred.user!.uid;
      String? userGymId = gymId; // Use a local variable for gymId

      // If owner, create gym document
      if (role == UserRole.owner && gymName != null) {
        final gymRef = _firestore.collection('gyms').doc();
        userGymId = gymRef.id;
        final gym = GymModel(
          id: userGymId,
          ownerUid: uid,
          ownerName: name,
          name: gymName,
          location: gymLocation ?? '',
          planPrices: {
            'monthly': 1500.0,
            'threeMonths': 4000.0,
            'sixMonths': 7500.0,
            'yearly': 14000.0,
          },
          communicationSettings: const CommunicationSettings(
            automatedWhatsappRemindersEnabled: false,
            supportContactNumber: '',
            renewalInstructions: 'Renew your membership at the front desk.',
            timezone: 'Asia/Kolkata',
          ),
          createdAt: DateTime.now(),
        );
        await gymRef.set(gym.toMap());
      } else if (role == UserRole.member && userGymId != null) {
        final selected = selectedPlan ?? MembershipPlan.monthly;
        final gymDoc = await _firestore.collection('gyms').doc(userGymId).get();
        final planPrices =
            gymDoc.data()?['planPrices'] as Map<String, dynamic>?;
        final planPrice =
            (planPrices?[selected.name] as num?)?.toDouble() ?? 0.0;

        final memberRef = _firestore.collection('members').doc();
        final memberData = {
          'gymId': userGymId,
          'name': name,
          'phone': phone ?? '',
          'normalizedPhone': _normalizePhone(phone),
          'email': email,
          'plan': selected.name,
          'planPrice': planPrice,
          'status': 'pending',
          'startDate': FieldValue.serverTimestamp(),
          'expiryDate': FieldValue.serverTimestamp(),
          'feesPaid': false,
          'userId': uid,
          'whatsappOptIn': true,
          'preferredChannel': 'whatsapp',
          'createdAt': FieldValue.serverTimestamp(),
        };
        await memberRef.set(memberData);

        // Security: Create in-app notification for the gym owner
        try {
          final gymDoc = await _firestore
              .collection('gyms')
              .doc(userGymId)
              .get();
          if (gymDoc.exists) {
            final ownerUid = gymDoc.data()?['ownerUid'];
            if (ownerUid != null) {
              final notifRef = _firestore.collection('notifications').doc();
              final notification = NotificationModel(
                id: notifRef.id,
                recipientUid: ownerUid,
                title: 'New Join Request!',
                body: '$name wants to join your gym.',
                type: NotificationType.newMemberRequest,
                data: {'memberId': memberRef.id, 'gymId': userGymId},
                createdAt: DateTime.now(),
              );
              await notifRef.set(notification.toMap());
            }
          }
        } catch (e) {
          debugPrint('Silent error: failed to create in-app notification: $e');
        }
      }

      final gymFlowUser = GymFlowUser(
        uid: uid,
        email: email,
        name: name,
        role: role,
        phone: phone,
        gymId: userGymId,
        createdAt: DateTime.now(),
      );

      await _firestore.collection('users').doc(uid).set(gymFlowUser.toMap());
      _isSigningUp = false;
      await _loadUserData(uid);
      return true;
    } on FirebaseAuthException catch (e) {
      _isSigningUp = false;
      _status = AuthStatus.unauthenticated;
      _errorMessage = _mapAuthError(e.code);
      notifyListeners();
      return false;
    } catch (e) {
      _isSigningUp = false;
      debugPrint('Firestore write failed during signup: $e');
      // Rollback Auth user if Firestore fails (e.g. Permission Denied)
      if (_auth.currentUser != null) {
        await _auth.currentUser!.delete();
      }
      _status = AuthStatus.unauthenticated;
      _errorMessage = 'Failed to create studio profile. Check database rules.';
      notifyListeners();
      return false;
    }
  }

  Future<void> signOut() async {
    await _pushTokenService.stop();
    await _auth.signOut();
  }

  Future<void> refreshUser() async {
    if (_auth.currentUser != null) {
      await _loadUserData(_auth.currentUser!.uid);
    }
  }

  Future<GymFlowUser?> _recoverMissingUserProfile(String uid) async {
    final authUser = _auth.currentUser;
    if (authUser == null) return null;

    final ownerGymSnap = await _firestore
        .collection('gyms')
        .where('ownerUid', isEqualTo: uid)
        .limit(1)
        .get();

    if (ownerGymSnap.docs.isNotEmpty) {
      final gym = ownerGymSnap.docs.first;
      final recoveredOwner = GymFlowUser(
        uid: uid,
        email: authUser.email ?? '',
        name: (gym.data()['ownerName'] as String?) ?? authUser.email ?? 'Owner',
        role: UserRole.owner,
        phone: authUser.phoneNumber,
        gymId: gym.id,
        createdAt: DateTime.now(),
      );
      await _firestore.collection('users').doc(uid).set(recoveredOwner.toMap());
      return recoveredOwner;
    }

    final memberSnap = await _firestore
        .collection('members')
        .where('userId', isEqualTo: uid)
        .limit(1)
        .get();

    if (memberSnap.docs.isNotEmpty) {
      final member = memberSnap.docs.first;
      final data = member.data();
      final recoveredMember = GymFlowUser(
        uid: uid,
        email: authUser.email ?? (data['email'] as String? ?? ''),
        name: (data['name'] as String?) ?? authUser.email ?? 'Member',
        role: UserRole.member,
        phone: (data['phone'] as String?) ?? authUser.phoneNumber,
        gymId: data['gymId'] as String?,
        createdAt: DateTime.now(),
      );
      await _firestore
          .collection('users')
          .doc(uid)
          .set(recoveredMember.toMap());
      return recoveredMember;
    }

    return null;
  }

  String _mapAuthError(String code) {
    switch (code) {
      case 'user-not-found':
        return 'No account found with this email.';
      case 'wrong-password':
        return 'Incorrect password.';
      case 'email-already-in-use':
        return 'An account with this email already exists.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'weak-password':
        return 'Password must be at least 6 characters.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      case 'invalid-credential':
        return 'Invalid email or password.';
      default:
        return 'An error occurred. Please try again.';
    }
  }
}
