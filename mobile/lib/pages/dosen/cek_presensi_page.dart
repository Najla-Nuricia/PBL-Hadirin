// lib/pages/dosen/cek_presensi_page.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

import '../../data/dosen/dosen_data_service.dart';
import '../../data/dosen/lecturer_providers.dart';
import '../../models/dosen/dosen_dashboard.dart';
import '../../routing/lecturer_route_paths.dart';
import '../../theme/style/lecturer_style.dart';
import '../../widgets/widgets.dart';
import 'widgets/attendance_counts_card.dart';
import 'widgets/content_constraint.dart';
import 'widgets/load_state.dart';
import 'widgets/section_card.dart';

const _hari = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
const _bulan = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

String _formatDate(DateTime date) =>
    '${_hari[date.weekday - 1]}, ${date.day} '
    '${_bulan[date.month - 1]} ${date.year}';

int? _dayIndex(String? hari) => switch ((hari ?? '').trim().toLowerCase()) {
  'senin' => 1,
  'selasa' => 2,
  'rabu' => 3,
  'kamis' => 4,
  'jumat' => 5,
  'sabtu' => 6,
  'minggu' => 7,
  _ => null,
};

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

class CekPresensiPage extends ConsumerStatefulWidget {
  const CekPresensiPage({super.key});

  @override
  ConsumerState<CekPresensiPage> createState() => _CekPresensiPageState();
}

class _CekPresensiPageState extends ConsumerState<CekPresensiPage> {
  DateTime _selectedDate = DateTime.now();
  bool _bypassLocation = false;
  bool _savingBypass = false;

  bool get _isToday =>
      _selectedDate.year == DateTime.now().year &&
      _selectedDate.month == DateTime.now().month &&
      _selectedDate.day == DateTime.now().day;

  @override
  void initState() {
    super.initState();
    _loadLocationBypass();
  }

  Future<void> _loadLocationBypass() async {
    try {
      final enabled = await dosenDataService.loadLocationBypass();
      if (!mounted) return;
      setState(() => _bypassLocation = enabled);
    } catch (_) {
      // Mode demo / backend tidak tersedia: biarkan nilai bawaan.
    }
  }

