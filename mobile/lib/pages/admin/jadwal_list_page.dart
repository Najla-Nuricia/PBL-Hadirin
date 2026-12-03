import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

import '../../data/admin/admin_auth_repository.dart';
import '../../data/admin/admin_jadwal_service.dart';
import '../../data/admin/jadwal.dart';
import '../../data/admin/tahun_ajaran.dart';
import '../../routing/admin_route_paths.dart';
import '../../widgets/widgets.dart';
import 'tambah_jadwal_page.dart';
import 'widgets/jadwal_form_widgets.dart';

typedef _JadwalFilter = ({
  String tahunAjaran,
  SemesterPeriode semester,
  KelasKuliah kelas,
});

class JadwalListPage extends StatefulWidget {
  const JadwalListPage({super.key, this.service});

  /// Service opsional untuk pengujian; default memakai backend Hadirin.
  final AdminJadwalService? service;

  @override
  State<JadwalListPage> createState() => _JadwalListPageState();
}

class _JadwalListPageState extends State<JadwalListPage> {
  late _JadwalFilter _appliedFilter = _defaultFilter();
  late String _tahunAjaran = _appliedFilter.tahunAjaran;
  late SemesterPeriode _semester = _appliedFilter.semester;
  late int _tingkat = _appliedFilter.kelas.tingkat;
  late KelasKuliah _kelas = _appliedFilter.kelas;
  bool _isFilterExpanded = true;

  List<JadwalKuliah> _remoteJadwal = const [];
  bool _isRemoteLoading = false;
  String? _remoteError;

  AdminJadwalService get _service => widget.service ?? adminJadwalService;
  bool get _usesRemote => adminAuthRepository.hasRemoteSession;

  @override
  void initState() {
    super.initState();
    _isRemoteLoading = _usesRemote;
    if (_usesRemote) {
      _fetchRemoteJadwal();
    }
  }

