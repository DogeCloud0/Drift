import Darwin
import Foundation
import IDevice

final class DeviceBridge: @unchecked Sendable {
    static let localDevVPNAddress = "10.7.0.1"
    static let remotePairingPort: UInt16 = 49_152

    private let queue = BridgeWorker()

    private var adapter: OpaquePointer?
    private var handshake: OpaquePointer?
    private var remoteServer: OpaquePointer?
    private var locationClient: OpaquePointer?

    deinit {
        cleanupAll()
    }

    func connect(pairingFile: URL) async throws {
        let advertised = await PairingDiscovery.find()
        let port = advertised ?? Self.remotePairingPort
        try Task.checkCancellation()
        try await perform {
            do {
                try self.connectSynchronously(pairingPath: pairingFile.path, port: port)
            } catch {
                let source = advertised == nil ? "default" : "advertised"
                let result = DriftReturnCheck.run()
                let note = "Drift • 27.2 R2 • Port \(port) (\(source)). \(result)"
                print("Drift connection check: " + note)
                throw DeviceBridgeError.message(note + "\n\n" + error.localizedDescription)
            }
        }
    }

    func isDeveloperImageMounted() async throws -> Bool {
        try await perform {
            try self.requireTunnel()
            return try self.mountedImageCount() > 0
        }
    }

    func mountDeveloperImage(_ paths: DeveloperImagePaths) async throws {
        try await perform {
            try self.requireTunnel()
            if try self.mountedImageCount() > 0 { return }
            try self.mountDeveloperImageSynchronously(paths)
        }
    }

    func setLocation(_ coordinate: SelectedCoordinate) async throws {
        try await perform {
            guard coordinate.isValid else { throw DeviceBridgeError.invalidCoordinate }
            try self.requireTunnel()
            try self.ensureLocationClient()
            guard let locationClient = self.locationClient else {
                throw DeviceBridgeError.message("The location-simulation client was not created.")
            }
            do {
                try self.consume(
                    location_simulation_set(locationClient, coordinate.latitude, coordinate.longitude),
                    fallback: "The device rejected the simulated location."
                )
            } catch {
                self.cleanupAll()
                throw error
            }
        }
    }

    func clearLocation() async throws {
        try await perform {
            try self.requireTunnel()
            try self.ensureLocationClient()
            guard let locationClient = self.locationClient else {
                throw DeviceBridgeError.message("The location-simulation client was not created.")
            }

            do {
                try self.consume(
                    location_simulation_clear(locationClient),
                    fallback: "The device could not restore its real location."
                )
                self.cleanupLocationSession()
            } catch {
                self.cleanupAll()
                throw error
            }
        }
    }

    func disconnect() async {
        await withCheckedContinuation { continuation in
            queue.async {
                self.cleanupAll()
                continuation.resume()
            }
        }
    }

    /// Waits until every previously submitted bridge operation has finished.
    /// The cellular handoff uses this fence before changing network state so a
    /// periodic location write cannot collide with the transition.
    func waitUntilIdle() async {
        await withCheckedContinuation { continuation in
            queue.async {
                continuation.resume()
            }
        }
    }

    private func perform<T: Sendable>(_ operation: @escaping @Sendable () throws -> T) async throws -> T {
        try await withCheckedThrowingContinuation { continuation in
            queue.async {
                continuation.resume(with: Result(catching: operation))
            }
        }
    }

