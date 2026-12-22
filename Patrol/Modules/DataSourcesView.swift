import SwiftUI

struct DataSourcesView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            DataSourcesContent()
                .navigationTitle("Data Sources")
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button(role: .close) {
                            dismiss()
                        }
                    }
                }
        }
    }
}

struct DataSourcesContent: View {
    var body: some View {
        Text("Credits for the sources of Patrol's conditions will appear here.")
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .padding()
    }
}

extension View {
    func dataSourcesSheet(isPresented: Binding<Bool>) -> some View {
        sheet(isPresented: isPresented) {
            DataSourcesView()
                .presentationDetents([.medium, .large])
        }
    }
}

#Preview {
    DataSourcesView()
}
