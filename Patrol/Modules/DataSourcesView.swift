import SwiftUI

struct DataSourcesView: View {
    let onClose: () -> Void

    var body: some View {
        NavigationStack {
            DataSourcesContent()
                .navigationTitle("Data Sources")
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button(role: .close) {
                            onClose()
                        }
                    }
                }
        }
    }
}

struct DataSourcesContent: View {
    var body: some View {
        VStack(alignment: .leading) {
            Text("Credits for the sources of Patrol's conditions will appear here.")
                .foregroundStyle(.secondary)

            Spacer()

            BuildStampView(bundle: .main)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding()
    }
}

#Preview {
    DataSourcesView(onClose: {})
}