    private func connectSynchronously(pairingPath: String, port: UInt16) throws {
        cleanupAll()

        var address = sockaddr_in()
        address.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
        address.sin_family = sa_family_t(AF_INET)
        address.sin_port = in_port_t(port).bigEndian

        guard DriftTunnel.active else { throw DeviceBridgeError.message("Enable the Drift profile in Clash Mi first.") }
        let parsed = Self.localDevVPNAddress.withCString {
            inet_pton(AF_INET, $0, &address.sin_addr)
        }
        guard parsed == 1 else {
            throw DeviceBridgeError.message("The Clash Mi loopback address is invalid.")
        }

        var pairingHandle: OpaquePointer?
        try consume(
            pairingPath.withCString { rp_pairing_file_read($0, &pairingHandle) },
            fallback: "The pairing file could not be read. Import a fresh pairing record for this iPhone."
        )
        guard let pairingHandle else {
            throw DeviceBridgeError.message("The pairing file did not create a valid pairing record.")
        }
        defer { rp_pairing_file_free(pairingHandle) }

        var stage = TunnelFailureNone
        let tunnelError = "Drift".withCString { hostName in
            withUnsafePointer(to: &address) { pointer in
                pointer.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                    tunnel_create_rppairing_multihost(
                        $0,
                        socklen_t(MemoryLayout<sockaddr_in>.stride),
                        hostName,
                        pairingHandle,
                        nil,
                        nil,
                        nil, 0, &stage,
                        &adapter,
                        &handshake
                    )
                }
            }
        }

