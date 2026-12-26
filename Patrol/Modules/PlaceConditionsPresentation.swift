import DomainTypes
import SwiftUI

extension View {
    func placeConditionsPresentation(model: PlacesModel) -> some View {
        modifier(PlaceConditionsPresentation(model: model))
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

    func body(content: Content) -> some View {
        content
            .padding(.trailing, -coveredLeadingWidth)
            .sheet(isPresented: .constant(true)) {
                PlaceNavigator(model: model, isSearching: $isSearching)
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
            .onChange(of: model.card) {
                if model.card != nil {
                    collapseSearchImmediately()
                }
            }
            .onChange(of: isSearching) {
                if isSearching {
                    detent = .translucentFullHeight
                } else if model.card == nil {
                    detent = .medium
                }
            }
    }

    private func collapseSearchImmediately() {
        var transaction = Transaction(animation: nil)

        transaction.disablesAnimations = true

        withTransaction(transaction) {
            detent = Self.searchDetent
        }
    }

    private var coveredLeadingWidth: CGFloat {
        verticalSizeClass == .compact ? sheetWidth : 0
    }
}
