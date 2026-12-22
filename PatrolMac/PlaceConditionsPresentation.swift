import SwiftUI

extension View {
    func placeConditionsPresentation(
        model: PlacesModel,
        isShowingDataSources: Binding<Bool>
    ) -> some View {
        overlay(alignment: .topLeading) {
            if let place = model.selectedPlace {
                PlaceConditionsPanel(model: model, place: place)
            }
        }
        .dataSourcesSheet(isPresented: isShowingDataSources)
    }
}
