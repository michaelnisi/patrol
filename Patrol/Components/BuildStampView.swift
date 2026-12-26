import SwiftUI

struct BuildStampView: View {
    let version: String
    let stamp: BuildStamp?

    var body: some View {
        VStack(alignment: .leading) {
            if let stamp {
                Text(verbatim: "Version \(version), build \(stamp.build)")

                if let commit = stamp.commit {
                    Text(verbatim: "Commit \(commit)\(stamp.hasUncommittedChanges ? ", with uncommitted changes" : "")")
                }
            } else {
                Text(verbatim: "Version \(version)")
            }
        }
        .font(.footnote)
        .foregroundStyle(.secondary)
        .textSelection(.enabled)
    }
}

extension BuildStampView {
    init(bundle: Bundle) {
        self.init(
            version: bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "",
            stamp: BuildStamp.load(from: bundle)
        )
    }
}

#Preview("Uncommitted changes") {
    BuildStampView(
        version: "1.0",
        stamp: BuildStamp(build: "20261226.110833", commit: "4ad3913", hasUncommittedChanges: true)
    )
}

#Preview("No stamp") {
    BuildStampView(version: "1.0", stamp: nil)
}
