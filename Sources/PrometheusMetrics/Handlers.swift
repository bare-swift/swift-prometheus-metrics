// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
// Copyright (c) 2026 The bare-swift Project Authors.

import protocol CoreMetrics.CounterHandler
import protocol CoreMetrics.FloatingPointCounterHandler
import protocol CoreMetrics.RecorderHandler
import protocol CoreMetrics.MeterHandler
import protocol CoreMetrics.TimerHandler
import struct CoreMetrics.TimeUnit
import Prometheus

// We import only the handler protocols from CoreMetrics — not the full
// module — so swift-metrics's user-facing `Counter`/`Gauge` structs don't
// collide with the Prometheus backend types of the same name.

/// `CounterHandler` backed by a Prometheus `Counter`.
///
/// `instance == nil` ⇒ broken handler (registration failed, kind mismatch,
/// or label-set mismatch); all operations no-op.
final class PromCounter: CounterHandler, @unchecked Sendable {
    private let instance: Counter?

    init(_ instance: Counter?) { self.instance = instance }

    func increment(by amount: Int64) {
        guard let instance else { return }
        guard amount >= 0 else { return }     // Prometheus counters are monotonic.
        try? instance.inc(by: Double(amount))
    }

    func reset() {
        // No-op by design: Prometheus counters are monotonic; resetting
        // would break consumer query systems.
    }
}

/// `FloatingPointCounterHandler` backed by a Prometheus `Counter`.
final class PromFloatingPointCounter: FloatingPointCounterHandler, @unchecked Sendable {
    private let instance: Counter?

    init(_ instance: Counter?) { self.instance = instance }

    func increment(by amount: Double) {
        guard let instance else { return }
        guard amount >= 0 else { return }
        try? instance.inc(by: amount)
    }

    func reset() {
        // No-op (see PromCounter.reset()).
    }
}
