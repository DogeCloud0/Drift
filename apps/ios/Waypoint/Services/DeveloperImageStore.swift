import CryptoKit
import Foundation

struct DeveloperImagePaths: Sendable {
    let image: URL
    let trustCache: URL
    let buildManifest: URL
}

struct DeveloperImageArtifact: Sendable {
    let label: String
    let remoteURL: URL
    let localName: String
    let sha256: String
}

enum DeveloperImageStore {
    static let revision = "a9ae4c1c47105d195d860badf04c0e2a835b99d8"

    static let artifacts: [DeveloperImageArtifact] = [
        DeveloperImageArtifact(
            label: "developer image",
            remoteURL: remoteURL("Image.dmg"),
            localName: "Image.dmg",
            sha256: "0de55b0ccde9d5790c9c9f4e1a413225443fce7ea75acb503aca11e7d8156646"
        ),
        DeveloperImageArtifact(
            label: "trust cache",
            remoteURL: remoteURL("Image.dmg.trustcache"),
            localName: "Image.dmg.trustcache",
            sha256: "f0fb56da2829f69b8aae113584349635738e68d77c82a726ed72040890f16bf4"
        ),
        DeveloperImageArtifact(
            label: "build manifest",
            remoteURL: remoteURL("BuildManifest.plist"),
            localName: "BuildManifest.plist",
            sha256: "3c4eee2be4a0a853044dc32dbbd62699302b1dfd317aaf4f1cf36368b7639bb0"
        )
    ]

    static var paths: DeveloperImagePaths {
        DeveloperImagePaths(
            image: directory.appendingPathComponent("Image.dmg"),
            trustCache: directory.appendingPathComponent("Image.dmg.trustcache"),
            buildManifest: directory.appendingPathComponent("BuildManifest.plist")
        )
    }

    static func isPresent(_ artifact: DeveloperImageArtifact) -> Bool {
        let url = directory.appendingPathComponent(artifact.localName)
        return digest(ofFileAt: url) == artifact.sha256
    }

    static func download(_ artifact: DeveloperImageArtifact) async throws {
        let manager = FileManager.default
        try manager.createDirectory(
            at: directory,
            withIntermediateDirectories: true,
            attributes: [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication]
        )

        let (temporaryURL, response) = try await URLSession.shared.download(from: artifact.remoteURL)
        guard let response = response as? HTTPURLResponse,
              (200..<300).contains(response.statusCode) else {
            try? manager.removeItem(at: temporaryURL)
            throw DeveloperImageError.badDownloadResponse(artifact.label)
        }

        guard let actual = digest(ofFileAt: temporaryURL) else {
            try? manager.removeItem(at: temporaryURL)
            throw DeveloperImageError.unreadableDownload(artifact.label)
        }
        guard actual == artifact.sha256 else {
            try? manager.removeItem(at: temporaryURL)
            throw DeveloperImageError.digestMismatch(artifact.label)
        }

        let destination = directory.appendingPathComponent(artifact.localName)
        if manager.fileExists(atPath: destination.path) {
            try manager.removeItem(at: destination)
        }
        try manager.moveItem(at: temporaryURL, to: destination)
    }

    static func removeAll() throws {
        let manager = FileManager.default
        guard manager.fileExists(atPath: directory.path) else { return }
        try manager.removeItem(at: directory)
    }

    private static func remoteURL(_ name: String) -> URL {
        URL(string: "https://raw.githubusercontent.com/doronz88/DeveloperDiskImage/\(revision)/PersonalizedImages/Xcode_iOS_DDI_Personalized/\(name)")!
    }

    private static func digest(ofFileAt url: URL) -> String? {
        guard let handle = try? FileHandle(forReadingFrom: url) else { return nil }
        defer { try? handle.close() }
        var hasher = SHA256()
        while let chunk = try? handle.read(upToCount: 1 << 20), !chunk.isEmpty {
            hasher.update(data: chunk)
        }
        return hasher.finalize().map { String(format: "%02x", $0) }.joined()
    }

    private static var directory: URL {
        FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("DeveloperImage", isDirectory: true)
    }
}

enum DeveloperImageError: LocalizedError {
    case badDownloadResponse(String)
    case unreadableDownload(String)
    case digestMismatch(String)

    var errorDescription: String? {
        switch self {
        case .badDownloadResponse(let item):
            return "The \(item) download did not return a valid file."
        case .unreadableDownload(let item):
            return "The \(item) download could not be read back for verification."
        case .digestMismatch(let item):
            return "The \(item) download did not match its expected checksum and was discarded. Check your network connection, then try again."
        }
    }
}
