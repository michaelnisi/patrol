import AppIntents
import DomainTypes
import MapKit
import MockData
import SwiftUI

struct PlaceConditionsPanel: View {
    let model: PlacesModel
    let place: Place

    var body: some View {
        MapCard(title: Text(place.name)) {
            model.selection = nil
        } accessory: {
            if model.phase(for: place) == .loading, model.entries[place.id] != nil {
                ProgressView()
                    .controlSize(.small)
            }
        } content: {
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
        }
        .appEntityIdentifier(EntityIdentifier(placeID: place.id))
        .task(id: place.id) {
            await model.refresh(place)
        }
    }
}

#Preview {
    let model = PlacesModel.mock

    Map()
        .safeAreaPadding(.leading, MapCardLayout.coveredWidth)
        .overlay(alignment: .topLeading) {
            PlaceConditionsPanel(model: model, place: MockData.SurfEntry.makePlace())
        }
        .frame(width: 900, height: 640)
}
