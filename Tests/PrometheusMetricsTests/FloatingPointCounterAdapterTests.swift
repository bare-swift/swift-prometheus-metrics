// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

import Testing
@testable import PrometheusMetrics
import Prometheus
import Bytes

@Suite("FloatingPointCounterHandler adapter")
struct FloatingPointCounterAdapterTests {
    @Test("Double increments accumulate as Prometheus counter")
    func basic() {
        let registry = MetricsRegistry()
        let factory = PrometheusMetricsFactory(registry: registry)

        let handler = factory.makeFloatingPointCounter(label: "fract_total", dimensions: [])
        handler.increment(by: 1.5)
        handler.increment(by: 2.25)

        let body = String(decoding: registry.exposition().storage, as: UTF8.self)
        #expect(body.contains("# TYPE fract_total counter"))
        #expect(body.contains("fract_total 3.75"))
    }

    @Test("FloatingPointCounter and Counter share a Prometheus family")
    func sharedFamily() {
        let registry = MetricsRegistry()
        let factory = PrometheusMetricsFactory(registry: registry)

        let intHandler = factory.makeCounter(label: "shared_total", dimensions: [])
        intHandler.increment(by: 2)

        let floatHandler = factory.makeFloatingPointCounter(label: "shared_total", dimensions: [])
        floatHandler.increment(by: 0.5)

        let body = String(decoding: registry.exposition().storage, as: UTF8.self)
        #expect(body.contains("shared_total 2.5"))
    }

    @Test("negative increment dropped")
    func negative() {
        let registry = MetricsRegistry()
        let factory = PrometheusMetricsFactory(registry: registry)

        let handler = factory.makeFloatingPointCounter(label: "x", dimensions: [])
        handler.increment(by: 1.0)
        handler.increment(by: -0.5)
        handler.increment(by: 2.0)

        let body = String(decoding: registry.exposition().storage, as: UTF8.self)
        #expect(body.contains("x 3.0"))
    }
}
