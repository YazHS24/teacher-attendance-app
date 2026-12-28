import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

class CsvExportHelper {
  static Future<void> exportCsv({
    required BuildContext context,
    required String csvContent,
    required String fileName,
    required String shareTitle,
  }) async {
    final bytes = Uint8List.fromList(utf8.encode(csvContent));
    try {
      final result = await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              bytes,
              mimeType: 'text/csv',
              name: fileName,
            ),
          ],
          fileNameOverrides: [fileName],
          subject: shareTitle,
        ),
      );
      if (result.status == ShareResultStatus.unavailable && context.mounted) {
        await Clipboard.setData(ClipboardData(text: csvContent));
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Share sheet unavailable here; CSV copied to clipboard ($fileName).',
              ),
            ),
          );
        }
      }
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: csvContent));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('CSV report copied to clipboard ($fileName).'),
          ),
        );
      }
    }
  }
}
