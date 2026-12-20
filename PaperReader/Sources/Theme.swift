import SwiftUI

enum Palette {
    static let paper = Color(red: 0.957, green: 0.937, blue: 0.902)
    static let card = Color(red: 1.0, green: 0.980, blue: 0.953)
    static let ink = Color(red: 0.114, green: 0.098, blue: 0.078)
    static let muted = Color(red: 0.427, green: 0.392, blue: 0.353)
    static let line = Color(red: 0.894, green: 0.851, blue: 0.784)
    static let accent = Color(red: 0.549, green: 0.231, blue: 0.118)
    static let accentSoft = Color(red: 0.953, green: 0.882, blue: 0.839)
    static let pin = Color(red: 0.965, green: 0.886, blue: 0.659)
}

enum ReadingFont {
    static func title(_ size: CGFloat) -> Font {
        .custom("Songti SC", size: size)
    }

    static func body(_ size: CGFloat) -> Font {
        .system(size: size)
    }
}

struct PaperCardBackground: ViewModifier {
    var selected = false

    func body(content: Content) -> some View {
        content
            .background(Palette.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(selected ? Palette.accent : Palette.line, lineWidth: selected ? 1.5 : 1)
            )
    }
}

extension View {
    func paperCard(selected: Bool = false) -> some View {
        modifier(PaperCardBackground(selected: selected))
    }
}
