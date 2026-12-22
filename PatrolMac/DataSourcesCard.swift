import MapKit
import SwiftUI

struct DataSourcesCard: View {
    let onClose: () -> Void

    var body: some View {
        MapCard(title: Text("Data Sources"), onClose: onClose) {
            DataSourcesContent()
        }
    }
}

#Preview {
    Map()
        .safeAreaPadding(.leading, MapCardLayout.coveredWidth)
        .overlay(alignment: .topLeading) {
            DataSourcesCard(onClose: {})
        }
        .frame(width: 900, height: 640)
}
