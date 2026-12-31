import SwiftUI

/// A store's logo, drawn small enough to stand in for its written label where
/// there is no width for one.
///
/// Drawn as shapes: SF Symbols has neither logo, and SwiftPM resources would
/// have to be copied into the hand-assembled extension bundle.
struct StoreMark: View {
    let store: Store
    let size: Double

    var body: some View {
        Group {
            switch store {
            case .appStore: appStore
            case .googlePlay: googlePlay
            }
        }
        .frame(width: size, height: size)
        .accessibilityLabel(store.label)
    }

    /// The "A" is cut out rather than painted white, so it survives the
    /// widget being drawn in a single tint.
    private var appStore: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.24, style: .continuous)
                .fill(Color(red: 0.10, green: 0.55, blue: 0.98))
            Path { path in
                path.move(to: point(0.56, 0.20))
                path.addLine(to: point(0.27, 0.77))
                path.move(to: point(0.44, 0.20))
                path.addLine(to: point(0.73, 0.77))
                path.move(to: point(0.20, 0.60))
                path.addLine(to: point(0.80, 0.60))
            }
            .stroke(style: StrokeStyle(lineWidth: size * 0.11, lineCap: .round))
            .blendMode(.destinationOut)
        }
        .compositingGroup()
    }

    private var googlePlay: some View {
        ZStack {
            facet([(0.10, 0.02), (0.55, 0.50), (0.10, 0.98)], Color(red: 0.26, green: 0.52, blue: 0.96))
            facet([(0.10, 0.02), (0.70, 0.36), (0.55, 0.50)], Color(red: 0.92, green: 0.26, blue: 0.21))
            facet([(0.70, 0.36), (0.96, 0.50), (0.70, 0.64), (0.55, 0.50)], Color(red: 0.98, green: 0.74, blue: 0.02))
            facet([(0.10, 0.98), (0.55, 0.50), (0.70, 0.64)], Color(red: 0.20, green: 0.66, blue: 0.33))
        }
    }

    private func facet(_ corners: [(Double, Double)], _ color: Color) -> some View {
        Path { path in
            path.addLines(corners.map { point($0.0, $0.1) })
            path.closeSubpath()
        }
        .fill(color)
    }

    private func point(_ x: Double, _ y: Double) -> CGPoint {
        CGPoint(x: x * size, y: y * size)
    }
}
