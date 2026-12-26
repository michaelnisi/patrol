import DomainTypes
import MapKit
import MockData
import SwiftUI

struct PlacesMapView: View {
    private static let selectedPlaceDistance: CLLocationDistance = 400_000
    private static let framingMargin = 0.2

    @Environment(\.scenePhase) private var scenePhase

    @Namespace private var mapScope

    @State private var model: PlacesModel
    @State private var position = MapCameraPosition.automatic
    @State private var isShowingDataSources = false

    init(model: PlacesModel = .live) {
        _model = State(initialValue: model)
    }

    var body: some View {
        @Bindable var model = model

        Map(position: $position, selection: $model.selection, scope: mapScope) {
            ForEach(model.mappablePlaces) { mappable in
                Marker(
                    mappable.place.name,
                    systemImage: mappable.place.icon,
                    coordinate: mappable.coordinate
                )
                .tag(mappable.id)
            }
        }
        .mapControlVisibility(.hidden)
        .placeConditionsPresentation(model: model, isShowingDataSources: $isShowingDataSources)
        .overlay(alignment: .topTrailing) {
            MapToolbar(scope: mapScope, isShowingDataSources: $isShowingDataSources)
        }
        .mapScope(mapScope)
        .ignoresSafeArea(.keyboard)
        .task {
            await model.load()

            if model.selectedPlace == nil {
                showAllPlaces()
            } else {
                showSelectedPlace()
            }

            await model.refreshPlaces()
        }
        .onOpenURL { url in
            guard let id = PlaceID(url: url) else {
                return
            }

            model.selection = id
        }
        .onChange(of: model.selection) {
            showSelectedPlace()
        }
        .onChange(of: scenePhase) {
            guard scenePhase == .active else {
                return
            }

            Task {
                await load()

                if let place = model.selectedPlace {
                    await model.refresh(place)
                }
            }
        }
    }

    private func showAllPlaces() {
        let bounds = model.mappablePlaces
            .map { MKMapRect(origin: MKMapPoint($0.coordinate), size: MKMapSize()) }
            .reduce(MKMapRect.null) { $0.union($1) }

        guard !bounds.isNull else {
            return
        }

        position = .rect(
            bounds.insetBy(
                dx: -bounds.width * Self.framingMargin, dy: -bounds.height * Self.framingMargin)
        )
    }

    private func showSelectedPlace() {
        guard let center = model.mappablePlaces.first(where: { $0.id == model.selection })
        else {
            return
        }

        withAnimation {
            position = .camera(
                MapCamera(
                    centerCoordinate: center.coordinate,
                    distance: Self.selectedPlaceDistance
                )
            )
        }
    }

    private func load() async {
        await model.load()
        await model.refreshPlaces()
    }
}

#Preview {
    PlacesMapView(model: .mock)
}

#Preview("Selected") {
    let model = PlacesModel.mock

    model.selection = MockData.SurfEntry.makePlace().id

    return PlacesMapView(model: model)
}

#Preview("Regular") {
    let model = PlacesModel.mock

    model.selection = MockData.SurfEntry.makePlace().id

    return PlacesMapView(model: model)
        .environment(\.horizontalSizeClass, .regular)
}

#Preview("Landscape") {
    let model = PlacesModel.mock

    model.selection = MockData.SurfEntry.makePlace().id

    return PlacesMapView(model: model)
        .environment(\.horizontalSizeClass, .compact)
        .environment(\.verticalSizeClass, .compact)
}

#Preview("Unlocated place") {
    PlacesMapView(model: .mockWithUnlocatedPlace)
}
