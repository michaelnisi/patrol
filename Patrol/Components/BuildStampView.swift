import SwiftUI

struct BuildStampView: View {
    let version: String
    let stamp: BuildStamp?

    var body: some View {
        VStack(alignment: .leading) {
            if let stamp {
                Text(verbatim: "Version \(version), build \(stamp.build)")

                if let commit = stamp.commit {
                    Text(verbatim: commitLine(commit, hasUncommittedChanges: stamp.hasUncommittedChanges))
                }
            } else {
                Text(verbatim: "Version \(version)")
            }
        }
        .font(.footnote)
        .foregroundStyle(.secondary)
        .textSelection(.enabled)
    }

    private func commitLine(_ commit: String, hasUncommittedChanges: Bool) -> String {
        hasUncommittedChanges ? "Commit \(commit), with uncommitted changes" : "Commit \(commit)"
    }
}

extension BuildStampView {
    init(bundle: Bundle) {
        let version = bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String

        self.init(version: version ?? "", stamp: BuildStamp.load(from: bundle))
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
