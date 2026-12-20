import DomainTypes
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
