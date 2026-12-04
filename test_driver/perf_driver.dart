import 'package:integration_test/integration_test_driver.dart';

/// Writes each `watchPerformance` report from
/// `integration_test/glass_scroll_perf_test.dart` to
/// `build/<reportKey>.json` (frame build/raster percentiles and missed-frame
/// counts).
Future<void> main() {
  return integrationDriver(
    responseDataCallback: (data) async {
      if (data == null) return;
      for (final entry in data.entries) {
        await writeResponseData(
          entry.value as Map<String, dynamic>,
          testOutputFilename: entry.key,
          destinationDirectory: 'build',
        );
      }
    },
  );
}
