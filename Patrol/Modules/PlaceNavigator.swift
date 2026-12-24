import DomainTypes
import MockData
import SwiftUI

struct PlaceNavigator: View {
    let model: PlacesModel

    @Binding var isSearching: Bool
    @Binding var isShowingDataSources: Bool

    @State private var query = ""
    @State private var presentedCard: NavigatorCard?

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
        .sheet(isPresented: isPresentingPlace, onDismiss: presentRequestedCard) {
            if case .place(let place) = presentedCard {
                PlaceCard(model: model, place: place)
                    .cardPresentation()
            }
        }
        .sheet(isPresented: isPresentingDataSources, onDismiss: presentRequestedCard) {
            DataSourcesView()
                .cardPresentation()
        }
        .onAppear {
            presentedCard = requestedCard
        }
        .onChange(of: requestedCard) {
            showRequestedCard()
        }
    }

    private var requestedCard: NavigatorCard? {
        if isShowingDataSources {
            return .dataSources
        }

        return model.selectedPlace.map(NavigatorCard.place)
    }

    private var isPresentingPlace: Binding<Bool> {
        Binding(
            get: {
                if case .place = presentedCard {
                    return true
                }

                return false
            },
            set: { isPresented in
                if !isPresented {
                    model.selection = nil
                }
            }
        )
    }

    private var isPresentingDataSources: Binding<Bool> {
        Binding(
            get: { presentedCard == .dataSources },
            set: { isPresented in
                if !isPresented {
                    isShowingDataSources = false
                }
            }
        )
    }

    private func showRequestedCard() {
        switch (presentedCard, requestedCard) {
        case (nil, _), (.place, .place):
            presentedCard = requestedCard
        case (_, nil):
            presentedCard = nil
        default:
            withTransaction(\.disablesAnimations, true) {
                presentedCard = nil
            }
        }
    }

    private func presentRequestedCard() {
        presentedCard = requestedCard
    }

    private func select(_ place: Place) {
        query = ""
        isSearching = false
        model.selection = place.id
    }
}

private enum NavigatorCard: Equatable {
    case place(Place)
    case dataSources
}

extension View {
    fileprivate func cardPresentation() -> some View {
        modifier(CardPresentation())
    }
}

private struct CardPresentation: ViewModifier {
    private static let restingDetent = PresentationDetent.height(220)

    @Environment(\.verticalSizeClass) private var verticalSizeClass

    @State private var detent = Self.restingDetent

    func body(content: Content) -> some View {
        content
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

struct PlaceCard: View {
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
