import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Configure these values from your Supabase project before using QR upload.
/// Create a PRIVATE Storage bucket named `todo-pdfs`.
class PdfLinkService {
  static const String supabaseUrl = 'YOUR_SUPABASE_URL';
  static const String supabaseAnonKey = 'YOUR_SUPABASE_ANON_KEY';
  static const String bucket = 'todo-pdfs';

  static bool get isConfigured =>
      supabaseUrl.startsWith('https://') &&
      !supabaseAnonKey.startsWith('YOUR_') &&
      supabaseAnonKey.isNotEmpty;

  static Future<String> uploadAndCreateLink(Uint8List pdfBytes) async {
    if (!isConfigured) {
      throw Exception(
        'Для QR-кода сначала настройте Supabase URL и anon key в '
        'lib/services/pdf_link_service.dart.',
      );
    }

    final client = SupabaseClient(supabaseUrl, supabaseAnonKey);
    final path = 'exports/todos_${DateTime.now().millisecondsSinceEpoch}.pdf';
    await client.storage.from(bucket).uploadBinary(
          path,
          pdfBytes,
          fileOptions: const FileOptions(
            contentType: 'application/pdf',
            upsert: true,
          ),
        );
    // The link remains valid for seven days.
    return client.storage.from(bucket).createSignedUrl(path, 60 * 60 * 24 * 7);
  }
}
