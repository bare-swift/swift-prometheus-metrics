// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

import Testing
@testable import PrometheusMetrics
import Prometheus
import Bytes

@Suite("CounterHandler adapter")
struct CounterAdapterTests {
    @Test("unlabeled counter increments map to Prometheus counter family")
    func unlabeled() {
        let registry = MetricsRegistry()
        let factory = PrometheusMetricsFactory(registry: registry)

        let handler = factory.makeCounter(label: "http_requests_total", dimensions: [])
        handler.increment(by: 5)
        handler.increment(by: 3)

        let body = String(decoding: registry.exposition().storage, as: UTF8.self)
        #expect(body.contains("# TYPE http_requests_total counter"))
        #expect(body.contains("http_requests_total 8.0"))
    }

    @Test("labeled counter routes to per-label-set instance")
    func labeled() {
        let registry = MetricsRegistry()
        let factory = PrometheusMetricsFactory(registry: registry)

        let h1 = factory.makeCounter(label: "errors_total", dimensions: [("method", "GET"), ("status", "200")])
        let h2 = factory.makeCounter(label: "errors_total", dimensions: [("method", "POST"), ("status", "500")])
        h1.increment(by: 2)
        h2.increment(by: 1)

        let body = String(decoding: registry.exposition().storage, as: UTF8.self)
        #expect(body.contains(#"errors_total{method="GET",status="200"} 2.0"#))
        #expect(body.contains(#"errors_total{method="POST",status="500"} 1.0"#))
    }

    @Test("invalid metric name is sanitized end-to-end")
    func sanitized() {
        let registry = MetricsRegistry()
        let factory = PrometheusMetricsFactory(registry: registry)

        let handler = factory.makeCounter(label: "foo.bar-baz", dimensions: [])
        handler.increment(by: 7)

        let body = String(decoding: registry.exposition().storage, as: UTF8.self)
        #expect(body.contains("foo_bar_baz 7.0"))
    }

    @Test("negative increment is silently dropped (Prometheus monotonic)")
    func negative() {
        let registry = MetricsRegistry()
        let factory = PrometheusMetricsFactory(registry: registry)

        let handler = factory.makeCounter(label: "x", dimensions: [])
        handler.increment(by: 5)
        handler.increment(by: -3)
        handler.increment(by: 2)

        let body = String(decoding: registry.exposition().storage, as: UTF8.self)
        #expect(body.contains("x 7.0"))
    }

    @Test("reset() is a no-op")
    func reset() {
        let registry = MetricsRegistry()
        let factory = PrometheusMetricsFactory(registry: registry)

        let handler = factory.makeCounter(label: "x", dimensions: [])
        handler.increment(by: 5)
        handler.reset()
        handler.increment(by: 3)

        let body = String(decoding: registry.exposition().storage, as: UTF8.self)
        #expect(body.contains("x 8.0"))
    }

    @Test("destroyCounter is a no-op")
    func destroy() {
        let registry = MetricsRegistry()
        let factory = PrometheusMetricsFactory(registry: registry)

        let handler = factory.makeCounter(label: "x", dimensions: [])
        handler.increment(by: 5)
        factory.destroyCounter(handler)

        let body = String(decoding: registry.exposition().storage, as: UTF8.self)
        #expect(body.contains("x 5.0"))
    }
}
