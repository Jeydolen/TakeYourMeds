import 'package:flutter_test/flutter_test.dart';
import 'package:take_your_meds/common/export_service.dart';

void main() {
  group('ExportService.sanitizeFileName', () {
    test('replaces characters forbidden on Windows and Linux', () {
      expect(
        ExportService.sanitizeFileName('sum:mary<>"/\\|?*'),
        'sum-mary--------',
      );
    });

    test('replaces whitespace and strips trailing dots and spaces', () {
      expect(ExportService.sanitizeFileName('my summary . '), 'my_summary');
    });

    test('prefixes Windows reserved names', () {
      expect(ExportService.sanitizeFileName('CON'), '_CON');
      expect(ExportService.sanitizeFileName('com1.json'), '_com1.json');
    });

    test('falls back to a non-empty name', () {
      expect(ExportService.sanitizeFileName('...'), 'export');
    });
  });

  group('ExportService.summaryFileName', () {
    test('has no Windows-invalid characters and keeps the extension', () {
      final fileName = ExportService.summaryFileName(
        'csv',
        time: DateTime(2026, 12, 25, 13, 4, 5),
      );
      expect(fileName, '2026-12-25_13-04-05.000_summary.csv');
      expect(RegExp(r'[<>:"/\\|?*\s]').hasMatch(fileName), isFalse);
    });
  });

  group('ExportResult', () {
    test('carries fallback flags for saved files', () {
      const result = ExportResult.saved(
        path: '/tmp/file.json',
        usedFallback: true,
        shareFallback: true,
      );
      expect(result.outcome, ExportOutcome.saved);
      expect(result.path, '/tmp/file.json');
      expect(result.usedFallback, isTrue);
      expect(result.shareFallback, isTrue);
    });
  });
}
