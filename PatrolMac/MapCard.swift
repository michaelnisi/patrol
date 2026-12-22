import MapKit
import SwiftUI

enum MapCardLayout {
    static let width: CGFloat = 340
    static let margin: CGFloat = 16
    static let cornerRadius: CGFloat = 24
    static let titleInset: CGFloat = 44
    static let coveredWidth = width + margin * 2
}

struct MapCard<Accessory: View, Content: View>: View {
    let title: Text
    let onClose: () -> Void
    let accessory: Accessory
    let content: Content

    init(
        title: Text,
        onClose: @escaping () -> Void,
        @ViewBuilder accessory: () -> Accessory,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.onClose = onClose
        self.accessory = accessory()
        self.content = content()
    }

    var body: some View {
        VStack(spacing: 0) {
            header

            content
                .frame(maxHeight: .infinity, alignment: .top)
        }
        .frame(width: MapCardLayout.width)
        .frame(maxHeight: .infinity)
        .glassEffect(in: .rect(cornerRadius: MapCardLayout.cornerRadius))
        .padding(MapCardLayout.margin)
    }

    private var header: some View {
        ZStack {
            title
                .font(.headline)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .padding(.horizontal, MapCardLayout.titleInset)

            HStack {
                accessory

                Spacer()

                Button("Close", systemImage: "xmark", role: .close, action: onClose)
                    .labelStyle(.iconOnly)
                    .buttonStyle(.glass)
                    .buttonBorderShape(.circle)
            }
        }
        .padding()
    }
}

extension MapCard where Accessory == EmptyView {
    init(title: Text, onClose: @escaping () -> Void, @ViewBuilder content: () -> Content) {
        self.init(title: title, onClose: onClose, accessory: { EmptyView() }, content: content)
    }
}

#Preview {
    Map()
        .safeAreaPadding(.leading, MapCardLayout.coveredWidth)
        .overlay(alignment: .topLeading) {
            MapCard(title: Text("Card"), onClose: {}) {
                Text("Content")
            }
        }
        .frame(width: 900, height: 640)
}
