# Test-parity exceptions

Per [RFC-0002](https://github.com/bare-swift/bare-swift/blob/main/rfcs/0002-test-parity-policy.md) and its 2026-05-07 amendment per [RFC-0004](https://github.com/bare-swift/bare-swift/blob/main/rfcs/0004-inline-test-vectors.md), this file documents how `swift-prometheus-metrics` validates correctness.

## Source: swift-metrics protocols + swift-prometheus exposition

There is no upstream Rust crate to track parity against. The two contracts:

1. **swift-metrics handler protocols** — defined by Apple at
   https://github.com/apple/swift-metrics/blob/main/Sources/CoreMetrics/Metrics.swift.
   Each handler protocol's contract is narrow (e.g.,
   `CounterHandler.increment(by: Int64)` adds to a running sum); we
   verify each routes to the correct swift-prometheus call.

2. **swift-prometheus exposition** — the wire format produced by
   swift-prometheus 0.2's `MetricsRegistry.exposition()`. Asserting the
   bytes contain the expected `# HELP`, `# TYPE`, and per-instance lines
   verifies the adapter end-to-end.

Test layout:

- `SanitizationTests.swift` — pure-function rewrite of metric and label names.
- `ConfigurationTests.swift` — default buckets + custom Configuration values.
- `CounterAdapterTests.swift` — `CounterHandler` increment / reset.
- `FloatingPointCounterAdapterTests.swift` — `FloatingPointCounterHandler`.
- `RecorderAdapterTests.swift` — both `aggregate=true` (Histogram) and `aggregate=false` (Gauge).
- `MeterAdapterTests.swift` — set / increment / decrement on Gauge.
- `TimerAdapterTests.swift` — nanoseconds → seconds; histogram observations.
- `DimensionStabilityTests.swift` — first-wins; broken handlers.
- `EndToEndTests.swift` — direct factory exercise plus full Prometheus exposition assertions.

## Out of scope for v0.1

- swift-metrics 6.x major API changes.
- Per-metric bucket configuration via Configuration.
- Custom name/label rewrite hooks.
- Service-side round-trip (out of scope for any v0.1 in this ecosystem).
- `MetricsSystem.bootstrap` global-state tests (we use the factory directly to avoid global pollution).

## Refresh

When swift-metrics or swift-prometheus changes, re-read their public surface
and update tests for any affected handler / wire-format detail.

- swift-metrics: track Apple's main branch; minor 2.x bumps usually safe.
- swift-prometheus: tracked at this package's pinned dependency version.
