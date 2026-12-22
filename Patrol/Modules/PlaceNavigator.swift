import DomainTypes
import MockData
import SwiftUI

struct PlaceNavigator: View {
    let model: PlacesModel

    @Binding var isSearching: Bool

    @State private var query = ""

    var body: some View {
        NavigationStack(path: path) {
            List(model.places(matching: query)) { place in
                Button {
                    select(place)
                } label: {
                    Label(place.name, systemImage: place.icon)
                }
                .tint(.primary)
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .overlay {
                if !query.isEmpty, model.places(matching: query).isEmpty {
                    ContentUnavailableView.search(text: query)
                }
            }
            .navigationTitle("Places")
            .toolbarTitleDisplayMode(.inline)
            .searchable(
                text: $query,
                isPresented: $isSearching,
                placement: .navigationBarDrawer(displayMode: .always),
                prompt: "Search Places"
            )
            .navigationDestination(for: PlaceID.self) { id in
                if let place = model.places.first(where: { $0.id == id }) {
                    PlaceConditions(model: model, place: place)
                }
            }
        }
    }

    private var path: Binding<[PlaceID]> {
        Binding(
            get: { model.selection.map { [$0] } ?? [] },
            set: { model.selection = $0.last }
        )
    }

    private func select(_ place: Place) {
        query = ""
        isSearching = false
        model.selection = place.id
    }
}

struct PlaceConditions: View {
    let model: PlacesModel
    let place: Place

    var body: some View {
        PlaceDetailView(
            place: place,
            entry: model.entries[place.id],
            phase: model.phase(for: place),
            onRefresh: {
                await model.refresh(place, policy: PlacesModel.pullToRefreshPolicy)
            }
        )
        .toolbarTitleDisplayMode(.inline)
        .task(id: place.id) {
            await model.refresh(place)
        }
    }
}

#Preview("At Rest") {
    @Previewable @State var isSearching = false

    let model = PlacesModel.mock

    PlaceNavigator(model: model, isSearching: $isSearching)
        .task {
            await model.load()
        }
}

#Preview("Place") {
    @Previewable @State var isSearching = false

    let model = PlacesModel.mock

    PlaceNavigator(model: model, isSearching: $isSearching)
        .task {
            await model.load()

            model.selection = MockData.SurfEntry.makePlace().id
        }
}
