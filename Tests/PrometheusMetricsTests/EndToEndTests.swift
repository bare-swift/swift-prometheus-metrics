// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

import Testing
@testable import PrometheusMetrics
import Prometheus
import Bytes

@Suite("End-to-end: bootstrap-equivalent instrumentation")
struct EndToEndTests {
    @Test("factory routes Counter, Recorder, Timer, Meter into one exposition")
    func mixed() {
        let registry = MetricsRegistry()
        let factory = PrometheusMetricsFactory(registry: registry)

        // Counter
        factory.makeCounter(label: "http_requests_total", dimensions: [("method", "GET")])
            .increment(by: 3)
        factory.makeCounter(label: "http_requests_total", dimensions: [("method", "POST")])
            .increment(by: 1)

        // Recorder (histogram)
        factory.makeRecorder(label: "request_payload_bytes", dimensions: [], aggregate: true)
            .record(Int64(4096))
        factory.makeRecorder(label: "request_payload_bytes", dimensions: [], aggregate: true)
            .record(Int64(8192))

        // Timer (histogram, ns→s)
        factory.makeTimer(label: "request_duration_seconds", dimensions: [])
            .recordNanoseconds(50_000_000)   // 0.05 s

        // Meter (gauge)
        let meter = factory.makeMeter(label: "queue_depth", dimensions: [])
        meter.set(7.0)
        meter.increment(by: 1.0)

        // Verify exposition.
        let body = String(decoding: registry.exposition().storage, as: UTF8.self)

        #expect(body.contains("# TYPE http_requests_total counter"))
        #expect(body.contains(#"http_requests_total{method="GET"} 3.0"#))
        #expect(body.contains(#"http_requests_total{method="POST"} 1.0"#))

        #expect(body.contains("# TYPE request_payload_bytes histogram"))
        #expect(body.contains("request_payload_bytes_count 2"))

        #expect(body.contains("# TYPE request_duration_seconds histogram"))
        #expect(body.contains("request_duration_seconds_count 1"))
        #expect(body.contains("request_duration_seconds_sum 0.05"))

        #expect(body.contains("# TYPE queue_depth gauge"))
        #expect(body.contains("queue_depth 8.0"))
    }

    @Test("real swift-metrics call sites work after MetricsSystem.bootstrap")
    func bootstrapStyle() {
        let registry = MetricsRegistry()
        let factory = PrometheusMetricsFactory(registry: registry)

        // Mimic what MetricsSystem.bootstrap does — call factory.makeXxx
        // directly. We don't exercise the global MetricsSystem to avoid
        // polluting test process state.
        let counterHandler = factory.makeCounter(label: "ok", dimensions: [])
        counterHandler.increment(by: 100)

        let body = String(decoding: registry.exposition().storage, as: UTF8.self)
        #expect(body.contains("ok 100.0"))
    }
}
