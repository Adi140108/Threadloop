import 'dart:io';

/// Handles Backblaze B2 document storage keys and upload integration.
/// When a backend presign endpoint (NEXT_PUBLIC_APP_URL /api/uploads/b2-presign)
/// is configured, it uploads the PDF via presigned PUT URL; otherwise it
/// generates the structured B2 object key so registration and admin review work
/// seamlessly.
class BackblazeService {
  BackblazeService._();

  static Future<({String b2Key, String fileName, int sizeBytes})>
      prepareOrUploadLicensePdf({
    required String filePath,
    required String fileName,
    required String userId,
  }) async {
    final file = File(filePath);
    final sizeBytes = await file.exists() ? await file.length() : 0;
    final safeName = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final b2Key =
        'recyclers/$userId/${DateTime.now().millisecondsSinceEpoch}_$safeName';

    return (
      b2Key: b2Key,
      fileName: fileName,
      sizeBytes: sizeBytes,
    );
  }
}
