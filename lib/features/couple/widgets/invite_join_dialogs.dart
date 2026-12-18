import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/profile_repository.dart';
import '../../../state/providers.dart';
import '../../../theme/cycle_theme.dart';

class InviteCodeDialog {
  InviteCodeDialog._();

  static Future<void> show(
    BuildContext context,
    WidgetRef ref, {
    required String uid,
    required String profileId,
  }) async {
    final profileRepo = ref.read(profileRepositoryProvider);
    final messenger = ScaffoldMessenger.maybeOf(context);

    try {
      final code = await profileRepo
          .createInvite(uid: uid, profileId: profileId)
          .timeout(const Duration(seconds: 15));

      if (!context.mounted) return;

      await showDialog<void>(
        context: context,
        builder: (dialogCtx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Row(
            children: [
              Text('💌', style: TextStyle(fontSize: 20)),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Kode Undangan',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                decoration: BoxDecoration(
                  color: CycleColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: CycleColors.primary.withValues(alpha: 0.25),
                  ),
                ),
                child: SelectableText(
                  code,
                  style: Theme.of(dialogCtx).textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: 3,
                        color: CycleColors.primary,
                      ),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Bagikan kode 6 karakter ini kepada pasanganmu. Berlaku selama 24 jam.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: code));
                if (context.mounted) {
                  messenger?.showSnackBar(
                    const SnackBar(content: Text('Kode undangan berhasil disalin!')),
                  );
                }
                Navigator.of(dialogCtx).pop();
              },
              child: const Text('Salin'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(),
              child: const Text('Tutup'),
            ),
          ],
        ),
      );
    } catch (_) {
      if (!context.mounted) return;
      messenger?.showSnackBar(
        const SnackBar(
          content: Text('Gagal membuat undangan. Pastikan terhubung ke internet.'),
        ),
      );
    }
  }
}

class JoinCoupleDialog extends ConsumerStatefulWidget {
  const JoinCoupleDialog({
    super.key,
    required this.uid,
    this.profileRepo,
  });

  final String uid;
  final ProfileRepository? profileRepo;

  static Future<void> show(
    BuildContext context,
    WidgetRef ref, {
    required String uid,
  }) async {
    final profileRepo = ref.read(profileRepositoryProvider);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final joined = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => JoinCoupleDialog(
        uid: uid,
        profileRepo: profileRepo,
      ),
    );
    if (joined == true && context.mounted) {
      messenger?.showSnackBar(
        const SnackBar(
          content: Text('🎉 Berhasil terhubung dengan profil pasangan!'),
        ),
      );
    }
  }

  @override
  ConsumerState<JoinCoupleDialog> createState() => _JoinCoupleDialogState();
}

class _JoinCoupleDialogState extends ConsumerState<JoinCoupleDialog> {
  late final TextEditingController _textController;
  bool _isSubmitting = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController();
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final code = _textController.text.trim().toUpperCase();
    if (code.isEmpty) {
      setState(() => _errorText = 'Masukkan kode undangan');
      return;
    }
    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });
    final ProfileRepository repo =
        widget.profileRepo ?? ref.read(profileRepositoryProvider);
    try {
      await repo
          .joinWithCode(uid: widget.uid, rawCode: code)
          .timeout(const Duration(seconds: 15));
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on JoinException catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _errorText = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _errorText = 'Gagal terhubung. Pastikan internet aktif.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isSubmitting,
      child: AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: CycleColors.primary.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.link_rounded, color: CycleColors.primary, size: 20),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'Gabung Profil Pasangan',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Masukkan 6 digit kode undangan dari pasangan Anda untuk menghubungkan akun.',
              style: TextStyle(fontSize: 13, height: 1.4),
            ),
            const SizedBox(height: 16),
            TextField(
              key: const Key('joinCodeInput'),
              controller: _textController,
              autofocus: true,
              textCapitalization: TextCapitalization.characters,
              textAlign: TextAlign.center,
              maxLength: 6,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                letterSpacing: 6,
                color: CycleColors.primary,
              ),
              decoration: InputDecoration(
                counterText: '',
                hintText: 'KODE',
                hintStyle: TextStyle(
                  letterSpacing: 4,
                  color: Colors.grey.withValues(alpha: 0.5),
                ),
                errorText: _errorText,
                filled: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onChanged: (_) {
                if (_errorText != null) {
                  setState(() => _errorText = null);
                }
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const Key('submitJoinCodeBtn'),
            style: FilledButton.styleFrom(
              backgroundColor: CycleColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: _isSubmitting ? null : _submit,
            child: _isSubmitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Text('Gabung', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}
