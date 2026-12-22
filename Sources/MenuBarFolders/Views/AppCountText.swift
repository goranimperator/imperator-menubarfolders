/// How many apps a folder holds, as its row says it.
nonisolated func appCountText(_ count: Int) -> String {
    count == 1 ? "1 app" : "\(count) apps"
}
