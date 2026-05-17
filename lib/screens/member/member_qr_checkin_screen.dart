import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';

class MemberQrCheckinScreen extends StatefulWidget {
  const MemberQrCheckinScreen({super.key});

  @override
  State<MemberQrCheckinScreen> createState() => _MemberQrCheckinScreenState();
}

class _MemberQrCheckinScreenState extends State<MemberQrCheckinScreen> {
  final FirestoreService _service = FirestoreService();
  bool _processing = false;

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_processing) return;
    final barcodes = capture.barcodes;
    if (barcodes.isEmpty) return;
    final rawValue = barcodes.first.rawValue;
    if (rawValue == null || rawValue.isEmpty) return;

    final auth = context.read<AuthProvider>();
    final user = auth.user;
    if (user == null || user.gymId == null) return;

    final member = await _service.getMemberByUserId(user.uid);
    if (member == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No linked member profile found.')),
      );
      return;
    }

    setState(() => _processing = true);
    try {
      await _service.checkInWithQr(
        memberId: member.id,
        memberGymId: member.gymId,
        rawQr: rawValue,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Attendance marked successfully.')),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('SCAN ATTENDANCE QR'),
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(onDetect: _onDetect),
          Positioned(
            left: 24,
            right: 24,
            bottom: 48,
            child: Container(
              padding: const EdgeInsets.all(14),
              color: Colors.black.withValues(alpha: 0.65),
              child: Text(
                _processing
                    ? 'Processing check-in...'
                    : 'Point your camera at today\'s QR to mark attendance.',
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyMd.copyWith(color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
