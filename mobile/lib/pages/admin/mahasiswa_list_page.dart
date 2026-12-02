import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

import '../../data/admin/admin_auth_repository.dart';
import '../../data/admin/admin_master_data_service.dart';
import '../../data/admin/mahasiswa.dart';
import '../../routing/admin_route_paths.dart';
import '../../widgets/widgets.dart';
import 'edit_mahasiswa_page.dart';
import 'widgets/admin_list.dart';

/// Kelola data mahasiswa: daftar + pencarian + edit dan hapus.
/// Sengaja tidak menyediakan tombol tambah.
class MahasiswaListPage extends StatefulWidget {
  const MahasiswaListPage({super.key});

  @override
  State<MahasiswaListPage> createState() => _MahasiswaListPageState();
}

class _MahasiswaListPageState extends State<MahasiswaListPage> {
  final _searchController = TextEditingController();
  Timer? _debounce;
  List<AdminMahasiswa> _items = const [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), _load);
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final items = await adminMasterDataService.listMahasiswa(
        search: _searchController.text,
      );
      if (!mounted) return;
      setState(() {
        _items = items;
        _isLoading = false;
      });
    } on AdminRemoteApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = error.message;
      });
    }
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AdminRoutePaths.dataAkademik);
    }
  }

  Future<void> _openForm(AdminMahasiswa item) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => EditMahasiswaPage(initialItem: item)),
    );
    if (saved == true && mounted) await _load();
  }

  Future<void> _delete(AdminMahasiswa item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus mahasiswa?'),
        content: Text(
          'Data ${item.nama} (NIM ${item.nim}) akan dihapus, termasuk '
          'embedding wajah dan akun tertaut. Tindakan ini tidak dapat '
          'dikembalikan.',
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
      final message = await adminMasterDataService.deleteMahasiswa(item.nim);
      if (mounted) {
        _showSnackBar(message);
        await _load();
      }
    } on AdminRemoteApiException catch (error) {
      if (mounted) _showError(error.message);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SkyHeader(
              includeStatusBar: false,
              child: Row(
                children: [
                  IconButton(
                    onPressed: _back,
                    icon: const Icon(PhosphorIconsRegular.arrowLeft, size: 20),
                    color: AppColors.gownNavy,
                    tooltip: 'Kembali',
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      'Mahasiswa',
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(color: AppColors.gownNavy),
                    ),
                  ),
                  IconButton(
                    onPressed: _load,
                    icon: const Icon(PhosphorIconsRegular.arrowsClockwise),
                    color: AppColors.gownNavy,
                    tooltip: 'Muat ulang',
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.sm,
                AppSpacing.page,
                AppSpacing.xs,
              ),
              child: AdminSearchField(
                controller: _searchController,
                hintText: 'Cari nama atau NIM mahasiswa...',
              ),
            ),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _errorMessage != null
                  ? AppErrorState(message: _errorMessage!, onRetry: _load)
                  : _items.isEmpty
                  ? const AppEmptyState(
                      title: 'Tidak ada mahasiswa ditemukan.',
                      icon: PhosphorIconsRegular.usersThree,
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.page,
                        AppSpacing.xs,
                        AppSpacing.page,
                        AppSpacing.xxl,
                      ),
                      children: [
                        AdminListCard(
                          children: [
                            for (final item in _items)
                              AdminListRow(
                                icon: PhosphorIconsRegular.usersThree,
                                title: item.nama,
                                subtitle: [
                                  'NIM: ${item.nim}',
                                  item.kelasLabel,
                                  if (item.email != null) item.email!,
                                ].join(' · '),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      onPressed: () => _openForm(item),
                                      tooltip: 'Edit mahasiswa',
                                      icon: Icon(
                                        PhosphorIconsRegular.pencilSimple,
                                        color: colorScheme.primary,
                                      ),
                                    ),
                                    IconButton(
                                      onPressed: () => _delete(item),
                                      tooltip: 'Hapus mahasiswa',
                                      icon: Icon(
                                        PhosphorIconsRegular.trash,
                                        color: colorScheme.error,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