        let explanation: String
        switch stage {
        case TunnelFailureRsdUnreachable: explanation = "The iPhone did not complete the initial greeting."
        case TunnelFailurePairVerify: explanation = "The iPhone did not complete verification of this pairing record."
        case TunnelFailureHostsRefused: explanation = "Pairing succeeded. The developer service refused the connection."
        case TunnelFailureTimeout: explanation = "Pairing succeeded. The developer service timed out."
        case TunnelFailureTlsHandshake: explanation = "Pairing succeeded. The encrypted connection failed."
        default: explanation = "The developer tunnel did not finish opening."
        }
        do {
            try consume(
                tunnelError,
                fallback: explanation
            )
            guard adapter != nil, handshake != nil else {
                throw DeviceBridgeError.message("The developer tunnel opened without valid connection handles.")
            }
        } catch {
            cleanupAll()
            throw error
        }
    }

    private func requireTunnel() throws {
        guard adapter != nil, handshake != nil else {
            throw DeviceBridgeError.message("Prepare the device before starting location simulation.")
        }
    }

    private func mountedImageCount() throws -> Int {
        guard let adapter, let handshake else {
            throw DeviceBridgeError.message("The developer tunnel is not connected.")
        }

        var mounter: OpaquePointer?
        try consume(
            image_mounter_connect_rsd(adapter, handshake, &mounter),
            fallback: "Could not connect to the developer image service."
        )
        guard let mounter else {
            throw DeviceBridgeError.message("The developer image service did not return a client.")
        }
        defer { image_mounter_free(mounter) }

        var devices: UnsafeMutablePointer<plist_t?>?
        var count = 0
        try consume(
            image_mounter_copy_devices(mounter, &devices, &count),
            fallback: "Could not check whether the developer image is mounted."
        )

        if let devices { idevice_plist_array_free(devices, UInt(count)) }
        return count
    }

    private func mountDeveloperImageSynchronously(_ paths: DeveloperImagePaths) throws {
        guard let adapter, let handshake else {
            throw DeviceBridgeError.message("The developer tunnel is not connected.")
        }

        let image = try mappedData(at: paths.image, label: "developer image")
        let trustCache = try mappedData(at: paths.trustCache, label: "trust cache")
        let manifest = try mappedData(at: paths.buildManifest, label: "build manifest")

        var lockdown: OpaquePointer?
        try consume(
            lockdownd_connect_rsd(adapter, handshake, &lockdown),
            fallback: "Could not connect to lockdownd."
        )
        guard let lockdown else {
            throw DeviceBridgeError.message("Lockdownd did not return a client.")
        }
        defer { lockdownd_client_free(lockdown) }

        var chipIDNode: plist_t?
        try consume(
            lockdownd_get_value(lockdown, "UniqueChipID", nil, &chipIDNode),
            fallback: "Could not read this iPhone's chip identifier."
        )
        guard let chipIDNode else {
            throw DeviceBridgeError.message("The chip identifier was missing from the device response.")
        }
        defer { plist_free(chipIDNode) }

        var uniqueChipID: UInt64 = 0
        plist_get_uint_val(chipIDNode, &uniqueChipID)
        guard uniqueChipID != 0 else {
            throw DeviceBridgeError.message("The chip identifier could not be decoded.")
        }

        var mounter: OpaquePointer?
        try consume(
            image_mounter_connect_rsd(adapter, handshake, &mounter),
            fallback: "Could not connect to the developer image service."
        )
        guard let mounter else {
            throw DeviceBridgeError.message("The developer image service did not return a client.")
        }
        defer { image_mounter_free(mounter) }

        let mountError: UnsafeMutablePointer<IdeviceFfiError>? = image.withUnsafeBytes { imageBytes in
            trustCache.withUnsafeBytes { trustBytes in
                manifest.withUnsafeBytes { manifestBytes in
                    image_mounter_mount_personalized_rsd(
                        mounter,
                        adapter,
                        handshake,
                        imageBytes.bindMemory(to: UInt8.self).baseAddress,
                        image.count,
                        trustBytes.bindMemory(to: UInt8.self).baseAddress,
                        trustCache.count,
                        manifestBytes.bindMemory(to: UInt8.self).baseAddress,
                        manifest.count,
                        nil,
                        uniqueChipID
                    )
                }
            }
        }
        try consume(mountError, fallback: "The personalized developer image could not be mounted.")
    }

    private func ensureLocationClient() throws {
        if locationClient != nil { return }
        guard let adapter, let handshake else {
            throw DeviceBridgeError.message("The developer tunnel is not connected.")
        }

        do {
            cleanupLocationSession()
            try consume(
                remote_server_connect_rsd(adapter, handshake, &remoteServer),
                fallback: "Could not connect to the DVT developer service."
            )
            guard let remoteServer else {
                throw DeviceBridgeError.message("The DVT developer service did not return a client.")
            }

            try consume(
                location_simulation_new(remoteServer, &locationClient),
                fallback: "The location-simulation service is unavailable. Check that the developer image is mounted."
            )
            guard locationClient != nil else {
                throw DeviceBridgeError.message("The location-simulation service did not return a client.")
            }
        } catch {
            cleanupAll()
            throw error
        }
    }

    private func mappedData(at url: URL, label: String) throws -> Data {
        do {
            let data = try Data(contentsOf: url, options: .mappedIfSafe)
            guard !data.isEmpty else {
                throw DeviceBridgeError.message("The \(label) file is empty.")
            }
            return data
        } catch let error as DeviceBridgeError {
            throw error
        } catch {
            throw DeviceBridgeError.message("Could not read the \(label): \(error.localizedDescription)")
        }
    }

    private func consume(
        _ ffiError: UnsafeMutablePointer<IdeviceFfiError>?,
        fallback: String
    ) throws {
        guard let ffiError else { return }

        let code = Int(ffiError.pointee.code)
        let message = ffiError.pointee.message.flatMap(String.init(validatingUTF8:)) ?? fallback
        idevice_error_free(ffiError)
        throw DeviceBridgeError.ffi(code: code, message: message == fallback ? message : "\(fallback)\n\(message)")
    }

    private func cleanupLocationSession() {
        if let locationClient {
            location_simulation_free(locationClient)
            self.locationClient = nil
        }
        if let remoteServer {
            remote_server_free(remoteServer)
            self.remoteServer = nil
        }
    }

    private func cleanupAll() {
        cleanupLocationSession()
        if let handshake {
            rsd_handshake_free(handshake)
            self.handshake = nil
        }
        if let adapter {
            adapter_free(adapter)
            self.adapter = nil
        }
    }
}

