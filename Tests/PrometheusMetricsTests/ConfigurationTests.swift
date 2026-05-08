// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

import Testing
@testable import PrometheusMetrics

@Suite("Configuration")
struct ConfigurationTests {
    @Test("default Configuration uses default buckets")
    func defaults() {
        let c = Configuration()
        #expect(c.defaultHistogramBuckets == Configuration.defaultHistogramBuckets)
        #expect(c.defaultTimerBuckets == Configuration.defaultTimerBuckets)
    }

    @Test("Configuration is Sendable")
    func sendable() {
        let c = Configuration()
        let _: any Sendable = c
    }

    @Test("custom buckets are preserved")
    func custom() {
        let c = Configuration(
            defaultHistogramBuckets: [1, 10, 100],
            defaultTimerBuckets: [0.1, 1.0]
        )
        #expect(c.defaultHistogramBuckets == [1, 10, 100])
        #expect(c.defaultTimerBuckets == [0.1, 1.0])
    }

    @Test("default histogram buckets cover the Prometheus standard range")
    func defaultRangeHist() {
        #expect(Configuration.defaultHistogramBuckets.first == 0.005)
        #expect(Configuration.defaultHistogramBuckets.last == 10)
        #expect(Configuration.defaultHistogramBuckets.count == 11)
    }

    @Test("default timer buckets cover the time-shaped range")
    func defaultRangeTimer() {
        #expect(Configuration.defaultTimerBuckets.first == 0.005)
        #expect(Configuration.defaultTimerBuckets.last == 10)
    }
}
