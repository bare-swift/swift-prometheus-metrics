// swift-tools-version: 6.0
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
// Copyright (c) 2026 The bare-swift Project Authors.

import PackageDescription

let package = Package(
    name: "swift-prometheus-metrics",
    platforms: [.macOS(.v15)],
    products: [
        .library(name: "PrometheusMetrics", targets: ["PrometheusMetrics"])
    ],
    dependencies: [
        .package(url: "https://github.com/swiftlang/swift-docc-plugin.git", from: "1.4.0"),
        .package(url: "https://github.com/bare-swift/swift-prometheus.git", from: "0.2.0"),
        .package(url: "https://github.com/apple/swift-metrics.git", from: "2.4.0")
    ],
    targets: [
        .target(
            name: "PrometheusMetrics",
            dependencies: [
                .product(name: "Prometheus", package: "swift-prometheus"),
                .product(name: "CoreMetrics", package: "swift-metrics")
            ]
        ),
        .testTarget(
            name: "PrometheusMetricsTests",
            dependencies: [
                "PrometheusMetrics",
                .product(name: "Metrics", package: "swift-metrics")
            ],
            resources: [.copy("../Vectors")]
        )
    ]
)
