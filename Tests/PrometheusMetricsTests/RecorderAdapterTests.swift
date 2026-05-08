// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

import Testing
@testable import PrometheusMetrics
import Prometheus
import Bytes

@Suite("RecorderHandler adapter (aggregate=true → Histogram)")
struct RecorderHistogramAdapterTests {
    @Test("Histogram records observations into bucketed Prometheus histogram")
    func histogram() {
        let registry = MetricsRegistry()
        let factory = PrometheusMetricsFactory(registry: registry)

        let handler = factory.makeRecorder(label: "payload_size_bytes", dimensions: [], aggregate: true)
        handler.record(0.05)
        handler.record(0.3)
        handler.record(2.0)

        let body = String(decoding: registry.exposition().storage, as: UTF8.self)
        #expect(body.contains("# TYPE payload_size_bytes histogram"))
        #expect(body.contains("payload_size_bytes_count 3"))
        #expect(body.contains("payload_size_bytes_sum 2.35"))
    }

    @Test("Int64 record overload converts via Double")
    func intRecord() {
        let registry = MetricsRegistry()
        let factory = PrometheusMetricsFactory(registry: registry)

        let handler = factory.makeRecorder(label: "x", dimensions: [], aggregate: true)
        handler.record(Int64(7))

        let body = String(decoding: registry.exposition().storage, as: UTF8.self)
        #expect(body.contains("x_sum 7.0"))
        #expect(body.contains("x_count 1"))
    }
}

@Suite("RecorderHandler adapter (aggregate=false → Gauge)")
struct RecorderGaugeAdapterTests {
    @Test("Gauge records last value (set semantics)")
    func gauge() {
        let registry = MetricsRegistry()
        let factory = PrometheusMetricsFactory(registry: registry)

        let handler = factory.makeRecorder(label: "queue_depth", dimensions: [], aggregate: false)
        handler.record(3.0)
        handler.record(7.0)
        handler.record(2.5)

        let body = String(decoding: registry.exposition().storage, as: UTF8.self)
        #expect(body.contains("# TYPE queue_depth gauge"))
        #expect(body.contains("queue_depth 2.5"))
    }

    @Test("Int64 record overload sets gauge to converted Double")
    func intRecord() {
        let registry = MetricsRegistry()
        let factory = PrometheusMetricsFactory(registry: registry)

        let handler = factory.makeRecorder(label: "x", dimensions: [], aggregate: false)
        handler.record(Int64(42))

        let body = String(decoding: registry.exposition().storage, as: UTF8.self)
        #expect(body.contains("x 42.0"))
    }
}
