import 'package:flutter/material.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

import '../../../models/pengajuan_status.dart';
import '../../../widgets/widgets.dart';
import 'lecturer_bottom_bar.dart';

class DecisionActionBar extends StatelessWidget {
  const DecisionActionBar({
    super.key,
    required this.pengajuanStatus,
    required this.canDecide,
    required this.isSubmitting,
    required this.onAccept,
    required this.onReject,
  });

  final PengajuanStatus? pengajuanStatus;
  final bool canDecide;
  final bool isSubmitting;
  final VoidCallback? onAccept;
  final VoidCallback? onReject;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    if (pengajuanStatus == PengajuanStatus.diterima) {
      return const LecturerBottomBar(child: _Result(accepted: true));
    }
    if (pengajuanStatus == PengajuanStatus.ditolak) {
      return const LecturerBottomBar(child: _Result(accepted: false));
    }
    if (!canDecide) {
      return const LecturerBottomBar(
        child: AppBanner(
          tone: StatusTone.neutral,
          message: 'Status pengajuan belum tersedia.',
        ),
      );
    }

    return LecturerBottomBar(
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: scheme.error,
                side: BorderSide(color: scheme.error),
              ),
              onPressed: isSubmitting ? null : onReject,
              child: const Text('Tolak'),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: FilledButton(
              onPressed: isSubmitting ? null : onAccept,
              child: Text(isSubmitting ? 'Menyimpan...' : 'Terima'),
            ),
          ),
        ],
      ),
    );
  }
}

class _Result extends StatelessWidget {
  const _Result({required this.accepted});

  final bool accepted;

  @override
  Widget build(BuildContext context) {
    return AppBanner(
      tone: accepted ? StatusTone.success : StatusTone.danger,
      icon: accepted ? PhosphorIconsFill.checkCircle : PhosphorIconsFill.xCircle,
      message: accepted
          ? 'Pengajuan telah disetujui'
          : 'Pengajuan telah ditolak',
    );
  }
}