  Future<void> _fetchRemoteJadwal() async {
    try {
      final items = await _service.listJadwal(
        tahunAjaran: _appliedFilter.tahunAjaran,
        semester: _appliedFilter.semester,
        tingkat: _appliedFilter.kelas.tingkat,
        kelas: _appliedFilter.kelas.nama,
      );
      if (!mounted) return;
      setState(() {
        _remoteJadwal = items;
        _isRemoteLoading = false;
        _remoteError = null;
      });
    } on AdminRemoteApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isRemoteLoading = false;
        _remoteError = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isRemoteLoading = false;
        _remoteError = 'Gagal memuat jadwal admin.';
      });
    }
  }

  Future<void> _refreshRemoteJadwal() async {
    if (!_usesRemote) return;
    setState(() {
      _isRemoteLoading = true;
      _remoteError = null;
    });
    await _fetchRemoteJadwal();
  }

  Future<void> _openForm(JadwalKuliah item) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => TambahJadwalPage(
          initialItem: item,
          service: widget.service,
        ),
      ),
    );
    if (saved != true || !mounted) return;
    if (_usesRemote) {
      await _refreshRemoteJadwal();
    } else {
      setState(() {});
    }
  }

  Future<void> _delete(JadwalKuliah item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus jadwal?'),
        content: Text(
          'Jadwal ${item.mataKuliah.nama} untuk kelas ${item.kelas.nama} '
          '(${item.hari.label}, ${item.rentangWaktu}) akan dihapus. Sesi '
          'presensi dan seluruh kehadiran terkait ikut terhapus dan tidak '
          'dapat dikembalikan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      final message = _usesRemote
          ? await _service.deleteJadwal(item.id)
          : 'Jadwal berhasil dihapus.';
      if (!mounted) return;
      if (!_usesRemote) jadwalRepository.remove(item.id);
      _showMessage(message);
      if (_usesRemote) {
        await _refreshRemoteJadwal();
      } else {
        setState(() {});
      }
    } on AdminRemoteApiException catch (error) {
      if (!mounted) return;
      _showMessage(error.message);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  static _JadwalFilter _defaultFilter() {
    final tahunAjaranList = tahunAjaranRepository.getAll();
    final aktif = tahunAjaranList.where(
      (item) => item.status == TahunAjaranStatus.aktif,
    );
    final tahunAjaran =
        (aktif.isNotEmpty ? aktif.first : tahunAjaranList.first).tahun;
    final firstJadwal = jadwalRepository.getAll().where(
      (item) => item.tahunAjaran == tahunAjaran,
    );

    return (
      tahunAjaran: tahunAjaran,
      semester: firstJadwal.isNotEmpty
          ? firstJadwal.first.semester
          : SemesterPeriode.ganjil,
      kelas: firstJadwal.isNotEmpty
          ? firstJadwal.first.kelas
          : JadwalMasterData.kelas.first,
    );
  }

  void _applyFilter() {
    setState(() {
      _appliedFilter = (
        tahunAjaran: _tahunAjaran,
        semester: _semester,
        kelas: _kelas,
      );
    });
    if (_usesRemote) {
      _refreshRemoteJadwal();
    }
  }

  void _changeTingkat(int? tingkat) {
    if (tingkat == null || tingkat == _tingkat) return;
    setState(() {
      _tingkat = tingkat;
      _kelas = JadwalMasterData.kelasByTingkat(tingkat).first;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surfaceContainerHighest,
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.go(AdminRoutePaths.tambahJadwal),
        tooltip: 'Tambah Jadwal',
        child: const Icon(PhosphorIconsRegular.plus),
      ),
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildAppBar(),
            Expanded(
              child: _usesRemote
                  ? _buildRemoteBody(colorScheme)
                  : ListenableBuilder(
                      listenable: jadwalRepository,
                      builder: (context, _) {
                        final jadwalList = jadwalRepository.filter(
                          tahunAjaran: _appliedFilter.tahunAjaran,
                          semester: _appliedFilter.semester,
                          kelasNama: _appliedFilter.kelas.nama,
                        );
                        return _buildScheduleList(
                          colorScheme,
                          jadwalList,
                          onEdit: _openForm,
                          onDelete: _delete,
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    return SkyHeader(
      includeStatusBar: false,
      child: Row(
        children: [
          IconButton(
            icon: const Icon(PhosphorIconsRegular.arrowLeft),
            color: AppColors.gownNavy,
            onPressed: () => context.go(AdminRoutePaths.dataAkademik),
            tooltip: 'Kembali',
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            'Daftar Jadwal',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(color: AppColors.gownNavy),
          ),
        ],
      ),
    );
  }

  Widget _buildRemoteBody(ColorScheme colorScheme) {
    final jadwalForSemester = _remoteJadwal
        .where((item) => item.semester == _appliedFilter.semester)
        .toList(growable: false);

    return RefreshIndicator(
      onRefresh: _refreshRemoteJadwal,
      child: _buildScheduleList(
        colorScheme,
        jadwalForSemester,
        isLoading: _isRemoteLoading,
        errorMessage: _remoteError,
        onEdit: _openForm,
        onDelete: _delete,
      ),
    );
  }

  Widget _buildScheduleList(
    ColorScheme colorScheme,
    List<JadwalKuliah> jadwalList, {
    bool isLoading = false,
    String? errorMessage,
    required void Function(JadwalKuliah) onEdit,
    required void Function(JadwalKuliah) onDelete,
  }) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
      children: [
        _buildFilterCard(colorScheme),
        const SizedBox(height: 16),
        if (isLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (errorMessage != null)
          _buildErrorState(colorScheme, errorMessage)
        else ...[
          Text(
            'Kelas ${_appliedFilter.kelas.nama} · Semester '
            '${_appliedFilter.semester.label} '
            '${_appliedFilter.tahunAjaran}',
            style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 12),
          ),
          const SizedBox(height: 8),
          if (jadwalList.isEmpty)
            _buildEmptyState(colorScheme)
          else
            for (final hari in HariKuliah.values)
              if (jadwalList.any((item) => item.hari == hari)) ...[
                _HariSection(
                  hari: hari,
                  jadwalList: jadwalList
                      .where((item) => item.hari == hari)
                      .toList(),
                  onEdit: onEdit,
                  onDelete: onDelete,
                ),
                const SizedBox(height: 10),
              ],
        ],
      ],
    );
  }

  Widget _buildErrorState(ColorScheme colorScheme, String message) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 32),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        children: [
          Icon(
            PhosphorIconsRegular.cloudSlash,
            size: 40,
            color: colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 13),
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: _refreshRemoteJadwal,
            icon: const Icon(PhosphorIconsRegular.arrowsClockwise, size: 18),
            label: const Text('Coba Lagi'),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterCard(ColorScheme colorScheme) {
    final tahunAjaranOptions = [
      for (final item in tahunAjaranRepository.getAll()) item.tahun,
    ];

    return JadwalSectionCard(
      icon: PhosphorIconsRegular.funnel,
      title: 'Filter Jadwal',
      isExpanded: _isFilterExpanded,
      onToggle: () => setState(() => _isFilterExpanded = !_isFilterExpanded),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const JadwalFieldLabel(label: 'Tahun Ajaran'),
                    JadwalDropdownField<String>(
                      value: _tahunAjaran,
                      items: tahunAjaranOptions,
                      itemLabel: (tahun) => tahun,
                      onChanged: (tahun) {
                        if (tahun != null) {
                          setState(() => _tahunAjaran = tahun);
                        }
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const JadwalFieldLabel(label: 'Semester'),
                    _SemesterSwitcher(
                      value: _semester,
                      onChanged: (semester) =>
                          setState(() => _semester = semester),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const JadwalFieldLabel(label: 'Tingkat'),
                    JadwalDropdownField<int>(
                      value: _tingkat,
                      items: JadwalMasterData.tingkat,
                      itemLabel: (tingkat) => '$tingkat',
                      onChanged: _changeTingkat,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const JadwalFieldLabel(label: 'Kelas'),
                    JadwalDropdownField<KelasKuliah>(
                      key: ValueKey('kelas-filter-$_tingkat'),
                      value: _kelas,
                      items: JadwalMasterData.kelasByTingkat(_tingkat),
                      itemLabel: (kelas) => kelas.nama,
                      onChanged: (kelas) {
                        if (kelas != null) setState(() => _kelas = kelas);
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 44,
            child: FilledButton.icon(
              onPressed: _applyFilter,
              icon: const Icon(PhosphorIconsRegular.magnifyingGlass, size: 20),
              label: const Text(
                'Tampilkan Jadwal',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: colorScheme.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(ColorScheme colorScheme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 32),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        children: [
          Icon(
            PhosphorIconsRegular.calendarX,
            size: 40,
            color: colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 10),
          Text(
            'Belum ada jadwal untuk filter ini.',
            textAlign: TextAlign.center,
            style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 13),
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: () => context.go(AdminRoutePaths.tambahJadwal),
            icon: const Icon(PhosphorIconsRegular.plus, size: 18),
            label: const Text('Tambah Jadwal Baru'),
          ),
        ],
      ),
    );
  }
}

class _SemesterSwitcher extends StatelessWidget {
  const _SemesterSwitcher({required this.value, required this.onChanged});

  final SemesterPeriode value;
  final ValueChanged<SemesterPeriode> onChanged;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      height: 50,
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: colorScheme.outline),
      ),
      padding: const EdgeInsets.all(3),
      child: Row(
        children: [
          for (final semester in SemesterPeriode.values)
            Expanded(
              child: Semantics(
                button: true,
                selected: semester == value,
                child: InkWell(
                  onTap: () => onChanged(semester),
                  borderRadius: BorderRadius.circular(8),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: semester == value
                          ? colorScheme.primary
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      semester.label,
                      style: TextStyle(
                        color: semester == value
                            ? colorScheme.onPrimary
                            : colorScheme.onSurface,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _HariSection extends StatelessWidget {
  const _HariSection({
    required this.hari,
    required this.jadwalList,
    required this.onEdit,
    required this.onDelete,
  });

  final HariKuliah hari;
  final List<JadwalKuliah> jadwalList;
  final void Function(JadwalKuliah) onEdit;
  final void Function(JadwalKuliah) onDelete;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: colorScheme.primaryContainer.withValues(alpha: 0.6),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Text(
              hari.label,
              style: TextStyle(
                color: colorScheme.onSurface,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          for (var index = 0; index < jadwalList.length; index++) ...[
            if (index > 0)
              Divider(height: 1, color: colorScheme.outlineVariant),
            _JadwalTile(
              jadwal: jadwalList[index],
              onEdit: () => onEdit(jadwalList[index]),
              onDelete: () => onDelete(jadwalList[index]),
            ),
          ],
        ],
      ),
    );
  }
}

class _JadwalTile extends StatelessWidget {
  const _JadwalTile({
    required this.jadwal,
    required this.onEdit,
    required this.onDelete,
  });

  final JadwalKuliah jadwal;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final mutedColor = colorScheme.onSurfaceVariant;

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  jadwal.mataKuliah.nama,
                  style: TextStyle(
                    color: colorScheme.onSurface,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                onPressed: onEdit,
                tooltip: 'Edit jadwal',
                icon: Icon(
                  PhosphorIconsRegular.pencilSimple,
                  size: 18,
                  color: colorScheme.primary,
                ),
                constraints: const BoxConstraints.tightFor(width: 36, height: 36),
                padding: EdgeInsets.zero,
                visualDensity: VisualDensity.compact,
              ),
              IconButton(
                onPressed: onDelete,
                tooltip: 'Hapus jadwal',
                icon: Icon(
                  PhosphorIconsRegular.trash,
                  size: 18,
                  color: colorScheme.error,
                ),
                constraints: const BoxConstraints.tightFor(width: 36, height: 36),
                padding: EdgeInsets.zero,
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(PhosphorIconsRegular.clock, size: 14, color: mutedColor),
              const SizedBox(width: 4),
              Text(
                jadwal.rentangWaktu,
                style: TextStyle(color: mutedColor, fontSize: 12),
              ),
              const SizedBox(width: 14),
              Icon(PhosphorIconsRegular.mapPin, size: 14, color: mutedColor),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  jadwal.ruangan.nama,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: mutedColor, fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            jadwal.dosen.nama,
            style: TextStyle(color: mutedColor, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
