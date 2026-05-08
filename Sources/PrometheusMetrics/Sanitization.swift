// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
// Copyright (c) 2026 The bare-swift Project Authors.

/// Internal pure-function namespace for sanitizing swift-metrics labels and
/// dimension keys into Prometheus-compatible names.
///
/// - Metric names match `[a-zA-Z_:][a-zA-Z0-9_:]*`.
/// - Label names match `[a-zA-Z_][a-zA-Z0-9_]*` (no `:`).
///
/// Invalid characters are replaced with `_`; leading digits get a `_` prefix;
/// empty input becomes `_unnamed`.
enum Sanitization {
    /// Rewrite a swift-metrics label into a Prometheus metric name.
    static func sanitizeMetricName(_ raw: String) -> String {
        sanitize(raw, allowingColon: true)
    }

    /// Rewrite a swift-metrics dimension key into a Prometheus label name.
    static func sanitizeLabelName(_ raw: String) -> String {
        sanitize(raw, allowingColon: false)
    }

    private static func sanitize(_ raw: String, allowingColon: Bool) -> String {
        if raw.isEmpty { return "_unnamed" }

        var out: String = ""
        out.reserveCapacity(raw.utf8.count)

        for scalar in raw.unicodeScalars {
            let allowed: Bool
            if isAsciiLetter(scalar) || scalar == "_" || isAsciiDigit(scalar) {
                allowed = true
            } else if scalar == ":" && allowingColon {
                allowed = true
            } else {
                allowed = false
            }
            if allowed {
                out.unicodeScalars.append(scalar)
            } else {
                out.append("_")
            }
        }
        // Leading digit fix: prepend `_`.
        if let first = raw.unicodeScalars.first, isAsciiDigit(first) {
            out = "_" + out
        }
        return out
    }

    private static func isAsciiLetter(_ s: Unicode.Scalar) -> Bool {
        (s.value >= 0x41 && s.value <= 0x5A) || (s.value >= 0x61 && s.value <= 0x7A)
    }

    private static func isAsciiDigit(_ s: Unicode.Scalar) -> Bool {
        s.value >= 0x30 && s.value <= 0x39
    }
}
