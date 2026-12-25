import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_colors.dart';
import '../../../services/surat_service.dart';

void showSuratFileSheet(
  BuildContext context, {
  required String bucket,
  required String filePath,
  required String title,
}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _SuratFileSheet(
      bucket: bucket,
      filePath: filePath,
      title: title,
    ),
  );
}

class _SuratFileSheet extends StatefulWidget {
  const _SuratFileSheet({
    required this.bucket,
    required this.filePath,
    required this.title,
  });

  final String bucket;
  final String filePath;
  final String title;

  @override
  State<_SuratFileSheet> createState() => _SuratFileSheetState();
}

class _SuratFileSheetState extends State<_SuratFileSheet> {
  late Future<String> _urlFuture;

  bool get _isPdf => widget.filePath.toLowerCase().split('?').first.endsWith('.pdf');

  @override
  void initState() {
    super.initState();
    _urlFuture = SuratService().resolveSignedUrl(
      bucket: widget.bucket,
      rawPath: widget.filePath,
    );
  }

  Future<void> _copyLink(String url) async {
    await Clipboard.setData(ClipboardData(text: url));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Link unduhan disalin (berlaku 1 jam). Tempel di browser.'),
        backgroundColor: AppColors.tealDark,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final maxH = MediaQuery.of(context).size.height * 0.78;
    return SafeArea(
      child: Container(
        constraints: BoxConstraints(maxHeight: maxH),
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              widget.title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            Flexible(
              child: FutureBuilder<String>(
                future: _urlFuture,
                builder: (_, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.all(40),
                      child: CircularProgressIndicator(),
                    );
                  }
                  if (snap.hasError || !snap.hasData) {
                    return const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Gagal membuka dokumen. Pastikan izin akses tersedia.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.softRoseIcon),
                      ),
                    );
                  }
                  final url = snap.data!;
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_isPdf)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(22),
                          decoration: BoxDecoration(
                            color: AppColors.softBlueBg,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Column(
                            children: [
                              Icon(Icons.picture_as_pdf_rounded, size: 48, color: AppColors.softRoseIcon),
                              SizedBox(height: 8),
                              Text(
                                'Dokumen berformat PDF.\nSalin link di bawah lalu buka di browser untuk melihat atau mengunduhnya.',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary, height: 1.4),
                              ),
                            ],
                          ),
                        )
                      else
                        Flexible(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: InteractiveViewer(
                              maxScale: 4,
                              child: Image.network(
                                url,
                                fit: BoxFit.contain,
                                loadingBuilder: (_, child, prog) => prog == null
                                    ? child
                                    : const Padding(
                                        padding: EdgeInsets.all(40),
                                        child: CircularProgressIndicator(),
                                      ),
                                errorBuilder: (_, __, ___) => const Padding(
                                  padding: EdgeInsets.all(24),
                                  child: Text(
                                    'File gambar tidak dapat ditampilkan.',
                                    style: TextStyle(color: AppColors.softRoseIcon),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () => _copyLink(url),
                        style: OutlinedButton.styleFrom(minimumSize: const Size(double.infinity, 44)),
                        icon: const Icon(Icons.link_rounded, size: 18),
                        label: const Text('Salin Link Unduhan (1 Jam)'),
                      ),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Tutup'),
            ),
          ],
        ),
      ),
    );
  }
}
