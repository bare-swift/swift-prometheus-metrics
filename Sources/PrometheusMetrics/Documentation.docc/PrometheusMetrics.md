# ``PrometheusMetrics``

swift-metrics backend that routes to swift-prometheus — Sendable, bootstrap-friendly.

## Overview

`swift-prometheus-metrics` implements [Apple's swift-metrics](https://github.com/apple/swift-metrics) `MetricsFactory` protocol on top of swift-prometheus.

Bootstrap once at startup with a `MetricsRegistry` from swift-prometheus,
then use the standard swift-metrics types throughout your code:

```swift
import Metrics
import Prometheus
import PrometheusMetrics

let registry = MetricsRegistry()
MetricsSystem.bootstrap(PrometheusMetricsFactory(registry: registry))

Counter(label: "requests_total").increment()

let body = registry.exposition()  // Bytes ready for /metrics
```

The factory implements `MetricsFactory` from swift-metrics. Each
swift-metrics type maps to a Prometheus metric kind:

- `Counter` and `FloatingPointCounter` → counter
- `Recorder(aggregate: true)` and `Timer` → histogram
- `Recorder(aggregate: false)` and `Meter` → gauge

Names and dimension keys are sanitized to match Prometheus's naming rules
(`[a-zA-Z_:][a-zA-Z0-9_:]*` for metric names; `[a-zA-Z_][a-zA-Z0-9_]*`
for label keys). The factory uses **first-wins** dimension-key stability:
the first call to a given metric name fixes its label set; later calls
with mismatched keys return broken handlers that no-op.

## Topics

### Top-level

- ``PrometheusMetricsFactory``
- ``Configuration``
