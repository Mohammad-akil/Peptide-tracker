import SwiftUI

/// Apple's own Health icon in the app-icon shape: never recoloured or
/// animated, and always beside the words "Apple Health". The hairline keeps
/// its white tile visible on white cards.
struct AppleHealthIcon: View {
    var size: CGFloat = 30

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: size * 0.225, style: .continuous)
        Image("AppleHealthIcon")
            .resizable()
            .scaledToFit()
            // The file has a clear margin: its tile is 462 of 512 points.
            .frame(width: size * 512 / 462, height: size * 512 / 462)
            .frame(width: size, height: size)
            .clipShape(shape)
            .overlay(shape.strokeBorder(AppTheme.ColorToken.separator, lineWidth: 0.5))
            .accessibilityHidden(true)
    }
}
