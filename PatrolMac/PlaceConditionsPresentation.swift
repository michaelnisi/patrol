import SwiftUI

extension View {
    func placeConditionsPresentation(model: PlacesModel) -> some View {
        modifier(PlaceSidebarPresentation(model: model))
    }
}

private struct PlaceSidebarPresentation: ViewModifier {
    private static let slide = Animation.smooth(duration: 0.25)

    @State private var search = PlaceSearch.shared
    @State private var columnVisibility = NavigationSplitViewVisibility.automatic

    let model: PlacesModel

    func body(content: Content) -> some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {
            PlaceSidebar(model: model, query: $search.query)
                .navigationSplitViewColumnWidth(min: 260, ideal: 300)
        } detail: {
            content
                .safeAreaPadding(.leading, MapCardLayout.coveredWidth)
                .overlay(alignment: .topLeading) {
                    if model.card != nil {
                        ZStack {
                            card
                                .id(model.card)
                                .transition(
                                    AsymmetricTransition(
                                        insertion: .move(edge: .bottom),
                                        removal: ImmediateRemoval()
                                    )
                                )
                        }
                        .transition(.move(edge: .bottom))
                    }
                }
                .animation(Self.slide, value: model.card)
        }
        .searchable(text: $search.query, placement: .sidebar, prompt: "Search Places")
        .onChange(of: search.query, initial: true) {
            if !search.query.isEmpty {
                columnVisibility = .all
            }
        }
    }

    @ViewBuilder
    private var card: some View {
        switch model.card {
        case .place:
            if let place = model.selectedPlace {
                PlaceConditionsPanel(model: model, place: place)
            }
        case .dataSources:
            DataSourcesCard(onClose: model.dismissCard)
        case nil:
            EmptyView()
        }
    }
}

private struct ImmediateRemoval: Transition {
    func body(content: Content, phase: TransitionPhase) -> some View {
        content
            .opacity(phase.isIdentity ? 1 : 0)
            .animation(nil, value: phase)
    }
}
