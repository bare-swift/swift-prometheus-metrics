// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
// Copyright (c) 2026 The bare-swift Project Authors.

/// Configuration for ``PrometheusMetricsFactory``.
///
/// Customise default histogram and timer buckets. v0.1 has two knobs;
/// per-metric configuration is deferred.
public struct Configuration: Sendable {
    /// Buckets used for `Recorder(aggregate: true)` (general histogram).
    /// Default: Prometheus standard buckets (5ms → 10s, log-spaced).
    public var defaultHistogramBuckets: [Double]

    /// Buckets used for `Timer` (in seconds — `recordNanoseconds(_:)` is
    /// divided by 1e9 before observation). Default: 5ms → 10s, time-shaped.
    public var defaultTimerBuckets: [Double]

    public init(
        defaultHistogramBuckets: [Double] = Configuration.defaultHistogramBuckets,
        defaultTimerBuckets: [Double] = Configuration.defaultTimerBuckets
    ) {
        self.defaultHistogramBuckets = defaultHistogramBuckets
        self.defaultTimerBuckets = defaultTimerBuckets
    }

    /// Prometheus-standard histogram buckets.
    public static let defaultHistogramBuckets: [Double] = [
        0.005, 0.01, 0.025, 0.05, 0.1, 0.25, 0.5, 1, 2.5, 5, 10,
    ]

    /// Time-shaped timer buckets (in seconds).
    public static let defaultTimerBuckets: [Double] = [
        0.005, 0.01, 0.025, 0.05, 0.1, 0.25, 0.5, 1, 2.5, 5, 10,
    ]
}
