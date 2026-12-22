import DomainTypes
import MockData
import SwiftUI

struct PlaceNavigator: View {
    let model: PlacesModel

    @Binding var isSearching: Bool
    @Binding var isShowingDataSources: Bool

    @State private var query = ""

    var body: some View {
        NavigationStack {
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
            .searchPresentationToolbarBehavior(.avoidHidingContent)
        }
        .sheet(isPresented: isShowingPlace) {
            if let place = model.selectedPlace {
                PlaceCard(model: model, place: place)
                    .dataSourcesSheet(isPresented: $isShowingDataSources)
            }
        }
        .dataSourcesSheet(isPresented: isShowingDataSourcesOverSearch)
    }

    private var isShowingPlace: Binding<Bool> {
        Binding(
            get: { model.selectedPlace != nil },
            set: { isPresented in
                if !isPresented {
                    model.selection = nil
                }
            }
        )
    }

    private var isShowingDataSourcesOverSearch: Binding<Bool> {
        Binding(
            get: { isShowingDataSources && model.selectedPlace == nil },
            set: { isShowingDataSources = $0 }
        )
    }

    private func select(_ place: Place) {
        query = ""
        isSearching = false
        model.selection = place.id
    }
}

struct PlaceCard: View {
    private static let restingDetent = PresentationDetent.height(220)

    @Environment(\.verticalSizeClass) private var verticalSizeClass

    @State private var detent = Self.restingDetent

    let model: PlacesModel
    let place: Place

    var body: some View {
        NavigationStack {
            PlaceConditions(model: model, place: place)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button(role: .close) {
                            model.selection = nil
                        }
                    }
                }
        }
        .presentationDetents(
            [Self.restingDetent, .medium, .translucentFullHeight], selection: $detent
        )
        .presentationBackgroundInteraction(.enabled)
        .presentationDragIndicator(.visible)
        .presentationCompactAdaptation(.sheet)
        .presentationPlacement(.leading)
        .interactiveDismissDisabled()
        .onChange(of: verticalSizeClass) {
            if verticalSizeClass == .compact {
                detent = Self.restingDetent
            }
        }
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
    @Previewable @State var isShowingDataSources = false

    let model = PlacesModel.mock

    PlaceNavigator(
        model: model,
        isSearching: $isSearching,
        isShowingDataSources: $isShowingDataSources
    )
    .task {
        await model.load()
    }
}

#Preview("Place") {
    let model = PlacesModel.mock

    PlaceCard(model: model, place: MockData.SurfEntry.makePlace())
        .task {
            await model.load()
        }
}
