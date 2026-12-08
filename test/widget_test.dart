import 'package:audiomind/data/services/cloud_book_downloader_service.dart';
import 'package:audiomind/data/services/tts_synthesis_service.dart';
import 'package:audiomind/domain/models/chapter_item.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CloudBookDownloaderService security & URL normalization', () {
    test('extracts Google Drive ID and uses direct confirm=t download URL', () {
      const shareUrl = 'https://drive.google.com/file/d/1AbCdEfGhIjKlMnOpQrStUvWxYz/view?usp=sharing';
      expect(
        CloudBookDownloaderService.extractGoogleDriveId(shareUrl),
        '1AbCdEfGhIjKlMnOpQrStUvWxYz',
      );
      expect(
        CloudBookDownloaderService.buildDownloadUrl(shareUrl),
        'https://drive.usercontent.google.com/download?id=1AbCdEfGhIjKlMnOpQrStUvWxYz&export=download&confirm=t',
      );
    });

    test('sanitizes filenames against path traversal attacks', () {
      expect(
        CloudBookDownloaderService.sanitizeFileName('../../etc/passwd'),
        'passwd',
      );
      expect(
        CloudBookDownloaderService.sanitizeFileName(r'..\..\windows\system32\book.pdf'),
        'book.pdf',
      );
      expect(
        CloudBookDownloaderService.sanitizeFileName('..'),
        'libro.pdf',
      );
    });

    test('rejects unsafe schemes and private/localhost SSRF targets', () {
      expect(
        () => CloudBookDownloaderService.validateDownloadUri('file:///etc/passwd'),
        throwsException,
      );
      expect(
        () => CloudBookDownloaderService.validateDownloadUri('http://127.0.0.1:8090/tts'),
        throwsException,
      );
      expect(
        () => CloudBookDownloaderService.validateDownloadUri('http://192.168.1.10/book.pdf'),
        throwsException,
      );
      expect(
        CloudBookDownloaderService.validateDownloadUri('https://drive.usercontent.google.com/download?id=123').host,
        'drive.usercontent.google.com',
      );
    });
  });

  group('TtsSynthesisService cache key generation', () {
    test('generates deterministic segment keys with and without text hash', () {
      final tts = TtsSynthesisService();
      final ch = ChapterItem(
        id: 1,
        title: 'Capítulo 1',
        subtitle: 'Págs. 1-5',
        durationText: '3 min',
        textContent: 'Hola mundo de prueba.',
      );

      final k1 = tts.segmentKeyId('book_1', ch, 0, 'es-MX-JorgeNeural', text: 'Hola mundo');
      final k2 = tts.segmentKeyId('book_1', ch, 0, 'es-MX-JorgeNeural', text: '  hola   mundo ');
      final kEn = tts.segmentKeyId('book_1', ch, 0, 'en-US-GuyNeural', text: 'Hello world');

      expect(k1, equals(k2));
      expect(k1, isNot(equals(kEn)));
      expect(k1.contains('_es_h'), isTrue);
      expect(kEn.contains('_en_h'), isTrue);
    });
  });
}
