import DomainTypes
import SwiftUI

extension View {
    func placeConditionsPresentation(
        model: PlacesModel,
        isShowingDataSources: Binding<Bool>
    ) -> some View {
        modifier(
            PlaceSidebarPresentation(model: model, isShowingDataSources: isShowingDataSources)
        )
    }
}

private enum MapCardContent: Hashable {
    case place(Place)
    case dataSources
}

private struct PlaceSidebarPresentation: ViewModifier {
    private static let slide = Animation.smooth(duration: 0.25)

    @State private var search = PlaceSearch.shared
    @State private var columnVisibility = NavigationSplitViewVisibility.automatic
    @State private var displayedCard: MapCardContent?

    let model: PlacesModel

    @Binding var isShowingDataSources: Bool

    func body(content: Content) -> some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {
            PlaceSidebar(model: model, query: $search.query)
                .navigationSplitViewColumnWidth(min: 260, ideal: 300)
        } detail: {
            content
                .safeAreaPadding(.leading, MapCardLayout.coveredWidth)
                .overlay(alignment: .topLeading) {
                    if let displayedCard {
                        card(displayedCard)
                            .id(displayedCard)
                            .transition(.move(edge: .bottom))
                    }
                }
        }
        .searchable(text: $search.query, placement: .sidebar, prompt: "Search Places")
        .onChange(of: search.query, initial: true) {
            if !search.query.isEmpty {
                columnVisibility = .all
            }
        }
        .onAppear {
            displayedCard = requestedCard
        }
        .onChange(of: isShowingDataSources) {
            if isShowingDataSources {
                model.selection = nil
            }
        }
        .onChange(of: model.selection) {
            if model.selection != nil {
                isShowingDataSources = false
            }
        }
        .onChange(of: requestedCard) {
            showRequestedCard()
        }
        .onChange(of: displayedCard) {
            if displayedCard == nil, requestedCard != nil {
                slideToRequestedCard()
            }
        }
    }

    private var requestedCard: MapCardContent? {
        if isShowingDataSources {
            return .dataSources
        }

        return model.selectedPlace.map(MapCardContent.place)
    }

    @ViewBuilder
    private func card(_ content: MapCardContent) -> some View {
        switch content {
        case .place(let place):
            PlaceConditionsPanel(model: model, place: place)
        case .dataSources:
            DataSourcesCard {
                isShowingDataSources = false
            }
        }
    }

    private func showRequestedCard() {
        guard displayedCard != nil, requestedCard != nil else {
            slideToRequestedCard()

            return
        }

        withTransaction(\.disablesAnimations, true) {
            displayedCard = nil
        }
    }

    private func slideToRequestedCard() {
        withAnimation(Self.slide) {
            displayedCard = requestedCard
        }
    }
}
