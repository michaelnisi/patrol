import MapKit
import SwiftUI

struct MapToolbar: View {
    let scope: Namespace.ID

    @State private var isShowingAttribution = false

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            if isShowingAttribution {
                AttributionPlaceholder()
                    .glassEffect(in: .rect(cornerRadius: 20))
                    .transition(.opacity.combined(with: .scale(scale: 0.9, anchor: .topTrailing)))
            }

            VStack(spacing: 12) {
                Button("Data Sources", systemImage: "info.circle") {
                    withAnimation {
                        isShowingAttribution.toggle()
                    }
                }
                .labelStyle(.iconOnly)
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
                .controlSize(.large)
                .accessibilityAddTraits(isShowingAttribution ? .isSelected : [])

                MapCompass(scope: scope)
            }
        }
        .padding()
    }
}

struct AttributionPlaceholder: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Data Sources")
                .font(.headline)

            Text("Credits for the sources of Patrol's conditions will appear here.")
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding()
        .frame(width: 260, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    @Previewable @Namespace var scope

    MapToolbar(scope: scope)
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
            MapToolbar(scope: scope)
        }
        .mapScope(scope)
}
