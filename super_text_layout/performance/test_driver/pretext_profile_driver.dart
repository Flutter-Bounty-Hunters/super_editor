import 'dart:convert';
import 'dart:io';
import 'package:integration_test/integration_test_driver.dart';

Future<void> main() => integrationDriver(
    timeout: const Duration(minutes: 12),
    writeResponseOnFailure: true,
    responseDataCallback: (data) async {
      final output = File(Platform.environment['FLOW_BENCHMARK_OUTPUT'] ??
          'build/profile/pretext-response.json');
      await output.parent.create(recursive: true);
      await output
          .writeAsString(const JsonEncoder.withIndent('  ').convert(data));
    });
