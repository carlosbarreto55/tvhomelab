import SwiftUI

/// A remote key: a filled circle or capsule that darkens while pressed and
/// dims when disabled; reads well in light and dark mode.
struct KeyStyle: ButtonStyle {
    enum Shape {
        case circle
        case capsule
    }

    var shape: Shape = .circle
    /// Diameter of a circle, height of a capsule.
    var size: CGFloat = 44
    var tint: Color?

    func makeBody(configuration: Configuration) -> some View {
        KeyBody(configuration: configuration, style: self)
    }

    private struct KeyBody: View {
        let configuration: ButtonStyleConfiguration
        let style: KeyStyle
        @Environment(\.isEnabled) private var isEnabled

        var body: some View {
            let fill = Color.primary.opacity(configuration.isPressed ? 0.22 : 0.09)
            configuration.label
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(style.tint ?? Color.primary)
                .frame(width: style.shape == .circle ? style.size : nil, height: style.size)
                .frame(maxWidth: style.shape == .capsule ? .infinity : nil)
                .background {
                    switch style.shape {
                    case .circle: Circle().fill(fill)
                    case .capsule: Capsule().fill(fill)
                    }
                }
                .contentShape(style.shape == .circle ? AnyShape(Circle()) : AnyShape(Capsule()))
                .opacity(isEnabled ? 1 : 0.35)
                .animation(.easeOut(duration: 0.08), value: configuration.isPressed)
        }
    }
}

/// An arrow on the directional pad or a rocker: no fill until pressed.
struct ArrowKeyStyle: ButtonStyle {
    var size: CGFloat = 48

    func makeBody(configuration: Configuration) -> some View {
        ArrowBody(configuration: configuration, size: size)
    }

    private struct ArrowBody: View {
        let configuration: ButtonStyleConfiguration
        let size: CGFloat
        @Environment(\.isEnabled) private var isEnabled

        var body: some View {
            configuration.label
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Color.primary)
                .frame(width: size, height: size)
                .background(Circle().fill(Color.primary.opacity(configuration.isPressed ? 0.18 : 0)))
                .contentShape(Circle())
                .opacity(isEnabled ? 1 : 0.35)
                .animation(.easeOut(duration: 0.08), value: configuration.isPressed)
        }
    }
}
