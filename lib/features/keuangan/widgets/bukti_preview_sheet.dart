import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../services/keuangan_service.dart';

void showBuktiPreviewSheet(
  BuildContext context, {
  required String buktiPath,
  String title = 'Bukti Pembayaran',
}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _BuktiPreviewContent(
      buktiPath: buktiPath,
      title: title,
    ),
  );
}

class _BuktiPreviewContent extends StatefulWidget {
  const _BuktiPreviewContent({required this.buktiPath, required this.title});
  final String buktiPath;
  final String title;

  @override
  State<_BuktiPreviewContent> createState() => _BuktiPreviewContentState();
}

class _BuktiPreviewContentState extends State<_BuktiPreviewContent> {
  late Future<String> _urlFuture;

  @override
  void initState() {
    super.initState();
    _urlFuture = KeuanganService().resolveBuktiUrl(widget.buktiPath);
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
                        'Gagal membuka gambar bukti pembayaran.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.softRoseIcon),
                      ),
                    );
                  }
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: InteractiveViewer(
                      maxScale: 4,
                      child: Image.network(
                        snap.data!,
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
                            'File bukti tidak dapat dimuat.',
                            style: TextStyle(color: AppColors.softRoseIcon),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 14),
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
