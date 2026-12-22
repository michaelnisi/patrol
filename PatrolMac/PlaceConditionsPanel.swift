import DomainTypes
import MapKit
import MockData
import SwiftUI

struct PlaceConditionsPanel: View {
    static let coveredWidth = width + margin * 2

    private static let width: CGFloat = 340
    private static let margin: CGFloat = 16
    private static let cornerRadius: CGFloat = 24
    private static let titleInset: CGFloat = 44

    let model: PlacesModel
    let place: Place

    var body: some View {
        VStack(spacing: 0) {
            header

            PlaceDetailContent(
                place: place,
                entry: model.entries[place.id],
                phase: model.phase(for: place),
                onRefresh: {
                    await model.refresh(place, policy: PlacesModel.pullToRefreshPolicy)
                }
            )
            .scrollContentBackground(.hidden)
            .listStyle(.sidebar)
            .frame(maxHeight: .infinity)
        }
        .task(id: place.id) {
            await model.refresh(place)
        }
        .frame(width: Self.width)
        .frame(maxHeight: .infinity)
        .glassEffect(in: .rect(cornerRadius: Self.cornerRadius))
        .padding(Self.margin)
    }

    private var header: some View {
        ZStack {
            Text(place.name)
                .font(.headline)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .padding(.horizontal, Self.titleInset)

            HStack {
                if model.phase(for: place) == .loading, model.entries[place.id] != nil {
                    ProgressView()
                        .controlSize(.small)
                }

                Spacer()

                Button("Close", systemImage: "xmark", role: .close) {
                    model.selection = nil
                }
                .labelStyle(.iconOnly)
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
            }
        }
        .padding()
    }
}

#Preview {
    let model = PlacesModel.mock

    Map()
        .safeAreaPadding(.leading, PlaceConditionsPanel.coveredWidth)
        .overlay(alignment: .topLeading) {
            PlaceConditionsPanel(model: model, place: MockData.SurfEntry.makePlace())
        }
        .frame(width: 900, height: 640)
}
