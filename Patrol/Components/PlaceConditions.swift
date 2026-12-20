import DomainTypes
import SwiftUI

struct PlaceConditions: View {
    let model: PlacesModel
    let place: Place

    var body: some View {
        NavigationStack {
            PlaceDetailView(
                place: place,
                entry: model.entries[place.id],
                phase: model.phase(for: place),
                onRefresh: {
                    await model.refresh(place, policy: PlacesModel.pullToRefreshPolicy)
                }
            )
            .toolbarTitleDisplayMode(.inline)
        }
        .task(id: place.id) {
            await model.refresh(place)
        }
    }
}

struct PlaceConditionsPanel: View {
    private static let width: CGFloat = 380
    private static let maxHeight: CGFloat = 560

    let model: PlacesModel
    let place: Place

    var body: some View {
        PlaceConditions(model: model, place: place)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark") {
                        model.selection = nil
                    }
                }
            }
            .frame(width: Self.width)
            .frame(maxHeight: Self.maxHeight)
            .clipShape(.rect(cornerRadius: 20))
            .shadow(radius: 12)
            .padding()
    }
}
