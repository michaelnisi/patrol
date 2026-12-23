import DomainTypes
import SwiftUI

extension View {
    func placeConditionsPresentation(
        model: PlacesModel,
        isShowingDataSources: Binding<Bool>
    ) -> some View {
        modifier(
            PlaceConditionsPresentation(model: model, isShowingDataSources: isShowingDataSources)
        )
    }
}

extension PresentationDetent {
    static let translucentFullHeight = Self.fraction(0.999)
}

private struct PlaceConditionsPresentation: ViewModifier {
    private static let searchDetent = PresentationDetent.height(120)

    @Environment(\.verticalSizeClass) private var verticalSizeClass

    @State private var detent = Self.searchDetent
    @State private var sheetWidth = CGFloat.zero
    @State private var isSearching = false

    let model: PlacesModel

    @Binding var isShowingDataSources: Bool

    func body(content: Content) -> some View {
        content
            .padding(.trailing, -coveredLeadingWidth)
            .sheet(isPresented: .constant(true)) {
                PlaceNavigator(
                    model: model,
                    isSearching: $isSearching,
                    isShowingDataSources: $isShowingDataSources
                )
                .presentationDetents(
                    [Self.searchDetent, .medium, .translucentFullHeight],
                    selection: $detent
                )
                .presentationBackgroundInteraction(.enabled)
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
                    detent = Self.searchDetent
                }
            }
            .onChange(of: model.selection) {
                if model.selection != nil {
                    isShowingDataSources = false
                    detent = Self.searchDetent
                }
            }
            .onChange(of: isShowingDataSources) {
                if isShowingDataSources {
                    model.selection = nil
                    detent = Self.searchDetent
                }
            }
            .onChange(of: isSearching) {
                if isSearching {
                    detent = .translucentFullHeight
                } else if model.selection == nil {
                    detent = .medium
                }
            }
    }

    private var coveredLeadingWidth: CGFloat {
        verticalSizeClass == .compact ? sheetWidth : 0
    }
}
