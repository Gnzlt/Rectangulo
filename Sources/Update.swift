import Foundation

let repository = "Gnzlt/Rectangulo"

/// Whether a release tag such as "v1.10" is newer than a version such as "1.9". False if either isn't a version.
func isNewer(_ tag: String, than version: String) -> Bool {
    func numbers(_ text: String) -> [Int]? {
        let parts = text.drop { $0 == "v" }.split(separator: ".", omittingEmptySubsequences: false).map { Int($0) }
        return parts.contains(nil) ? nil : parts.compactMap { $0 }
    }
    guard var a = numbers(tag), var b = numbers(version) else { return false }
    while a.count < b.count { a.append(0) }
    while b.count < a.count { b.append(0) }
    return b.lexicographicallyPrecedes(a)
}

/// Asks GitHub for the latest release's tag. Calls back on the main thread, and only if there is one.
func fetchLatestTag(of repository: String, then: @escaping (String) -> Void) {
    struct Release: Decodable { let tag_name: String }
    let url = URL(string: "https://api.github.com/repos/\(repository)/releases/latest")!
    let session = URLSession(configuration: .ephemeral)
    session.dataTask(with: URLRequest(url: url, timeoutInterval: 10)) { data, _, _ in
        guard let data, let release = try? JSONDecoder().decode(Release.self, from: data) else { return }
        DispatchQueue.main.async { then(release.tag_name) }
    }.resume()
    session.finishTasksAndInvalidate()
}
