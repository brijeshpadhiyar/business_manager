import 'package:business_manager/core/platform/platform_env.dart';

/// Below this many input records, a calculation runs inline: starting an
/// isolate and copying the data to it costs a few milliseconds, which is
/// more than the calculation itself on small datasets.
const int kHeavyComputeThreshold = 1500;

/// Runs [computation] on a background isolate when [workSize] (for example
/// the number of stock movements) is large enough for it to matter, and
/// inline otherwise.
///
/// [computation] must only capture plain data (never a repository or a
/// database connection), because it may be sent to another isolate.
Future<T> runHeavyCompute<T>(
  int workSize,
  T Function() computation, {
  int threshold = kHeavyComputeThreshold,
}) {
  if (workSize < threshold) return Future<T>.sync(computation);
  return runComputeIsolate(computation);
}
