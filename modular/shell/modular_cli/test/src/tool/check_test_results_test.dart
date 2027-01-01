import 'package:test/test.dart';

import '../../../tool/check_test_results.dart';

void main() {
  group('test result guard', () {
    test('counts visible passing tests and ignores hidden suite events', () {
      const events = [
        '{"type":"testDone","hidden":true,"skipped":false,"result":"success"}',
        '{"type":"testDone","hidden":false,"skipped":false,"result":"success"}',
        '{"type":"testDone","hidden":false,"skipped":false,"result":"success"}',
        '{"type":"done","success":true}',
      ];

      expect(countExecutedTests(events), 2);
    });

    test('rejects zero-test runs', () {
      const events = ['{"type":"done","success":true}'];

      expect(() => countExecutedTests(events), throwsFormatException);
    });

    test('ignores hidden tests when deciding zero-test runs', () {
      const events = [
        '{"type":"testDone","hidden":true,"skipped":false,"result":"success"}',
        '{"type":"done","success":true}',
      ];

      expect(() => countExecutedTests(events), throwsFormatException);
    });

    test('rejects skipped tests', () {
      const events = [
        '{"type":"testDone","hidden":false,"skipped":false,"result":"success"}',
        '{"type":"testDone","hidden":false,"skipped":true,"result":"success"}',
        '{"type":"done","success":true}',
      ];

      expect(() => countExecutedTests(events), throwsFormatException);
    });

    test('rejects failed tests', () {
      const events = [
        '{"type":"testDone","hidden":false,"skipped":false,"result":"failure"}',
        '{"type":"done","success":true}',
      ];

      expect(() => countExecutedTests(events), throwsFormatException);
    });

    test('rejects output without a successful completion event', () {
      const events = [
        '{"type":"testDone","hidden":false,"skipped":false,"result":"success"}',
        '{"type":"done","success":false}',
      ];

      expect(() => countExecutedTests(events), throwsFormatException);
    });

    test('rejects malformed JSON and non-object events', () {
      const malformed = ['not json', '{"type":"done","success":true}'];
      const nonObject = ['[1,2,3]', '{"type":"done","success":true}'];

      expect(() => countExecutedTests(malformed), throwsFormatException);
      expect(() => countExecutedTests(nonObject), throwsFormatException);
    });
  });
}
