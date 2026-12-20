import SwiftUI

extension View {
    func placeConditionsPresentation(model: PlacesModel) -> some View {
        modifier(PlaceConditionsPresentation(model: model))
    }
}

private struct PlaceConditionsPresentation: ViewModifier {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    let model: PlacesModel

    func body(content: Content) -> some View {
        content
            .sheet(isPresented: isShowingSheet) {
                if let place = model.selectedPlace {
                    PlaceConditions(model: model, place: place)
                        .presentationDetents([.height(220), .medium, .large])
                        .presentationBackgroundInteraction(.enabled)
                        .presentationDragIndicator(.visible)
                }
            }
            .overlay(alignment: .topLeading) {
                if isRegularWidth, let place = model.selectedPlace {
                    PlaceConditionsPanel(model: model, place: place)
                }
            }
    }

    private var isRegularWidth: Bool {
        horizontalSizeClass == .regular
    }

    private var isShowingSheet: Binding<Bool> {
        Binding(
            get: { !isRegularWidth && model.selectedPlace != nil },
            set: { isPresented in
                if !isPresented {
                    model.selection = nil
                }
            }
        )
    }
}
