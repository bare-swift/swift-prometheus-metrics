// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

import Testing
@testable import PrometheusMetrics
import Prometheus
import Bytes

@Suite("Dimension-key stability (first-wins)")
struct DimensionStabilityTests {
    @Test("same keys, different values → same family, different instances")
    func sameKeysDifferentValues() {
        let registry = MetricsRegistry()
        let factory = PrometheusMetricsFactory(registry: registry)

        let h1 = factory.makeCounter(label: "x", dimensions: [("k", "a")])
        let h2 = factory.makeCounter(label: "x", dimensions: [("k", "b")])
        h1.increment(by: 5)
        h2.increment(by: 7)

        let body = String(decoding: registry.exposition().storage, as: UTF8.self)
        #expect(body.contains(#"x{k="a"} 5.0"#))
        #expect(body.contains(#"x{k="b"} 7.0"#))
    }

    @Test("different dimension keys → second handler is broken (no-op)")
    func mismatchedKeys() {
        let registry = MetricsRegistry()
        let factory = PrometheusMetricsFactory(registry: registry)

        let h1 = factory.makeCounter(label: "x", dimensions: [("k1", "a")])
        h1.increment(by: 5)

        let h2 = factory.makeCounter(label: "x", dimensions: [("k2", "b")])
        h2.increment(by: 999)

        let body = String(decoding: registry.exposition().storage, as: UTF8.self)
        #expect(body.contains(#"x{k1="a"} 5.0"#))
        #expect(!body.contains("999"))
    }

    @Test("metric kind mismatch (Counter then Gauge) → broken handler")
    func kindMismatch() {
        let registry = MetricsRegistry()
        let factory = PrometheusMetricsFactory(registry: registry)

        let counterHandler = factory.makeCounter(label: "y", dimensions: [])
        counterHandler.increment(by: 1)

        let meterHandler = factory.makeMeter(label: "y", dimensions: [])
        meterHandler.set(123.0)

        let body = String(decoding: registry.exposition().storage, as: UTF8.self)
        #expect(body.contains("# TYPE y counter"))
        #expect(body.contains("y 1.0"))
        #expect(!body.contains("y 123.0"))
        #expect(!body.contains("# TYPE y gauge"))
    }

    @Test("dimension key order doesn't matter (sorted internally)")
    func keyOrderInvariance() {
        let registry = MetricsRegistry()
        let factory = PrometheusMetricsFactory(registry: registry)

        let h1 = factory.makeCounter(label: "z", dimensions: [("a", "1"), ("b", "2")])
        let h2 = factory.makeCounter(label: "z", dimensions: [("b", "2"), ("a", "1")])
        h1.increment(by: 1)
        h2.increment(by: 1)

        let body = String(decoding: registry.exposition().storage, as: UTF8.self)
        #expect(body.contains(#"z{a="1",b="2"} 2.0"#))
    }

    @Test("Recorder aggregate=true then aggregate=false → broken")
    func recorderAggregateMismatch() {
        let registry = MetricsRegistry()
        let factory = PrometheusMetricsFactory(registry: registry)

        let histHandler = factory.makeRecorder(label: "r", dimensions: [], aggregate: true)
        histHandler.record(0.1)

        let gaugeHandler = factory.makeRecorder(label: "r", dimensions: [], aggregate: false)
        gaugeHandler.record(99.9)

        let body = String(decoding: registry.exposition().storage, as: UTF8.self)
        #expect(body.contains("# TYPE r histogram"))
        #expect(body.contains("r_count 1"))
        #expect(!body.contains("r 99.9"))
    }
}
