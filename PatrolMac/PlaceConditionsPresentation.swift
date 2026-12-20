import SwiftUI

extension View {
    func placeConditionsPresentation(model: PlacesModel) -> some View {
        overlay(alignment: .topLeading) {
            if let place = model.selectedPlace {
                PlaceConditionsPanel(model: model, place: place)
            }
        }
    }
}