enum DeviceBridgeError: LocalizedError, Sendable {
    case invalidCoordinate
    case ffi(code: Int, message: String)
    case message(String)

    var errorDescription: String? {
        switch self {
        case .invalidCoordinate:
            return "Choose a valid latitude and longitude."
        case .ffi(let code, let message):
            return "\(message) (idevice error \(code))"
        case .message(let message):
            return message
        }
    }
}

// Only use the advertised port of a service bound to this phone's own address.
private final class PairingDiscovery: NSObject, NetServiceBrowserDelegate, NetServiceDelegate {
    private let browser = NetServiceBrowser()
    private var pending = [NetService]()
    private var completion: CheckedContinuation<UInt16?, Never>?
    private var local = Set<Data>()

    private static func ip(_ addr: UnsafePointer<sockaddr>) -> Data? {
        if addr.pointee.sa_family == AF_INET {
            var a = addr.withMemoryRebound(to: sockaddr_in.self, capacity: 1) { $0.pointee.sin_addr }
            return Data(bytes: &a, count: MemoryLayout<in_addr>.size)
        }
        if addr.pointee.sa_family == AF_INET6 {
            var a = addr.withMemoryRebound(to: sockaddr_in6.self, capacity: 1) { $0.pointee.sin6_addr }
            return Data(bytes: &a, count: MemoryLayout<in6_addr>.size)
        }
        return nil
    }

    @MainActor static func find() async -> UInt16? {
        let probe = PairingDiscovery()
        var first: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&first) == 0 else { return nil }
        var next = first
        while let item = next?.pointee {
            next = item.ifa_next
            if let a = item.ifa_addr, let ip = ip(a), String(cString:item.ifa_name).hasPrefix("en") {
                probe.local.insert(ip)
            }
        }
        freeifaddrs(first)
        guard !probe.local.isEmpty else { return nil }
        return await withCheckedContinuation { continuation in
            probe.completion = continuation
            probe.browser.delegate = probe
            probe.browser.searchForServices(ofType:"_remotepairing._tcp.", inDomain:"local.")
            DispatchQueue.main.asyncAfter(deadline:.now()+3) { probe.finish(nil) }
        }
    }

    func netServiceBrowser(_ browser: NetServiceBrowser, didFind service: NetService, moreComing: Bool) {
        pending.append(service)
        service.delegate = self
        service.resolve(withTimeout:2)
    }

    func netServiceDidResolveAddress(_ sender: NetService) {
        guard let port = UInt16(exactly:sender.port), port >= 49152 else { return }
        for bytes in sender.addresses ?? [] {
            let match = bytes.withUnsafeBytes { raw -> Bool in
                guard raw.count >= MemoryLayout<sockaddr>.size,
                      raw.baseAddress != nil else { return false }
                var storage = sockaddr_storage()
                withUnsafeMutableBytes(of:&storage) { $0.copyBytes(from:raw.prefix($0.count)) }
                return withUnsafePointer(to:&storage) { ptr in
                    ptr.withMemoryRebound(to:sockaddr.self,capacity:1) { addr in
                        guard let ip = Self.ip(addr) else { return false }
                        return local.contains(ip)
                    }
                }
            }
            if match { finish(port); return }
        }
    }

    private func finish(_ port: UInt16?) {
        guard let callback = completion else { return }
        completion = nil
        browser.stop()
        for service in pending { service.stop() }
        callback.resume(returning:port)
    }
}

