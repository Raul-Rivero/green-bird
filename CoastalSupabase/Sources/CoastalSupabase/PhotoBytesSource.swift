import Foundation

/// Reads photo bytes by local filename. The app's PhotoStore conforms to this.
public protocol PhotoBytesSource: Sendable {
    func data(named name: String) -> Data?
}
