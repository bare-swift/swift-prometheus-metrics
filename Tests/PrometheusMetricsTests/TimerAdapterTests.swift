// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

import Testing
@testable import PrometheusMetrics
import Prometheus
import Bytes
import Metrics    // re-exports CoreMetrics.TimeUnit

@Suite("TimerHandler adapter")
struct TimerAdapterTests {
    @Test("recordNanoseconds converts to seconds via /1e9")
    func nanoToSecondsConversion() {
        let registry = MetricsRegistry()
        let factory = PrometheusMetricsFactory(registry: registry)

        let handler = factory.makeTimer(label: "request_duration_seconds", dimensions: [])
        handler.recordNanoseconds(100_000_000)   // 100ms

        let body = String(decoding: registry.exposition().storage, as: UTF8.self)
        #expect(body.contains("# TYPE request_duration_seconds histogram"))
        #expect(body.contains("request_duration_seconds_count 1"))
        #expect(body.contains("request_duration_seconds_sum 0.1"))
    }

    @Test("multiple observations accumulate (in seconds)")
    func multipleObservations() {
        let registry = MetricsRegistry()
        let factory = PrometheusMetricsFactory(registry: registry)

        let handler = factory.makeTimer(label: "x", dimensions: [])
        handler.recordNanoseconds(1_000_000_000)   // 1 s
        handler.recordNanoseconds(2_000_000_000)   // 2 s

        let body = String(decoding: registry.exposition().storage, as: UTF8.self)
        #expect(body.contains("x_count 2"))
        #expect(body.contains("x_sum 3.0"))
    }

    @Test("preferDisplayUnit is accepted (no-op)")
    func displayUnit() {
        let registry = MetricsRegistry()
        let factory = PrometheusMetricsFactory(registry: registry)

        let handler = factory.makeTimer(label: "x", dimensions: [])
        handler.preferDisplayUnit(.milliseconds)
        handler.recordNanoseconds(1_000_000)   // 1 ms = 0.001 s

        let body = String(decoding: registry.exposition().storage, as: UTF8.self)
        #expect(body.contains("x_sum 0.001"))
    }
}
