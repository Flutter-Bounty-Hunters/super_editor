// ignore_for_file: avoid_print
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:args/args.dart';
import 'package:path/path.dart' as p;
import 'main_profile_macos.dart' show canonicalProfilePath, validateProfileHost;

Future<String> command(String executable, List<String> args) async {
  final result = await Process.run(executable, args);
  if (result.exitCode != 0) {
    throw ProcessException(
        executable, args, '${result.stderr}', result.exitCode);
  }
  return (result.stdout as String).trim();
}

Future<void> main(List<String> arguments) async {
  final parser = ArgParser()
    ..addFlag('help', abbr: 'h', negatable: false)
    ..addFlag('reverse',
        negatable: false, help: 'Reverse engine order to check order effects.')
    ..addOption('flutter', defaultsTo: 'flutter')
    ..addOption('samples', defaultsTo: '30')
    ..addOption('engine', defaultsTo: 'all', allowed: [
      'all',
      'flow',
      'flutter_pretext_cold',
      'flutter_pretext_warm',
      'pretext_flutter_cold',
      'pretext_flutter_warm'
    ])
    ..addOption('fixture', defaultsTo: 'all', allowed: [
      'all',
      'long_prose',
      'test_boxes_text_only',
      'demo_buttons_text_only',
      'unique_prose_text_only',
      'decorated_code_text_only'
    ])
    ..addFlag('include-large-flow',
        negatable: false,
        help:
            'Include continuous 10k Flow controls in combined runs; external watchdog still applies.')
    ..addOption('stall-seconds',
        defaultsTo: '10',
        help:
            'External watchdog: stop native app after this many seconds without cycle progress.')
    ..addOption('output', defaultsTo: 'build/profile/pretext-comparison.json')
    ..addOption('host-directory');
  final args = parser.parse(arguments);
  if (args['help'] as bool) {
    print(parser.usage);
    return;
  }
  if (args.rest.isNotEmpty) {
    throw const FormatException('Unexpected positional arguments');
  }
  final samples = int.tryParse(args['samples'] as String);
  if (samples == null || samples < 1) {
    throw const FormatException('Positive sample count required');
  }
  final stallSeconds = int.tryParse(args['stall-seconds'] as String);
  if (stallSeconds == null || stallSeconds < 2 || stallSeconds > 60) {
    throw const FormatException('Stall timeout must be 2–60 seconds');
  }
  final root =
      File.fromUri(Platform.script).parent.parent.resolveSymbolicLinksSync();
  final output = canonicalProfilePath(args['output'] as String);
  final flutter = args['flutter'] as String;
  final temporary = args['host-directory'] == null;
  final host = temporary
      ? (await Directory.systemTemp.createTemp('pretext-profile-'))
          .resolveSymbolicLinksSync()
      : canonicalProfilePath(args['host-directory'] as String);
  validateProfileHost(host, root);
  final hostMetadata = <String, Object>{
    'cpu': await command('sysctl', ['-n', 'machdep.cpu.brand_string']),
    'architecture': await command('uname', ['-m']),
    'macOS': await command('sw_vers', ['-productVersion']),
    'physicalCores':
        int.parse(await command('sysctl', ['-n', 'hw.physicalcpu'])),
    'memoryBytes': int.parse(await command('sysctl', ['-n', 'hw.memsize'])),
    'flutter': jsonDecode(await command(flutter, ['--version', '--machine']))
        as Object,
  };
  Process? child;
  StreamSubscription<ProcessSignal>? interrupt, terminate;
  var finished = false;
  IOSink? log;
  Timer? watchdog;
  var stalled = false;
  var lastProgress = 'not started';
  try {
    await command(flutter, [
      'create',
      '--platforms=macos',
      '--project-name=flow_profile_host',
      '--no-pub',
      host
    ]);
    await File(p.join(host, 'pubspec.yaml'))
        .writeAsString("""name: flow_profile_host
publish_to: none
environment:
  sdk: '>=3.4.0 <4.0.0'
dependencies:
  flutter:
    sdk: flutter
  performance:
    path: ${jsonEncode(root)}
dev_dependencies:
  integration_test:
    sdk: flutter
  flutter_test:
    sdk: flutter
flutter:
  uses-material-design: true
""");
    await File(p.join(host, 'lib/main.dart')).writeAsString(
        "import 'package:performance/main_pretext_comparison.dart' as demo;\nvoid main() => demo.main();\n");
    for (final relative in [
      'integration_test/pretext_comparison_test.dart',
      'test_driver/pretext_profile_driver.dart'
    ]) {
      final target = File(p.join(host, relative));
      await target.parent.create(recursive: true);
      await File(p.join(root, relative)).copy(target.path);
    }
    final response = p.setExtension(output, '.integration-response.json');
    await File(output).parent.create(recursive: true);
    for (final path in [output, response]) {
      if (File(path).existsSync()) await File(path).delete();
    }
    log = File(p.setExtension(output, '.log')).openWrite();
    child = await Process.start(
        flutter,
        [
          'drive',
          '--profile',
          '-d',
          'macos',
          '--driver=test_driver/pretext_profile_driver.dart',
          '--target=integration_test/pretext_comparison_test.dart',
          '--dart-define=INTEGRATION_TEST_SHOULD_REPORT_RESULTS_TO_NATIVE=false',
          '--dart-define=FLOW_BENCHMARK_FONT_ASSET=packages/performance/assets/fonts/Roboto-Regular.ttf',
          '--dart-define=PRETEXT_COMPARISON_SAMPLES=$samples',
          '--dart-define=PRETEXT_COMPARISON_ENGINE=${args['engine']}',
          '--dart-define=PRETEXT_COMPARISON_FIXTURE=${args['fixture']}',
          '--dart-define=PRETEXT_COMPARISON_LARGE_FLOW=${args['include-large-flow']}',
          '--dart-define=PRETEXT_COMPARISON_REVERSE=${args['reverse']}',
        ],
        workingDirectory: host,
        environment: {'FLOW_BENCHMARK_OUTPUT': response});
    final process = child;
    interrupt = ProcessSignal.sigint
        .watch()
        .listen((_) => process.kill(ProcessSignal.sigint));
    terminate = ProcessSignal.sigterm
        .watch()
        .listen((_) => process.kill(ProcessSignal.sigterm));
    final streams = Future.wait([
      process.stdout
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .forEach((line) {
        log!.writeln(line);
        if (line.contains('PRETEXT_PROGRESS ')) {
          lastProgress = line.substring(line.indexOf('PRETEXT_PROGRESS '));
          print(lastProgress);
          watchdog?.cancel();
          watchdog = Timer(Duration(seconds: stallSeconds), () {
            stalled = true;
            print('Stopping stalled benchmark: $lastProgress');
            stopComparisonApp(host);
            process.kill(ProcessSignal.sigint);
          });
        }
      }),
      process.stderr.forEach(log.add),
    ]);
    final code = await process.exitCode.timeout(const Duration(minutes: 15));
    finished = true;
    await streams;
    watchdog?.cancel();
    if (stalled) {
      await File(output)
          .writeAsString('${const JsonEncoder.withIndent('  ').convert({
            'schemaVersion': 1,
            'status': 'timed_out',
            'stallSeconds': stallSeconds,
            'lastProgress': lastProgress,
            'host': hostMetadata
          })}\n');
      throw StateError(
          'Native benchmark stopped by external watchdog; see $output');
    }
    if (!File(response).existsSync()) {
      throw StateError(
          'No comparison response (exit $code); inspect ${p.setExtension(output, '.log')}');
    }
    final report =
        jsonDecode(await File(response).readAsString()) as Map<String, dynamic>;
    final result = report['benchmark'];
    if (result is! Map<String, dynamic>) {
      throw StateError('No benchmark result; inspect the log');
    }
    result['host'] = hostMetadata;
    await File(output).writeAsString(
        '${const JsonEncoder.withIndent('  ').convert(result)}\n');
    print('Saved $output');
    if (code != 0) throw StateError('Comparison test failed (exit $code)');
    print(
        'Recorded comparison only; existing Flow regression budgets remain separate.');
  } finally {
    watchdog?.cancel();
    await stopComparisonApp(host);
    await interrupt?.cancel();
    await terminate?.cancel();
    if (child != null && !finished) {
      child.kill(ProcessSignal.sigterm);
      try {
        await child.exitCode.timeout(const Duration(seconds: 15));
      } on TimeoutException {
        child.kill(ProcessSignal.sigkill);
        await child.exitCode;
      }
    }
    await log?.close();
    if (temporary && Directory(host).existsSync()) {
      await Directory(host).delete(recursive: true);
    }
  }
}

/// Kill only the native executable inside this disposable comparison host.
Future<void> stopComparisonApp(String host) async {
  final executable = p.join(host,
      'build/macos/Build/Products/Profile/flow_profile_host.app/Contents/MacOS/flow_profile_host');
  final processes = await Process.run('ps', ['-axo', 'pid=,command=']);
  for (final line in (processes.stdout as String).split('\n')) {
    final match = RegExp(r'^\s*(\d+)\s+(.+)$').firstMatch(line);
    if (match == null) continue;
    final command = match.group(2)!;
    if (command == executable || command.startsWith('$executable ')) {
      Process.killPid(int.parse(match.group(1)!), ProcessSignal.sigterm);
    }
  }
}
