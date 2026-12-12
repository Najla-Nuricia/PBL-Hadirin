import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/admin/admin_auth_repository.dart';
import '../../data/admin/admin_master_data_service.dart';
import '../../data/admin/mahasiswa.dart';
import '../../data/admin/kelas.dart';
import '../../data/admin/tahun_ajaran.dart';
import '../../routing/admin_route_paths.dart';
import '../../widgets/widgets.dart';
import 'widgets/admin_scaffold.dart';
import 'widgets/labeled_fields.dart';

/// Form edit data mahasiswa. NIM bersifat tetap; kelas bisa diganti.
class EditMahasiswaPage extends StatefulWidget {
  const EditMahasiswaPage({required this.initialItem, this.service, super.key});

  final AdminMahasiswa initialItem;
  final AdminMasterDataService? service;

  @override
  State<EditMahasiswaPage> createState() => _EditMahasiswaPageState();
}

class _EditMahasiswaPageState extends State<EditMahasiswaPage> {
  AdminMasterDataService get _service =>
      widget.service ?? adminMasterDataService;
  final _formKey = GlobalKey<FormState>();
  final _nimController = TextEditingController();
  final _namaController = TextEditingController();
  final _emailController = TextEditingController();
  final _noHpController = TextEditingController();

  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  List<({String id, String label})> _kelasOptions = const [];
  String? _selectedKelasId;
  bool _isKelasLoading = true;
  String? _kelasError;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final item = widget.initialItem;
    _nimController.text = item.nim;
    _namaController.text = item.nama;
    _emailController.text = item.email ?? '';
    _noHpController.text = item.noHp ?? '';
    _selectedKelasId = item.kelasId;
    _loadKelas();
  }

  @override
  void dispose() {
    _nimController.dispose();
    _namaController.dispose();
    _emailController.dispose();
    _noHpController.dispose();
    super.dispose();
  }

  Future<void> _loadKelas() async {
    try {
      final years = await _service.listTahunAjaran();
      final activeYears = years.where(
        (year) => year.status == TahunAjaranStatus.aktif,
      );
      final rows = activeYears.isEmpty
          ? <Kelas>[]
          : await _service.listKelasMaster(tahunAjaranId: activeYears.first.id);
      if (!mounted) return;
      final options = rows
          .map(
            (row) =>
                (id: row.id, label: '${row.nama} (${row.tahunAjaranLabel})'),
          )
          .where((option) => option.id.isNotEmpty)
          .toList();
      final currentId = _selectedKelasId;
      if (currentId != null &&
          currentId.isNotEmpty &&
          !options.any((option) => option.id == currentId)) {
        _selectedKelasId = null;
      }
      setState(() {
        _kelasOptions = options;
        _isKelasLoading = false;
      });
    } on AdminRemoteApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _isKelasLoading = false;
        _kelasError = error.message;
      });
    }
  }

  void _back() {
    if (context.canPop()) {
      context.pop(false);
    } else {
      context.go(AdminRoutePaths.mahasiswa);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      await _service.updateMahasiswa(
        nim: widget.initialItem.nim,
        nama: _namaController.text,
        email: _emailController.text,
        noHp: _noHpController.text,
        kelasId: _selectedKelasId,
      );
    } on AdminRemoteApiException catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      _showError(error.message);
      return;
    }
    if (!mounted) return;
    setState(() => _isSaving = false);
    _showSnackBar('Data mahasiswa berhasil diperbarui.');
    if (context.canPop()) {
      context.pop(true);
    } else {
      context.go(AdminRoutePaths.mahasiswa);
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
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  Widget _buildKelasField() {
    if (_isKelasLoading) {
      return AdminLabeledField(
        label: 'Kelas',
        child: const Padding(
          padding: EdgeInsets.symmetric(vertical: 14),
          child: Center(
            child: SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        ),
      );
    }
    if (_kelasOptions.isEmpty) {
      return AdminLabeledField(
        label: 'Kelas',
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text(
            _kelasError ?? 'Daftar kelas belum tersedia.',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: Theme.of(context).colorScheme.error),
          ),
        ),
      );
    }
    return LabeledDropdown(
      label: 'Kelas',
      value: _selectedKelasId,
      items: _kelasOptions.map((option) => option.id).toList(),
      itemLabels: {for (final option in _kelasOptions) option.id: option.label},
      onChanged: (value) => setState(() => _selectedKelasId = value),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AdminFormScaffold(
      title: 'Edit Mahasiswa',
      onBack: _back,
      onSave: _save,
      isSaving: _isSaving,
      form: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: AppSpacing.md),
            LabeledTextField(
              label: 'NIM',
              controller: _nimController,
              enabled: false,
              helper: 'NIM tidak dapat diubah saat mengedit data.',
            ),
            const SizedBox(height: AppSpacing.lg),
            LabeledTextField(
              label: 'Nama Mahasiswa',
              required: true,
              controller: _namaController,
              hint: 'Nama lengkap mahasiswa',
              validator: (value) {
                final nama = (value ?? '').trim();
                if (nama.isEmpty) return 'Nama mahasiswa wajib diisi';
                if (nama.length < 2 || nama.length > 120) {
                  return 'Nama mahasiswa harus 2–120 karakter';
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildKelasField(),
            if (!_isKelasLoading && _selectedKelasId == null)
              Text(
                'Kelas saat ini: ${widget.initialItem.kelasLabel}. Pilih kelas baru jika ingin memindahkan mahasiswa.',
              ),
            const SizedBox(height: AppSpacing.lg),
            LabeledTextField(
              label: 'Email',
              controller: _emailController,
              hint: 'mahasiswa@polinema.ac.id',
              helper: 'Opsional. Kosongkan jika tidak ingin diubah.',
              validator: (value) {
                final email = (value ?? '').trim();
                if (email.isEmpty) return null;
                return _emailPattern.hasMatch(email)
                    ? null
                    : 'Email tidak valid';
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            LabeledTextField(
              label: 'No. HP',
              controller: _noHpController,
              hint: '081234567890',
              numeric: true,
              helper: 'Opsional. Kosongkan jika tidak ingin diubah.',
              validator: (value) {
                final noHp = (value ?? '').trim();
                if (noHp.isEmpty) return null;
                if (noHp.length < 8 || noHp.length > 20) {
                  return 'No. HP harus 8–20 digit';
                }
                return null;
              },
            ),
          ],
        ),
      ),
    );
  }
}
