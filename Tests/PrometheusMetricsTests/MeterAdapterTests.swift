// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

import Testing
@testable import PrometheusMetrics
import Prometheus
import Bytes

@Suite("MeterHandler adapter")
struct MeterAdapterTests {
    @Test("set(_:) overwrites the gauge value")
    func setDouble() {
        let registry = MetricsRegistry()
        let factory = PrometheusMetricsFactory(registry: registry)

        let handler = factory.makeMeter(label: "active_conns", dimensions: [])
        handler.set(5.0)
        handler.set(2.5)

        let body = String(decoding: registry.exposition().storage, as: UTF8.self)
        #expect(body.contains("# TYPE active_conns gauge"))
        #expect(body.contains("active_conns 2.5"))
    }

    @Test("set(Int64) routes to gauge as Double")
    func setInt() {
        let registry = MetricsRegistry()
        let factory = PrometheusMetricsFactory(registry: registry)

        let handler = factory.makeMeter(label: "x", dimensions: [])
        handler.set(Int64(7))

        let body = String(decoding: registry.exposition().storage, as: UTF8.self)
        #expect(body.contains("x 7.0"))
    }

    @Test("increment / decrement adjust the gauge")
    func adjust() {
        let registry = MetricsRegistry()
        let factory = PrometheusMetricsFactory(registry: registry)

        let handler = factory.makeMeter(label: "x", dimensions: [])
        handler.set(10.0)
        handler.increment(by: 3.0)
        handler.decrement(by: 1.5)

        let body = String(decoding: registry.exposition().storage, as: UTF8.self)
        #expect(body.contains("x 11.5"))
    }
}
