import SwiftUI
import AVFoundation

struct ContentView: View {
    @State private var storagePath = ""
    @State private var usingGroup = false
    @State private var plugins: [String] = []
    @State private var importMessage = ""
    @State private var auStatus = "Not tested"

    var body: some View {
        NavigationView {
            List {
                Section("Storage") {
                    Text(storagePath).font(.footnote).textSelection(.enabled)
                    Text(usingGroup ? "App Group container active"
                                    : "App Group unavailable, using private storage")
                        .foregroundColor(usingGroup ? .green : .orange)
                }
                Section("Plugins") {
                    if plugins.isEmpty {
                        Text("No .vst3 bundles installed")
                    } else {
                        ForEach(plugins, id: \.self) { Text($0) }
                    }
                    Button("Import .vst3 from Files > VST3 Host") { importPlugins() }
                    if !importMessage.isEmpty {
                        Text(importMessage).font(.footnote)
                    }
                }
                Section("AUv3 extension") {
                    Text(auStatus).font(.footnote)
                    Button("Test AUv3 instantiation") { testAUv3() }
                }
            }
            .navigationTitle("VST3 Host")
        }
        .navigationViewStyle(.stack)
        .onAppear(perform: refresh)
    }

    private func refresh() {
        do { try SharedStorage.prepare() } catch {
            importMessage = "Could not create folders: \(error.localizedDescription)"
        }
        storagePath = SharedStorage.rootURL.path
        usingGroup = SharedStorage.isUsingAppGroup
        plugins = SharedStorage.installedPlugins().map { $0.lastPathComponent }
        SharedStorage.log("Host launched. App Group: \(usingGroup)")
    }

    private func importPlugins() {
        do {
            let names = try SharedStorage.importPluginsFromDocuments()
            importMessage = names.isEmpty
                ? "Nothing to import. Put .vst3 folders in Files > On My iPad > VST3 Host."
                : "Imported: " + names.joined(separator: ", ")
        } catch {
            importMessage = "Import failed: \(error.localizedDescription)"
        }
        plugins = SharedStorage.installedPlugins().map { $0.lastPathComponent }
    }

    private func testAUv3() {
        auStatus = "Loading..."
        AVAudioUnit.instantiate(with: HostComponent.description,
                                options: [.loadOutOfProcess]) { unit, error in
            DispatchQueue.main.async {
                if let unit = unit {
                    auStatus = "Loaded: \(unit.name)"
                } else {
                    auStatus = "Failed: \(error?.localizedDescription ?? "unknown error")"
                }
            }
        }
    }
}
