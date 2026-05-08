// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
// Copyright (c) 2026 The bare-swift Project Authors.

import protocol CoreMetrics.MetricsFactory
import protocol CoreMetrics.CounterHandler
import protocol CoreMetrics.FloatingPointCounterHandler
import protocol CoreMetrics.RecorderHandler
import protocol CoreMetrics.MeterHandler
import protocol CoreMetrics.TimerHandler
import Prometheus
import Synchronization

/// `MetricsFactory` implementation that routes swift-metrics handler
/// operations to a `MetricsRegistry` from swift-prometheus.
///
/// First-wins dimension-key stability: the first call to a sanitized
/// metric name fixes the Prometheus label set. Subsequent calls with
/// different dimension keys (or a different metric kind) return broken
/// handlers whose operations no-op.
public final class PrometheusMetricsFactory: MetricsFactory, @unchecked Sendable {
    let registry: MetricsRegistry
    let configuration: Configuration

    /// Cached metric kind + family for first-wins dispatch.
    enum CachedFamily {
        case counter(LabeledMetric<Counter>)
        case gauge(LabeledMetric<Gauge>)
        case histogram(LabeledMetric<Histogram>)
    }

    enum PromKind: Equatable {
        case counter
        case gauge
        case histogram
    }

    struct CacheEntry {
        let kind: PromKind
        let labelKeys: [String]   // sorted, deduplicated
        let family: CachedFamily
    }

    let cache: Mutex<[String: CacheEntry]>

    public init(registry: MetricsRegistry, configuration: Configuration = Configuration()) {
        self.registry = registry
        self.configuration = configuration
        self.cache = Mutex([:])
    }

    // MARK: - Resolution

    /// Resolve a `Counter` instance for a given swift-metrics call.
    /// Returns `nil` on kind/key mismatch or registration failure;
    /// callers wrap in a handler that no-ops on `nil`.
    func resolveCounter(
        label: String,
        dimensions: [(String, String)]
    ) -> Counter? {
        let (family, labels) = resolve(
            label: label,
            dimensions: dimensions,
            kind: .counter,
            register: { reg, name, help, keys in
                let f = try reg.counter(name: name, help: help, labels: keys)
                return .counter(f)
            }
        )
        guard case .counter(let counterFamily)? = family else { return nil }
        return try? counterFamily.with(labels)
    }

    func resolveGauge(
        label: String,
        dimensions: [(String, String)]
    ) -> Gauge? {
        let (family, labels) = resolve(
            label: label,
            dimensions: dimensions,
            kind: .gauge,
            register: { reg, name, help, keys in
                let f = try reg.gauge(name: name, help: help, labels: keys)
                return .gauge(f)
            }
        )
        guard case .gauge(let gaugeFamily)? = family else { return nil }
        return try? gaugeFamily.with(labels)
    }

    func resolveHistogram(
        label: String,
        dimensions: [(String, String)],
        buckets: [Double]
    ) -> Histogram? {
        let (family, labels) = resolve(
            label: label,
            dimensions: dimensions,
            kind: .histogram,
            register: { reg, name, help, keys in
                let f = try reg.histogram(name: name, help: help, labels: keys, buckets: buckets)
                return .histogram(f)
            }
        )
        guard case .histogram(let histogramFamily)? = family else { return nil }
        return try? histogramFamily.with(labels)
    }

    /// Core lookup. Sanitizes inputs, applies first-wins, registers on miss.
    /// `register` may throw `MetricsError`; we widen to `any Error` here
    /// because closure-literal typed-throws inference is unreliable.
    private func resolve(
        label: String,
        dimensions: [(String, String)],
        kind: PromKind,
        register: (MetricsRegistry, String, String, [String]) throws -> CachedFamily
    ) -> (CachedFamily?, Labels) {
        let sanitizedName: String = Sanitization.sanitizeMetricName(label)
        let sanitizedPairs: [(String, String)] = dimensions.map {
            (Sanitization.sanitizeLabelName($0.0), $0.1)
        }
        let labels: Labels = Labels(sanitizedPairs)
        let sortedUniqueKeys: [String] = Array(Set(sanitizedPairs.map { $0.0 })).sorted()

        return cache.withLock { cache -> (CachedFamily?, Labels) in
            if let entry = cache[sanitizedName] {
                if entry.kind != kind { return (nil, labels) }
                if entry.labelKeys != sortedUniqueKeys { return (nil, labels) }
                return (entry.family, labels)
            }
            let helpText = "\(sanitizedName) (no help; recorded via swift-metrics)"
            do {
                let family = try register(registry, sanitizedName, helpText, sortedUniqueKeys)
                cache[sanitizedName] = CacheEntry(
                    kind: kind,
                    labelKeys: sortedUniqueKeys,
                    family: family
                )
                return (family, labels)
            } catch {
                return (nil, labels)
            }
        }
    }

    // MARK: - MetricsFactory: Counter

    public func makeCounter(
        label: String, dimensions: [(String, String)]
    ) -> CounterHandler {
        let instance = resolveCounter(label: label, dimensions: dimensions)
        return PromCounter(instance)
    }

    public func destroyCounter(_ handler: CounterHandler) {
        // No-op: swift-prometheus 0.2 has no unregistration.
    }

    // Stubs for the other factory methods — implemented in subsequent tasks.
    public func makeFloatingPointCounter(
        label: String, dimensions: [(String, String)]
    ) -> FloatingPointCounterHandler {
        let instance = resolveCounter(label: label, dimensions: dimensions)
        return PromFloatingPointCounter(instance)
    }
    public func destroyFloatingPointCounter(_ handler: FloatingPointCounterHandler) {}

    public func makeRecorder(
        label: String, dimensions: [(String, String)], aggregate: Bool
    ) -> RecorderHandler {
        if aggregate {
            let instance = resolveHistogram(
                label: label,
                dimensions: dimensions,
                buckets: configuration.defaultHistogramBuckets
            )
            return PromHistogramRecorder(instance)
        } else {
            let instance = resolveGauge(label: label, dimensions: dimensions)
            return PromGaugeRecorder(instance)
        }
    }
    public func destroyRecorder(_ handler: RecorderHandler) {}

    public func makeMeter(
        label: String, dimensions: [(String, String)]
    ) -> MeterHandler {
        let instance = resolveGauge(label: label, dimensions: dimensions)
        return PromMeter(instance)
    }
    public func destroyMeter(_ handler: MeterHandler) {}

    public func makeTimer(
        label: String, dimensions: [(String, String)]
    ) -> TimerHandler {
        let instance = resolveHistogram(
            label: label,
            dimensions: dimensions,
            buckets: configuration.defaultTimerBuckets
        )
        return PromTimer(instance)
    }
    public func destroyTimer(_ handler: TimerHandler) {}
}
