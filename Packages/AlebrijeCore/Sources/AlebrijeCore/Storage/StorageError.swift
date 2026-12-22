import Foundation

/// Why saving or deleting failed, in terms a screen can show (PDF §12: "With low storage, show «No hay espacio
/// para guardar» instead of crashing").
///
/// Every file or database error the app meets is turned into one of these with ``from(_:)``, so screens never
/// see a raw system error and a full disk always reads the same.
public enum StorageError: Error, Hashable, Sendable {
    /// The device is full.
    case noSpace
    /// Writing failed for another reason.
    case writeFailed
    /// The thing to change is no longer saved.
    case notFound

    /// The String Catalog key of the message to show.
    public var messageKey: String {
        switch self {
        case .noSpace: "storage.noSpace"
        case .writeFailed: "storage.writeFailed"
        case .notFound: "storage.notFound"
        }
    }

    /// `NSFileWriteOutOfSpaceError` in Foundation's Cocoa error domain.
    static let cocoaOutOfSpaceCode = 640

    /// Maps any error from the file system or the database.
    ///
    /// A full disk is reported as `ENOSPC` in the POSIX domain or as `NSFileWriteOutOfSpaceError` (640) in the
    /// Cocoa domain, sometimes wrapped as the underlying error of another one; all of those give ``noSpace``.
    /// A `StorageError` stays as it is; anything else is ``writeFailed``.
    /// - Parameter error: The error that was thrown.
    /// - Returns: The storage error to show.
    public static func from(_ error: any Error) -> StorageError {
        if let storage = error as? StorageError { return storage }
        return isOutOfSpace(error as NSError) ? .noSpace : .writeFailed
    }

    private static func isOutOfSpace(_ error: NSError) -> Bool {
        if error.domain == NSPOSIXErrorDomain && error.code == Int(ENOSPC) { return true }
        if error.domain == NSCocoaErrorDomain && error.code == cocoaOutOfSpaceCode { return true }
        if let underlying = error.userInfo[NSUnderlyingErrorKey] as? NSError {
            return isOutOfSpace(underlying)
        }
        return false
    }
}
