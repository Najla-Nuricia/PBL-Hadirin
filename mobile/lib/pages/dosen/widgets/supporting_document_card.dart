import 'package:flutter/material.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

import '../../../data/api_config.dart';
import '../../../data/dosen/dummy_lecturer_auth_repository.dart';
import '../../../models/dosen/student_attendance.dart';
import '../../../widgets/widgets.dart';

/// Baris dokumen pendukung, dipasang di dalam kartu pengajuan.
class SupportingDocumentCard extends StatelessWidget {
  const SupportingDocumentCard({
    super.key,
    required this.document,
    this.onView,
  });

  final SupportingDocument document;

  /// Membuka dokumen. Tanpa aksi, tombol lihat tampil nonaktif.
  final VoidCallback? onView;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final fileName = document.fileName.trim();
    final caption = [
      if (fileName.isNotEmpty) 'Dokumen Pendukung',
      if (document.sizeLabel.isNotEmpty) document.sizeLabel,
    ].join(' · ');
    final imageUri = document.isImage
        ? _documentUri(document.previewUrl ?? document.path)
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.xs,
            AppSpacing.xs,
          ),
          decoration: const BoxDecoration(
            color: AppColors.surfaceInset,
            borderRadius: AppRadius.control,
          ),
          child: Row(
            children: [
              const Icon(
                PhosphorIconsRegular.fileText,
                color: AppColors.inkMuted,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      fileName.isEmpty ? 'Dokumen Pendukung' : fileName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleSmall,
                    ),
                    if (caption.isNotEmpty)
                      Text(
                        caption,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodySmall?.tabular.copyWith(
                          color: AppColors.inkFaint,
                        ),
                      ),
                  ],
                ),
              ),
              if (!document.isImage)
                IconButton(
                  tooltip: 'Buka dokumen',
                  onPressed: onView,
                  color: scheme.primary,
                  icon: const Icon(PhosphorIconsRegular.eye),
                ),
            ],
          ),
        ),
        if (document.isImage) ...[
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: AppRadius.control,
            child: ColoredBox(
              color: AppColors.surfaceInset,
              child: SizedBox(
                height: 240,
                width: double.infinity,
                child: imageUri == null
                    ? const Center(child: Text('Tautan gambar tidak tersedia.'))
                    : Image.network(
                        imageUri.toString(),
                        headers: _documentHeaders(imageUri),
                        fit: BoxFit.contain,
                        loadingBuilder: (context, child, progress) {
                          if (progress == null) return child;
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        },
                        errorBuilder: (_, _, _) => const Center(
                          child: Padding(
                            padding: EdgeInsets.all(AppSpacing.md),
                            child: Text('Gambar surat gagal dimuat.'),
                          ),
                        ),
                      ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

Uri? _documentUri(String? rawUrl) {
  if (rawUrl == null || rawUrl.trim().isEmpty) return null;
  final parsed = Uri.tryParse(rawUrl.trim());
  if (parsed == null) return null;
  final uri = parsed.hasScheme
      ? parsed
      : Uri.parse(ApiConfig.baseUrl).resolve(rawUrl.trim());
  return uri.scheme == 'http' || uri.scheme == 'https' ? uri : null;
}

Map<String, String> _documentHeaders(Uri uri) {
  final apiHost = Uri.parse(ApiConfig.baseUrl).host;
  final accessToken = lecturerAuthRepository.currentAccessToken;
  if (uri.host == apiHost && accessToken != null) {
    return {'Authorization': 'Bearer $accessToken'};
  }
  return const {};
}
