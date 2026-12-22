import DomainTypes
import SwiftUI

extension View {
    func placeConditionsPresentation(model: PlacesModel) -> some View {
        modifier(PlaceConditionsPresentation(model: model))
    }
}

private struct PlaceConditionsPresentation: ViewModifier {
    private static let searchDetent = PresentationDetent.height(120)
    private static let placeDetent = PresentationDetent.height(220)

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    @State private var detent = Self.searchDetent
    @State private var sheetWidth = CGFloat.zero
    @State private var isSearching = false

    let model: PlacesModel

    func body(content: Content) -> some View {
        content
            .padding(.trailing, -coveredLeadingWidth)
            .sheet(isPresented: isShowingSheet) {
                PlaceNavigator(model: model, isSearching: $isSearching)
                    .presentationDetents(
                        [Self.searchDetent, Self.placeDetent, .medium, .large],
                        selection: $detent
                    )
                    .presentationBackgroundInteraction(.enabled(upThrough: .medium))
                    .presentationDragIndicator(.visible)
                    .presentationCompactAdaptation(.sheet)
                    .presentationPlacement(.leading)
                    .interactiveDismissDisabled()
                    .onGeometryChange(for: CGFloat.self) { proxy in
                        proxy.size.width
                    } action: { width in
                        sheetWidth = width
                    }
            }
            .onChange(of: verticalSizeClass) {
                if verticalSizeClass == .compact {
                    detent = restingDetent
                }
            }
            .onChange(of: model.selection) {
                if model.selection != nil, [Self.searchDetent, .large].contains(detent) {
                    detent = Self.placeDetent
                }
            }
            .onChange(of: isSearching) {
                if isSearching {
                    detent = .large
                }
            }
            .overlay(alignment: .topLeading) {
                if !usesSheet {
                    PlaceNavigatorPanel(model: model, isSearching: $isSearching)
                }
            }
    }

    private var usesSheet: Bool {
        horizontalSizeClass == .compact || verticalSizeClass == .compact
    }

    private var coveredLeadingWidth: CGFloat {
        verticalSizeClass == .compact ? sheetWidth : 0
    }

    private var restingDetent: PresentationDetent {
        model.selection == nil ? Self.searchDetent : Self.placeDetent
    }

    private var isShowingSheet: Binding<Bool> {
        Binding(
            get: { usesSheet },
            set: { _ in }
        )
    }
}

private struct PlaceNavigatorPanel: View {
    private static let width: CGFloat = 380
    private static let maxHeight: CGFloat = 560

    let model: PlacesModel

    @Binding var isSearching: Bool

    var body: some View {
        PlaceNavigator(model: model, isSearching: $isSearching)
            .frame(width: Self.width)
            .frame(maxHeight: Self.maxHeight)
            .background(.regularMaterial)
            .clipShape(.rect(cornerRadius: 20))
            .shadow(radius: 12)
            .padding()
    }
}
