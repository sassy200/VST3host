import Foundation

/// File storage shared by the host app and the AUv3 extension.
/// Uses the App Group container when it is available. Without it (for example after
/// re-signing with a free Apple ID) it falls back to the process's own
/// Application Support folder, which the app and extension do NOT share.
public enum SharedStorage {
    public static let groupIdentifier = "group.com.example.vst3host"

    public enum Folder: String, CaseIterable {
        case plugins = "Plugins"
        case presets = "Presets"
        case licenses = "Licenses"
        case logs = "Logs"
        case macApplicationSupport = "MacLibrary/Application Support"
        case macPreferences = "MacLibrary/Preferences"
        case macDocuments = "MacHome/Documents"
    }

    public static var groupContainerURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: groupIdentifier)
    }

    public static var isUsingAppGroup: Bool { groupContainerURL != nil }

    public static var rootURL: URL {
        if let group = groupContainerURL {
            return group.appendingPathComponent("VST3Host", isDirectory: true)
        }
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("VST3Host", isDirectory: true)
    }

    public static func url(for folder: Folder) -> URL {
        rootURL.appendingPathComponent(folder.rawValue, isDirectory: true)
    }

    /// Creates the whole folder tree. Safe to call repeatedly.
    @discardableResult
    public static func prepare() throws -> URL {
        let fm = FileManager.default
        for folder in Folder.allCases {
            try fm.createDirectory(at: url(for: folder), withIntermediateDirectories: true)
        }
        return rootURL
    }

    /// All .vst3 bundles in the shared Plugins folder, sorted by name.
    public static func installedPlugins() -> [URL] {
        let contents = (try? FileManager.default.contentsOfDirectory(
            at: url(for: .plugins),
            includingPropertiesForKeys: nil,
            options: [.skipsHiddenFiles])) ?? []
        return contents
            .filter { $0.pathExtension.lowercased() == "vst3" }
            .sorted { $0.lastPathComponent.localizedCaseInsensitiveCompare($1.lastPathComponent) == .orderedAscending }
    }

    /// Copies any .vst3 bundles dropped into the app's Documents folder
    /// (visible in the Files app) into the shared Plugins folder.
    /// Returns the names that were imported.
    @discardableResult
    public static func importPluginsFromDocuments() throws -> [String] {
        let fm = FileManager.default
        try prepare()
        let docs = fm.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let items = try fm.contentsOfDirectory(at: docs, includingPropertiesForKeys: nil,
                                               options: [.skipsHiddenFiles])
        var imported: [String] = []
        for item in items where item.pathExtension.lowercased() == "vst3" {
            let dest = url(for: .plugins).appendingPathComponent(item.lastPathComponent)
            if fm.fileExists(atPath: dest.path) { try fm.removeItem(at: dest) }
            try fm.copyItem(at: item, to: dest)
            imported.append(item.lastPathComponent)
        }
        return imported
    }

    /// Maps a macOS path a plugin would use to a location inside the shared container.
    /// Returns nil for paths that need no redirection.
    public static func redirect(macPath path: String) -> URL? {
        let table: [(prefix: String, folder: Folder)] = [
            ("~/Library/Application Support/", .macApplicationSupport),
            ("/Library/Application Support/", .macApplicationSupport),
            ("~/Library/Preferences/", .macPreferences),
            ("~/Documents/", .macDocuments)
        ]
        for entry in table where path.hasPrefix(entry.prefix) {
            let remainder = String(path.dropFirst(entry.prefix.count))
            return url(for: entry.folder).appendingPathComponent(remainder)
        }
        return nil
    }

    /// Appends one line to Logs/host.log.
    public static func log(_ message: String) {
        let fm = FileManager.default
        let dir = url(for: .logs)
        try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        let file = dir.appendingPathComponent("host.log")
        let line = "\(ISO8601DateFormatter().string(from: Date())) \(message)\n"
        guard let data = line.data(using: .utf8) else { return }
        if fm.fileExists(atPath: file.path), let handle = try? FileHandle(forWritingTo: file) {
            handle.seekToEndOfFile()
            handle.write(data)
            try? handle.close()
        } else {
            try? data.write(to: file)
        }
    }
}
