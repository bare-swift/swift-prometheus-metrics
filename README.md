# swift-prometheus-metrics

[swift-metrics](https://github.com/apple/swift-metrics) backend that routes to [swift-prometheus](https://github.com/bare-swift/swift-prometheus) — Sendable, bootstrap-friendly.

Use the standard `Metrics.Counter` / `Gauge` / `Recorder` / `Timer` / `Meter` types from swift-metrics throughout your code; bootstrap once and the metrics show up in your Prometheus `/metrics` exposition.

Part of the [bare-swift](https://github.com/bare-swift) ecosystem. Phase 2 Tranche 2C — closes the observability tier.

## Install

```swift
.package(url: "https://github.com/bare-swift/swift-prometheus-metrics.git", from: "0.1.0")
```

```swift
.product(name: "PrometheusMetrics", package: "swift-prometheus-metrics")
```

You will normally also depend on `Metrics` (from swift-metrics) and `Prometheus` (from swift-prometheus) at your call sites.

## Usage

```swift
import Metrics             // Apple's swift-metrics frontend
import Prometheus          // bare-swift backend
import PrometheusMetrics   // this adapter

// Bootstrap once at startup.
let registry = MetricsRegistry()
MetricsSystem.bootstrap(PrometheusMetricsFactory(registry: registry))

// Anywhere in your codebase, use the standard swift-metrics API:
Counter(label: "http_requests_total", dimensions: [("method", "GET")]).increment()
Recorder(label: "request_payload_bytes").record(4096)
Timer(label: "request_duration_seconds").recordNanoseconds(1_234_567)

// Serve `/metrics` (or push it to a collector):
let body: Bytes = registry.exposition()
// Content-Type: text/plain; version=0.0.4
```

## Mapping

| swift-metrics type | Prometheus mapping |
|---|---|
| `Counter` (Int64) | counter |
| `FloatingPointCounter` (Double) | counter |
| `Recorder(aggregate: true)` | histogram (default buckets) |
| `Recorder(aggregate: false)` | gauge (last value wins) |
| `Meter` | gauge (set/inc/dec) |
| `Timer` | histogram (nanoseconds → seconds, time-shaped buckets) |

## Sanitization

Prometheus has stricter naming rules than swift-metrics. Names and label keys are silently sanitized:

- Metric names match `[a-zA-Z_:][a-zA-Z0-9_:]*` — invalid chars become `_`; leading digits get a `_` prefix; empty becomes `_unnamed`.
- Label (dimension-key) names match `[a-zA-Z_][a-zA-Z0-9_]*` — same rules; `:` is also rewritten to `_`.

Sanitization is deterministic. If two distinct swift-metrics names sanitize to the same Prometheus name, the second registration is treated as a label-set mismatch — see "Dimension stability" below.

## Dimension stability (first-wins)

Prometheus families have a stable label-set per metric name. The factory caches the first-seen sorted dimension-key list per sanitized name; subsequent calls to the same metric name with different dimension keys return a "broken" handler whose operations silently no-op. This preserves the Prometheus contract without explosion-by-suffix. Document your dimension keys upfront.

## reset() / destroy*() are no-ops

`CounterHandler.reset()` and `FloatingPointCounterHandler.reset()` are silently dropped — Prometheus counters are monotonic by definition; resetting causes Prometheus query systems to break. The factory's `destroy*` methods are no-ops as well; swift-prometheus 0.2 has no unregistration.

## Configuration

Customise default histogram and timer buckets via `Configuration`:

```swift
let factory = PrometheusMetricsFactory(
    registry: registry,
    configuration: Configuration(
        defaultHistogramBuckets: [10, 100, 1000, 10_000, 100_000],
        defaultTimerBuckets: [0.001, 0.01, 0.1, 1.0, 10.0]
    )
)
```

## Documentation

Full DocC documentation: <https://bare-swift.github.io/swift-prometheus-metrics/>

## License

Apache 2.0 with LLVM exception. See [LICENSE](./LICENSE) and [NOTICE](./NOTICE).
