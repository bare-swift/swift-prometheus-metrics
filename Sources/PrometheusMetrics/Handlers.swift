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

/// `RecorderHandler` (aggregate=true) backed by a Prometheus `Histogram`.
final class PromHistogramRecorder: RecorderHandler, @unchecked Sendable {
    private let instance: Histogram?

    init(_ instance: Histogram?) { self.instance = instance }

    func record(_ value: Int64) {
        instance?.observe(Double(value))
    }

    func record(_ value: Double) {
        instance?.observe(value)
    }
}

/// `RecorderHandler` (aggregate=false) backed by a Prometheus `Gauge` (last-value-wins).
final class PromGaugeRecorder: RecorderHandler, @unchecked Sendable {
    private let instance: Gauge?

    init(_ instance: Gauge?) { self.instance = instance }

    func record(_ value: Int64) {
        instance?.set(Double(value))
    }

    func record(_ value: Double) {
        instance?.set(value)
    }
}

/// `MeterHandler` backed by a Prometheus `Gauge`.
final class PromMeter: MeterHandler, @unchecked Sendable {
    private let instance: Gauge?

    init(_ instance: Gauge?) { self.instance = instance }

    func set(_ value: Int64) {
        instance?.set(Double(value))
    }

    func set(_ value: Double) {
        instance?.set(value)
    }

    func increment(by amount: Double) {
        instance?.inc(by: amount)
    }

    func decrement(by amount: Double) {
        instance?.dec(by: amount)
    }
}

/// `TimerHandler` backed by a Prometheus `Histogram` (seconds-shaped buckets).
final class PromTimer: TimerHandler, @unchecked Sendable {
    private let instance: Histogram?

    init(_ instance: Histogram?) { self.instance = instance }

    func recordNanoseconds(_ duration: Int64) {
        guard let instance else { return }
        // Prometheus best practice: time in seconds.
        let seconds: Double = Double(duration) / 1_000_000_000.0
        instance.observe(seconds)
    }

    func preferDisplayUnit(_ unit: TimeUnit) {
        // No-op: storage is always seconds. The display-unit hint is for
        // downstream dashboards/consumers and has no effect on encoded data.
    }
}
