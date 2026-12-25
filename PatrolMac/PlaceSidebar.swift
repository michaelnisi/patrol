import AppIntents
import DomainTypes
import MockData
import SwiftUI

struct PlaceSidebar: View {
    let model: PlacesModel

    @Binding var query: String

    var body: some View {
        @Bindable var model = model

        List(selection: $model.selection) {
            Section("Places") {
                ForEach(model.places(matching: query)) { place in
                    Label(place.name, systemImage: place.icon)
                }
            }
        }
        .appEntityIdentifier(forSelectionType: PlaceID.self) { id in
            EntityIdentifier(placeID: id)
        }
        .overlay {
            if !query.isEmpty, model.places(matching: query).isEmpty {
                ContentUnavailableView.search(text: query)
            }
        }
    }
}

#Preview {
    @Previewable @State var query = ""

    let model = PlacesModel.mock

    PlaceSidebar(model: model, query: $query)
        .frame(width: 300, height: 600)
        .task {
            await model.load()
        }
}
