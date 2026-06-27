import Foundation

final class SaveService {
    private let fileURL: URL
    private let queue = DispatchQueue(label: "marivelle.save", qos: .utility)

    init(filename: String = "marivelle-save.json") {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        fileURL = base.appendingPathComponent(filename)
    }

    func load() -> GameSave {
        guard let data = try? Data(contentsOf: fileURL) else { return .default }
        let decoder = JSONDecoder()
        guard var save = try? decoder.decode(GameSave.self, from: data) else { return .default }
        save = migrate(save)
        return save
    }

    func save(_ snapshot: GameSave) {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? encoder.encode(snapshot) else { return }
        let url = fileURL
        queue.async {
            let temp = url.appendingPathExtension("tmp")
            do {
                try data.write(to: temp, options: .atomic)
                if FileManager.default.fileExists(atPath: url.path) {
                    _ = try? FileManager.default.replaceItemAt(url, withItemAt: temp)
                } else {
                    try FileManager.default.moveItem(at: temp, to: url)
                }
            } catch {
                try? data.write(to: url, options: .atomic)
            }
        }
    }

    private func migrate(_ save: GameSave) -> GameSave {
        var migrated = save
        if migrated.schemaVersion < 1 {
            migrated.schemaVersion = 1
        }
        return migrated
    }
}
