import MapKit
import SwiftUI

struct MapToolbar: View {
    let scope: Namespace.ID

    @Binding var isShowingDataSources: Bool

    var body: some View {
        VStack(spacing: 12) {
            Button("Data Sources", systemImage: "info.circle") {
                isShowingDataSources = true
            }
            .labelStyle(.iconOnly)
            .buttonStyle(.glass)
            .buttonBorderShape(.circle)
            .controlSize(.large)

            MapCompass(scope: scope)
        }
        .padding()
    }
}

#Preview {
    @Previewable @Namespace var scope

    MapToolbar(scope: scope, isShowingDataSources: .constant(false))
}

#Preview("Rotated Map") {
    @Previewable @Namespace var scope

    let camera = MapCamera(
        centerCoordinate: CLLocationCoordinate2D(latitude: 43.6, longitude: -6.0),
        distance: 400_000,
        heading: 60
    )

    Map(initialPosition: .camera(camera), scope: scope)
        .mapControlVisibility(.hidden)
        .overlay(alignment: .topTrailing) {
            MapToolbar(scope: scope, isShowingDataSources: .constant(false))
        }
        .mapScope(scope)
}
