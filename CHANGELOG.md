# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/).

## [Unreleased]

### Changed
- Minimum toolchain raised to Swift 6.4 (`swift-tools-version: 6.4`), per [RFC-0044](https://github.com/bare-swift/bare-swift/blob/main/rfcs/0044-swift-6.4-toolchain-floor.md). CI now builds and tests on Swift 6.4 on macOS and Linux. No source or API changes.

## [0.1.0] - 2026-05-08

### Added
- `PrometheusMetricsFactory` — Sendable `MetricsFactory` implementation that routes swift-metrics handler operations to a `MetricsRegistry` from swift-prometheus.
- All five `MetricsFactory` make-methods: `makeCounter`, `makeFloatingPointCounter`, `makeRecorder` (both `aggregate=true`/`false`), `makeMeter`, `makeTimer`.
- All five `destroy*` methods (no-op; swift-prometheus 0.2 has no unregistration).
- `Configuration` — public struct with `defaultHistogramBuckets` and `defaultTimerBuckets` (Prometheus-standard / time-shaped).
- Internal name and label-key sanitization (Prometheus regex compliance).
- First-wins dimension-key stability: first call to a sanitized metric name fixes the Prometheus label set; mismatched calls return broken handlers that no-op silently.
- `Timer.recordNanoseconds(_:)` divides by 1e9 to record seconds (Prometheus best practice).
- `Counter.reset()` and `FloatingPointCounter.reset()` are no-ops by design (Prometheus counters are monotonic).
- DocC documentation, full README example, NOTICE crediting Apple's swift-metrics and swift-prometheus.

### Dependencies
- `swift-prometheus` 0.2.0.
- `swift-metrics` 2.4.0+ (Apple) — **first non-bare-swift dependency in the ecosystem**. Has no transitive dependencies (no Foundation), preserving RFC-0001.

### Limitations (out of scope for v0.1)
- swift-metrics 6.x major API changes.
- Per-metric bucket configuration via `Configuration` map.
- Custom name/label rewrite hooks.
- `MetricsSystem.bootstrap` global-state tests (we exercise the factory directly).