  Future<void> _onBypassChanged(bool value) async {
    setState(() {
      _bypassLocation = value;
      _savingBypass = true;
    });
    try {
      final saved = await dosenDataService.setLocationBypass(value);
      if (!mounted) return;
      setState(() => _bypassLocation = saved);
    } catch (error) {
      if (!mounted) return;
      setState(() => _bypassLocation = !value);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('$error')));
    } finally {
      if (mounted) setState(() => _savingBypass = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dashboardAsync = ref.watch(dosenDashboardProvider);

    final Widget body;
    if (dashboardAsync.showsError) {
      body = Center(
        child: SingleChildScrollView(
          child: AppErrorState(
            title: 'Jadwal belum bisa dimuat',
            message: lecturerErrorMessage(dashboardAsync.error!),
            onRetry: () => ref.invalidate(dosenDashboardProvider),
          ),
        ),
      );
    } else if (dashboardAsync.isLoading || !dashboardAsync.hasValue) {
      body = const _LoadingCards();
    } else {
      body = _JadwalHariIni(
        dashboard: dashboardAsync.requireValue,
        selectedDate: _selectedDate,
        onDateChanged: (date) => setState(() => _selectedDate = date),
      );
    }

    return Scaffold(
      appBar: SkyAppBar(
        automaticallyImplyLeading: false,
        leading: context.canPop()
            ? IconButton(
                tooltip: 'Kembali',
                onPressed: () => context.pop(),
                icon: const Icon(PhosphorIconsRegular.arrowLeft),
              )
            : null,
        title: const WordmarkPill(),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.lg),
            child: IconButton(
              tooltip: 'Buka profil dosen',
              onPressed: () => context.go(LecturerRoutePaths.profil),
              icon: Container(
                padding: const EdgeInsets.all(2.5),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: AppColors.shadowSoft,
                ),
                child: const CircleAvatar(
                  radius: 16,
                  backgroundColor: AppColors.brand50,
                  foregroundColor: AppColors.brand700,
                  child: Icon(PhosphorIconsRegular.userCircle, size: 20),
                ),
              ),
            ),
          ),
        ],
      ),
      body: AuroraBackground(
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: ContentConstraint(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: LecturerStyle.pageInsets,
                    child: AppPageHeading(
                      title: _isToday
                          ? 'Jadwal Hari Ini'
                          : 'Jadwal ${_formatDate(_selectedDate)}',
                      description: 'Ketuk jadwal untuk melihat kehadiran.',
                    ),
                  ),
                  body,
                  Padding(
                    padding: LecturerStyle.pageInsets,
                    child: SectionCard(
                      child: SwitchListTile(
                        value: _bypassLocation,
                        onChanged: _savingBypass ? null : _onBypassChanged,
                        title: const Text('Lewati validasi lokasi'),
                        subtitle: const Text(
                          'Berlaku untuk sesi kelas Anda. Mahasiswa tidak perlu '
                          'berada di area kampus.',
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _JadwalHariIni extends StatelessWidget {
  const _JadwalHariIni({
    required this.dashboard,
    required this.selectedDate,
    required this.onDateChanged,
  });

  final DosenDashboard dashboard;
  final DateTime selectedDate;
  final ValueChanged<DateTime> onDateChanged;

  @override
  Widget build(BuildContext context) {
    final jadwal = (dashboard.calendarJadwal ?? dashboard.jadwal)
        .where(
          (item) =>
              _dayIndex(item.hari) == selectedDate.weekday &&
              (dashboard.isDemo || item.appliesOn(selectedDate)),
        )
        .toList();
    final isToday = _sameDay(selectedDate, DateTime.now());

    return Padding(
      padding: EdgeInsets.fromLTRB(
        LecturerStyle.pageInsets.left,
        0,
        LecturerStyle.pageInsets.right,
        AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionCard(
            child: _WeekCalendar(
              selectedDate: selectedDate,
              onDateChanged: onDateChanged,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (jadwal.isEmpty)
            AppEmptyState(
              icon: PhosphorIconsRegular.calendarBlank,
              title: isToday
                  ? 'Tidak ada jadwal hari ini'
                  : 'Tidak ada jadwal tanggal ini',
              message: isToday
                  ? 'Jadwal kuliah Anda untuk hari ini akan tampil di sini.'
                  : 'Pilih tanggal lain untuk melihat jadwal Anda.',
            )
          else ...[
            AppSectionHeader(
              title:
                  '${jadwal.length} jadwal '
                  '${isToday ? 'hari ini' : _formatDate(selectedDate)}',
            ),
            const SizedBox(height: AppSpacing.sm),
            for (final item in jadwal) ...[
              _JadwalCard(jadwal: item, tanggal: selectedDate),
              const SizedBox(height: AppSpacing.md),
            ],
          ],
        ],
      ),
    );
  }
}

class _WeekCalendar extends StatelessWidget {
  const _WeekCalendar({
    required this.selectedDate,
    required this.onDateChanged,
  });

  final DateTime selectedDate;
  final ValueChanged<DateTime> onDateChanged;

  static const _labels = ['SEN', 'SEL', 'RAB', 'KAM', 'JUM', 'SAB', 'MIN'];

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final now = DateTime.now();
    final monday = selectedDate.subtract(
      Duration(days: selectedDate.weekday - DateTime.monday),
    );
    final days = List.generate(7, (i) => monday.add(Duration(days: i)));
    final isCurrentWeek = _sameDay(
      monday,
      now.subtract(Duration(days: now.weekday - DateTime.monday)),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${_bulan[monday.month - 1]} ${monday.year}',
                style: text.titleSmall,
              ),
            ),
            if (!isCurrentWeek)
              TextButton(
                onPressed: () => onDateChanged(DateTime.now()),
                child: const Text('Hari ini'),
              ),
            IconButton(
              tooltip: 'Minggu sebelumnya',
              onPressed: () =>
                  onDateChanged(selectedDate.subtract(const Duration(days: 7))),
              icon: const Icon(PhosphorIconsRegular.caretLeft),
            ),
            IconButton(
              tooltip: 'Minggu berikutnya',
              onPressed: () =>
                  onDateChanged(selectedDate.add(const Duration(days: 7))),
              icon: const Icon(PhosphorIconsRegular.caretRight),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            for (final (index, date) in days.indexed) ...[
              Expanded(
                child: _CalendarDay(
                  label: _labels[index],
                  date: date,
                  selected: _sameDay(date, selectedDate),
                  selectedColor: colorScheme.primary,
                  selectedTextColor: colorScheme.onPrimary,
                  onTap: () => onDateChanged(date),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _CalendarDay extends StatelessWidget {
  const _CalendarDay({
    required this.label,
    required this.date,
    required this.selected,
    required this.selectedColor,
    required this.selectedTextColor,
    required this.onTap,
  });

  final String label;
  final DateTime date;
  final bool selected;
  final Color selectedColor;
  final Color selectedTextColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: _formatDate(date),
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.control,
        child: AnimatedContainer(
          duration: AppMotion.fast,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          decoration: BoxDecoration(
            color: selected ? selectedColor : Colors.transparent,
            borderRadius: AppRadius.control,
          ),
          child: Column(
            children: [
              Text(
                label,
                style: text.labelSmall?.copyWith(
                  color: selected ? selectedTextColor : AppColors.inkFaint,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${date.day}',
                style: text.titleSmall?.copyWith(
                  color: selected ? selectedTextColor : AppColors.inkFaint,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _JadwalCard extends ConsumerWidget {
  const _JadwalCard({required this.jadwal, required this.tanggal});

  final DosenJadwalItem jadwal;

  final DateTime tanggal;

  void _open(WidgetRef ref, BuildContext context) {
    ref.read(attendanceFilterProvider.notifier).select(null);
    ref
        .read(attendanceQueryProvider.notifier)
        .select(AttendanceQuery(jadwalId: jadwal.jadwalId, tanggal: tanggal));
    ref.invalidate(attendanceSessionProvider);
    context.push(LecturerRoutePaths.daftarKehadiran);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final attendanceAsync = ref.watch(
      scheduleAttendanceProvider((jadwalId: jadwal.jadwalId, tanggal: tanggal)),
    );
    final summary = attendanceAsync.value?.ringkasan;
    final time = jadwal.startTime.isEmpty
        ? '-'
        : '${jadwal.startTime} - ${jadwal.endTime}';
    final meta = [
      jadwal.kelas ?? '-',
      if (jadwal.room != null && jadwal.room!.isNotEmpty) jadwal.room!,
      '${jadwal.jumlahMahasiswa} mahasiswa',
    ].join(' • ');

    return SectionCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        onTap: () => _open(ref, context),
        child: Padding(
          padding: LecturerStyle.cardInsets,
          child: Semantics(
            button: true,
            label: 'Lihat kehadiran ${jadwal.courseLabel}',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      decoration: BoxDecoration(
                        color: AppColors.brand50,
                        borderRadius: AppRadius.control,
                      ),
                      child: Icon(
                        PhosphorIconsRegular.bookOpen,
                        color: AppColors.brand700,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            jadwal.courseLabel,
                            style: text.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(meta, style: text.bodySmall),
                        ],
                      ),
                    ),
                    Icon(
                      PhosphorIconsRegular.caretRight,
                      color: AppColors.inkFaint,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                LayoutBuilder(
                  builder: (context, constraints) => Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            PhosphorIconsRegular.clock,
                            size: 16,
                            color: AppColors.inkMuted,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Text(time, style: text.bodyMedium?.tabular),
                        ],
                      ),
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: constraints.maxWidth,
                        ),
                        child: Text(
                          summary != null
                              ? '${summary.hadir} hadir • ${summary.alfa} alfa'
                              : attendanceAsync.hasError
                              ? 'Rekap tidak dapat dimuat'
                              : 'Memuat rekap...',
                          style: text.bodySmall?.copyWith(
                            color: AppColors.inkMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                const Divider(height: 1),
                const SizedBox(height: AppSpacing.md),
                if (summary != null)
                  AttendanceCountsView(summary: summary, showTotal: false),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LoadingCards extends StatelessWidget {
  const _LoadingCards();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: LecturerStyle.pageInsets,
      child: ContentConstraint(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppSkeleton(width: 180, height: 16),
                  const SizedBox(height: AppSpacing.sm),
                  AppSkeleton(width: 140, height: 12),
                  const SizedBox(height: AppSpacing.lg),
                  AppSkeleton(height: 10),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppSkeletonList(rows: 4),
          ],
        ),
      ),
    );
  }
}
