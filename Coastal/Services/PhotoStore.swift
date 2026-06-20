import Foundation
import UIKit
import CoastalSupabase

/// Stores sighting photos in the app container and loads them back by filename.
/// Filenames are what gets persisted on `Sighting.photoFilenames`.
struct PhotoStore {
    let directory: URL

    /// Default store: a `Photos/` subfolder of the app's Documents directory.
    init(directory: URL? = nil) {
        if let directory {
            self.directory = directory
        } else {
            let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            self.directory = docs.appendingPathComponent("Photos", isDirectory: true)
        }
    }

    /// Writes JPEG-encoded `data` and returns its generated filename.
    @discardableResult
    func save(_ data: Data) throws -> String {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let filename = "\(UUID().uuidString).jpg"
        try data.write(to: directory.appendingPathComponent(filename))
        return filename
    }

    /// Encodes a `UIImage` to JPEG and saves it.
    @discardableResult
    func save(_ image: UIImage, quality: CGFloat = 0.8) throws -> String {
        guard let data = image.jpegData(compressionQuality: quality) else {
            throw CocoaError(.fileWriteUnknown)
        }
        return try save(data)
    }

    func url(named filename: String) -> URL {
        directory.appendingPathComponent(filename)
    }

    func data(named filename: String) -> Data? {
        try? Data(contentsOf: url(named: filename))
    }

    func image(named filename: String) -> UIImage? {
        data(named: filename).flatMap(UIImage.init(data:))
    }

    func delete(named filename: String) {
        try? FileManager.default.removeItem(at: url(named: filename))
    }
}

extension PhotoStore: PhotoBytesSource {}
