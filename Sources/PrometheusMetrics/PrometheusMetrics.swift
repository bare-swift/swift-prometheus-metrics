// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
// Copyright (c) 2026 The bare-swift Project Authors.

/// swift-metrics backend adapter for swift-prometheus.
///
/// Bootstrap once with a `MetricsRegistry` from swift-prometheus:
///
/// ```swift
/// import Metrics
/// import Prometheus
/// import PrometheusMetrics
///
/// let registry = MetricsRegistry()
/// MetricsSystem.bootstrap(PrometheusMetricsFactory(registry: registry))
/// ```
///
/// See ``PrometheusMetricsFactory`` for the entry point.
public enum PrometheusMetrics: Sendable {}
