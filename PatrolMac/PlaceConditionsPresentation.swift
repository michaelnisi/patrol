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

private struct PlaceSidebarPresentation: ViewModifier {
    @State private var query = ""

    let model: PlacesModel

    @Binding var isShowingDataSources: Bool

    func body(content: Content) -> some View {
        NavigationSplitView {
            PlaceSidebar(model: model, query: $query)
                .navigationSplitViewColumnWidth(min: 260, ideal: 300)
        } detail: {
            content
                .safeAreaPadding(.leading, coveredLeadingWidth)
                .overlay(alignment: .topLeading) {
                    if let place = model.selectedPlace {
                        PlaceConditionsPanel(model: model, place: place)
                    }
                }
        }
        .searchable(text: $query, placement: .sidebar, prompt: "Search Places")
        .dataSourcesSheet(isPresented: $isShowingDataSources)
    }

    private var coveredLeadingWidth: CGFloat {
        model.selectedPlace == nil ? 0 : PlaceConditionsPanel.coveredWidth
    }
}