// Runs on the bridge's serial queue after a failed setup. The listener
// accepts no commands, returns no data and closes after one short check.
private enum DriftReturnCheck {
    static func run() -> String {
        let unavailable = "Local return test unavailable."
        let failed = "The test message did not return to Drift. Check that Drift.yaml is the active Clash Mi profile and that Local Network access is on."
        guard DriftTunnel.active else { return "The VPN route dropped during setup." }
        let server = socket(AF_INET, SOCK_STREAM, 0)
        guard server >= 0 else { return unavailable }
        defer { Darwin.close(server) }
        let client = socket(AF_INET, SOCK_STREAM, 0)
        guard client >= 0 else { return unavailable }
        defer { Darwin.close(client) }
        var address = sockaddr_in()
        var length = socklen_t(MemoryLayout<sockaddr_in>.size)
        address.sin_len = UInt8(length)
        address.sin_family = sa_family_t(AF_INET)
        let bound = withUnsafeMutablePointer(to:&address) { ptr in
            ptr.withMemoryRebound(to:sockaddr.self,capacity:1) { sa in
                Darwin.bind(server,sa,length) == 0 && Darwin.listen(server,1) == 0 &&
                Darwin.getsockname(server,sa,&length) == 0
            }
        }
        guard bound, fcntl(client,F_SETFL,O_NONBLOCK) == 0,
              fcntl(server,F_SETFL,O_NONBLOCK) == 0 else { return unavailable }
        func wait(_ fd:Int32, _ event:Int16) -> Bool {
            var item = pollfd(fd:fd,events:event,revents:0)
            return Darwin.poll(&item,1,1200) > 0 && (item.revents & event) != 0
        }
        var one:Int32 = 1
        guard setsockopt(client,SOL_SOCKET,SO_NOSIGPIPE,&one,4) == 0 else { return unavailable }
        address.sin_addr.s_addr = inet_addr(DeviceBridge.localDevVPNAddress)
        let rc = withUnsafePointer(to:&address) { ptr in
            ptr.withMemoryRebound(to:sockaddr.self,capacity:1) { Darwin.connect(client,$0,length) }
        }
        guard (rc == 0 || errno == EINPROGRESS), wait(client,Int16(POLLOUT)) else { return failed }
        let token = Array(UUID().uuidString.utf8)
        guard token.withUnsafeBytes({ Darwin.send(client,$0.baseAddress,$0.count,0) }) == token.count,
              wait(server,Int16(POLLIN)) else { return failed }
        let peer = Darwin.accept(server,nil,nil)
        guard peer >= 0 else { return failed }
        defer { Darwin.close(peer) }
        var received = [UInt8](repeating:0,count:token.count)
        var offset = 0
        while offset < token.count {
            guard wait(peer,Int16(POLLIN)) else { return failed }
            let n = received.withUnsafeMutableBytes { Darwin.recv(peer,$0.baseAddress!.advanced(by:offset),$0.count-offset,MSG_DONTWAIT) }
            guard n > 0 else { return failed }
            offset += n
        }
        return received == token ? "Local return test passed. The developer connection failed after Drift read the pairing file." : failed
    }
}



// Keep native calls serialized on one thread, including teardown and idle fences.
// The pairing handshake needs more stack than a default iOS dispatch worker.
private final class BridgeWorker: @unchecked Sendable {
    private final class Inbox: @unchecked Sendable {
        let lock = NSCondition()
        var jobs: [@Sendable () -> Void] = []
        var closed = false
        func next() -> (@Sendable () -> Void)? {
            lock.lock()
            defer { lock.unlock() }
            while jobs.isEmpty && !closed { lock.wait() }
            return jobs.isEmpty ? nil : jobs.removeFirst()
        }
    }
    private let inbox = Inbox()
    init() {
        let thread = Thread { [inbox] in
            while let job = inbox.next() { autoreleasepool { job() } }
        }
        thread.name = "Drift device bridge"
        thread.qualityOfService = .userInitiated
        thread.stackSize = 8 * 1024 * 1024
        thread.start()
    }
    func async(_ job: @escaping @Sendable () -> Void) {
        inbox.lock.lock()
        inbox.jobs.append(job)
        inbox.lock.signal()
        inbox.lock.unlock()
    }
    deinit {
        inbox.lock.lock()
        inbox.closed = true
        inbox.lock.signal()
        inbox.lock.unlock()
    }
}
