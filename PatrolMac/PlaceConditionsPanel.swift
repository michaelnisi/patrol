import DomainTypes
import SwiftUI

struct PlaceConditionsPanel: View {
    private static let width: CGFloat = 380
    private static let maxHeight: CGFloat = 560

    let model: PlacesModel
    let place: Place

    var body: some View {
        VStack(spacing: 0) {
            header

            Divider()

            PlaceDetailContent(
                place: place,
                entry: model.entries[place.id],
                phase: model.phase(for: place),
                onRefresh: {
                    await model.refresh(place, policy: PlacesModel.pullToRefreshPolicy)
                }
            )
            .frame(maxHeight: .infinity)
        }
        .task(id: place.id) {
            await model.refresh(place)
        }
        .frame(width: Self.width)
        .frame(maxHeight: Self.maxHeight)
        .background(.background)
        .clipShape(.rect(cornerRadius: 20))
        .shadow(radius: 12)
        .padding()
    }

    private var header: some View {
        HStack {
            Text(place.name)
                .font(.headline)

            Spacer()

            if model.phase(for: place) == .loading, model.entries[place.id] != nil {
                ProgressView()
                    .controlSize(.small)
            }

            Button("Close", systemImage: "xmark") {
                model.selection = nil
            }
            .labelStyle(.iconOnly)
            .buttonStyle(.borderless)
        }
        .padding()
    }
}
