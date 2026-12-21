import DomainTypes
import SwiftUI

extension View {
    func placeConditionsPresentation(model: PlacesModel) -> some View {
        modifier(PlaceConditionsPresentation(model: model))
    }
}

private struct PlaceConditionsPresentation: ViewModifier {
    private static let initialDetent = PresentationDetent.height(220)

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    @State private var detent = Self.initialDetent
    @State private var sheetWidth = CGFloat.zero
    @State private var mapInset = CGFloat.zero

    let model: PlacesModel

    func body(content: Content) -> some View {
        content
            .safeAreaPadding(.leading, mapInset)
            .onChange(of: coveredLeadingWidth) {
                withAnimation {
                    mapInset = coveredLeadingWidth
                }
            }
            .sheet(isPresented: isShowingSheet, onDismiss: collapseSheet) {
                if let place = model.selectedPlace {
                    PlaceConditions(model: model, place: place)
                        .presentationDetents(
                            [Self.initialDetent, .medium, .large], selection: $detent
                        )
                        .presentationBackgroundInteraction(.enabled)
                        .presentationDragIndicator(.visible)
                        .presentationCompactAdaptation(.sheet)
                        .presentationPlacement(.leading)
                        .onGeometryChange(for: CGFloat.self) { proxy in
                            proxy.size.width
                        } action: { width in
                            sheetWidth = width
                        }
                }
            }
            .onChange(of: verticalSizeClass) {
                if verticalSizeClass == .compact {
                    collapseSheet()
                }
            }
            .overlay(alignment: .topLeading) {
                if !usesSheet, let place = model.selectedPlace {
                    PlaceConditionsPanel(model: model, place: place)
                }
            }
    }

    private var usesSheet: Bool {
        horizontalSizeClass == .compact || verticalSizeClass == .compact
    }

    private var coveredLeadingWidth: CGFloat {
        verticalSizeClass == .compact && model.selectedPlace != nil ? sheetWidth : 0
    }

    private var isShowingSheet: Binding<Bool> {
        Binding(
            get: { usesSheet && model.selectedPlace != nil },
            set: { isPresented in
                if !isPresented && usesSheet {
                    model.selection = nil
                }
            }
        )
    }

    private func collapseSheet() {
        detent = Self.initialDetent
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
