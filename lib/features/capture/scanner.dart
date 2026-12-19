import 'package:cunning_document_scanner/cunning_document_scanner.dart';

import '../../core/api.dart';

/// The server accepts at most 8 pages per copy.
const maxPages = 8;

/// Opens the phone's document scanner: it finds the edges of the sheet,
/// straightens it and takes several pages in a row. Empty when cancelled.
Future<List<String>> scanPages() async {
  try {
    final result = await CunningDocumentScanner.scanDocuments(
      noOfPages: maxPages,
      scannerSource: .cameraAndGallery,
    );
    return result?.images ?? const [];
  } on CunningDocumentScannerException catch (e) {
    throw ApiException(
      e.code == 'permission_denied'
          ? 'Autorisez l’appareil photo dans les réglages du téléphone.'
          : 'L’appareil photo n’a pas pu s’ouvrir. Réessayez.',
    );
  }
}
