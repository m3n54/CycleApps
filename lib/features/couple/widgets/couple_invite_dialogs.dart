import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/invite_code.dart';
import '../../../domain/app_error.dart';
import '../../../state/providers.dart';
import '../../../theme/cycle_theme.dart';

bool _isCreatingInvite = false;

/// Membuat kode undangan baru dan menampilkannya pada dialog bersama.
Future<void> showCreateInviteCodeDialog({
  required BuildContext context,
  required WidgetRef ref,
  required String profileId,
}) async {
  if (_isCreatingInvite) return;
  final user = ref.read(authStateProvider).unwrapPrevious().valueOrNull;
  if (user == null) return;

  _isCreatingInvite = true;
  try {
    final code = await ref
        .read(profileRepositoryProvider)
        .createInvite(uid: user.uid, profileId: profileId)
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
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                decoration: BoxDecoration(
                  color: CycleColors.adaptivePrimary(dialogCtx)
                      .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: CycleColors.adaptivePrimary(dialogCtx)
                        .withValues(alpha: 0.3),
                  ),
                ),
                child: SelectableText(
                  code,
                  style: Theme.of(dialogCtx).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: 3,
                        color: CycleColors.adaptivePrimary(dialogCtx),
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Bagikan kode $kInviteCodeLength karakter ini kepada pasanganmu. '
                'Hanya berlaku sekali pakai selama 24 jam.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              try {
                await Clipboard.setData(ClipboardData(text: code));
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Kode undangan berhasil disalin!'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              } catch (_) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Tidak dapat menyalin otomatis. Salin kode secara manual.'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              }
              if (dialogCtx.mounted) {
                Navigator.of(dialogCtx).pop();
              }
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
  } catch (e) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          appErrorMessage(
            e,
            fallback: 'Gagal membuat undangan. Pastikan terhubung ke internet.',
          ),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  } finally {
    _isCreatingInvite = false;
  }
}

/// Menampilkan dialog gabungan dengan kode undangan yang aman dari kebocoran
/// `TextEditingController` dan `setState` setelah dispose.
Future<void> showJoinWithCodeDialog({
  required BuildContext context,
  Key inputKey = const Key('joinCodeInput'),
  Key submitKey = const Key('submitJoinCodeBtn'),
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => JoinWithCodeDialog(
      inputKey: inputKey,
      submitKey: submitKey,
    ),
  );
}

class JoinWithCodeDialog extends ConsumerStatefulWidget {
  const JoinWithCodeDialog({
    super.key,
    this.inputKey = const Key('joinCodeInput'),
    this.submitKey = const Key('submitJoinCodeBtn'),
  });

  final Key inputKey;
  final Key submitKey;

  @override
  ConsumerState<JoinWithCodeDialog> createState() => _JoinWithCodeDialogState();
}

class _JoinWithCodeDialogState extends ConsumerState<JoinWithCodeDialog> {
  final TextEditingController _controller = TextEditingController();
  bool _isSubmitting = false;
  String? _errorText;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    final user = ref.read(authStateProvider).valueOrNull;
    if (user == null) return;

    final code = _controller.text.trim();
    if (code.isEmpty) {
      setState(() => _errorText = 'Masukkan kode undangan');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });

    try {
      await ref
          .read(profileRepositoryProvider)
          .joinWithCode(uid: user.uid, rawCode: code)
          .timeout(const Duration(seconds: 15));
      ref.invalidate(activeProfileProvider);
      ref.invalidate(dayEntriesProvider);
      ref.invalidate(coupleInteractionsProvider);
      if (!mounted) return;
      final messenger = ScaffoldMessenger.maybeOf(context);
      Navigator.of(context).pop();
      messenger?.showSnackBar(
        const SnackBar(
          content: Text('🎉 Berhasil terhubung dengan profil pasangan!'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _errorText = appErrorMessage(
          e,
          fallback: 'Gagal terhubung. Pastikan internet aktif.',
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasExistingData =
        (ref.watch(dayEntriesProvider).unwrapPrevious().valueOrNull ?? const [])
            .isNotEmpty;
    final primary = CycleColors.adaptivePrimary(context);

    return PopScope(
      canPop: !_isSubmitting,
      child: AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: primary.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.link_rounded,
                color: primary,
                size: 20,
              ),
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
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Masukkan kode undangan dari pasangan Anda untuk menghubungkan akun.',
                style: TextStyle(fontSize: 13, height: 1.4),
              ),
              if (hasExistingData) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.amber.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.amber.withValues(alpha: 0.4),
                    ),
                  ),
                  child: const Text(
                    'Perhatian: bergabung akan mengalihkan profil aktif Anda ke profil pasangan.',
                    style: TextStyle(fontSize: 12, height: 1.35),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              TextField(
                key: widget.inputKey,
                controller: _controller,
                autofocus: true,
                enabled: !_isSubmitting,
                textCapitalization: TextCapitalization.characters,
                textAlign: TextAlign.center,
                maxLength: 12,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 4,
                  color: primary,
                ),
                decoration: InputDecoration(
                  counterText: '',
                  hintText: 'KODE',
                  hintStyle: TextStyle(
                    letterSpacing: 4,
                    color: CycleColors.adaptiveSecondaryText(context),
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
                onSubmitted: (_) => _submit(),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: widget.submitKey,
            style: FilledButton.styleFrom(
              backgroundColor: CycleColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: _isSubmitting ? null : _submit,
            child: _isSubmitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text(
                    'Gabung',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
          ),
        ],
      ),
    );
  }
}
