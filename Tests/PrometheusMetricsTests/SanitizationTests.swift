// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

import Testing
@testable import PrometheusMetrics

@Suite("Metric name sanitization")
struct MetricNameSanitizationTests {
    @Test("ASCII letters, digits, underscore, colon are preserved")
    func valid() {
        #expect(Sanitization.sanitizeMetricName("http_requests_total") == "http_requests_total")
        #expect(Sanitization.sanitizeMetricName("ns:metric_total") == "ns:metric_total")
        #expect(Sanitization.sanitizeMetricName("X9") == "X9")
        #expect(Sanitization.sanitizeMetricName("_underscore") == "_underscore")
    }

    @Test("Invalid characters become underscore")
    func invalid() {
        #expect(Sanitization.sanitizeMetricName("foo-bar") == "foo_bar")
        #expect(Sanitization.sanitizeMetricName("foo.bar.baz") == "foo_bar_baz")
        #expect(Sanitization.sanitizeMetricName("foo bar") == "foo_bar")
        #expect(Sanitization.sanitizeMetricName("ünicode") == "_nicode")
    }

    @Test("Leading digit is prefixed with underscore")
    func leadingDigit() {
        #expect(Sanitization.sanitizeMetricName("3_strikes") == "_3_strikes")
        #expect(Sanitization.sanitizeMetricName("9") == "_9")
    }

    @Test("Empty input becomes _unnamed")
    func empty() {
        #expect(Sanitization.sanitizeMetricName("") == "_unnamed")
    }
}

@Suite("Label name sanitization")
struct LabelNameSanitizationTests {
    @Test("ASCII letters, digits, underscore preserved (no colon)")
    func valid() {
        #expect(Sanitization.sanitizeLabelName("method") == "method")
        #expect(Sanitization.sanitizeLabelName("status_code") == "status_code")
        #expect(Sanitization.sanitizeLabelName("X9") == "X9")
    }

    @Test("Colon is rewritten in label names (unlike metric names)")
    func colon() {
        #expect(Sanitization.sanitizeLabelName("ns:tag") == "ns_tag")
    }

    @Test("Invalid characters become underscore")
    func invalid() {
        #expect(Sanitization.sanitizeLabelName("a-b.c") == "a_b_c")
        #expect(Sanitization.sanitizeLabelName("foo bar") == "foo_bar")
    }

    @Test("Leading digit gets underscore prefix")
    func leadingDigit() {
        #expect(Sanitization.sanitizeLabelName("3rd") == "_3rd")
    }

    @Test("Empty becomes _unnamed")
    func empty() {
        #expect(Sanitization.sanitizeLabelName("") == "_unnamed")
    }
}
