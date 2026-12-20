import DomainTypes
import MapKit
import MockData
import SwiftUI

struct PlacesMapView: View {
    private static let selectedPlaceDistance: CLLocationDistance = 400_000
    private static let framingMargin = 0.2
    private static let panelWidth: CGFloat = 380
    private static let panelMaxHeight: CGFloat = 560

    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var model: PlacesModel
    @State private var position = MapCameraPosition.automatic

    init(model: PlacesModel = .live) {
        _model = State(initialValue: model)
    }

    var body: some View {
        @Bindable var model = model

        Map(position: $position, selection: $model.selection) {
            ForEach(model.mappablePlaces) { mappable in
                Marker(
                    mappable.place.name,
                    systemImage: mappable.place.icon,
                    coordinate: mappable.coordinate
                )
                .tag(mappable.id)
            }
        }
        .sheet(isPresented: isShowingSheet) {
            if let place = model.selectedPlace {
                conditions(for: place)
                    .presentationDetents([.height(220), .medium, .large])
                    .presentationBackgroundInteraction(.enabled)
                    .presentationDragIndicator(.visible)
            }
        }
        .overlay(alignment: .topLeading) {
            if isRegularWidth, let place = model.selectedPlace {
                panel(for: place)
            }
        }
        .task {
            await model.load()

            showAllPlaces()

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

    private func conditions(for place: Place) -> some View {
        NavigationStack {
            PlaceDetailView(
                place: place,
                entry: model.entries[place.id],
                phase: model.phase(for: place),
                onRefresh: {
                    await model.refresh(place, policy: PlacesModel.pullToRefreshPolicy)
                }
            )
            .navigationBarTitleDisplayMode(.inline)
        }
        .task(id: place.id) {
            await model.refresh(place)
        }
    }

    private func panel(for place: Place) -> some View {
        conditions(for: place)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark") {
                        model.selection = nil
                    }
                }
            }
            .frame(width: Self.panelWidth)
            .frame(maxHeight: Self.panelMaxHeight)
            .clipShape(.rect(cornerRadius: 20))
            .shadow(radius: 12)
            .padding()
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

#Preview("Unlocated place") {
    PlacesMapView(model: .mockWithUnlocatedPlace)
}
