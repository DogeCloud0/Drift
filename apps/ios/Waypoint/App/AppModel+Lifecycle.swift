import Foundation
import UIKit

extension AppModel {
    func refreshLocalState() {
        refreshLocalDevVPNAvailability()
        refreshSideStoreAvailability()
        refreshDisconnectAlertSettings()
        pairingState = PairingFileStore.exists ? .ready : .required

        if SimulationNotificationMonitor.shared.consumeStaleSessionMarker() {
            publishSimulationEvent(.connectionLost)
            presentError(
                title: "Previous Spoof Session Ended",
                message: "Waypoint was closed while spoofing. The developer connection is no longer being maintained, so verify your location before continuing."
            )
        }

        if !PairingFileStore.exists {
            tunnelState = .required
            developerImageState = .required
        }
    }

    func setDisconnectAlertsEnabled(_ enabled: Bool) {
        let operationID = UUID()
        notificationSettingsOperationID = operationID
        hasStoredDisconnectAlertsPreference = true
        disconnectAlertsPreference = enabled
        UserDefaults.standard.set(enabled, forKey: Self.disconnectAlertsKey)

        guard enabled else {
            disconnectAlertsEnabled = false
            disconnectAlertsDenied = false
            isUpdatingDisconnectAlerts = false
            SimulationNotificationMonitor.shared.setAlertsEnabled(false)
            notificationSettingsOperationID = nil
            return
        }

        isUpdatingDisconnectAlerts = true
        Task { [weak self] in
            guard let self else { return }
            let authorization = await SimulationNotificationMonitor.shared.requestAuthorization()
            applyDisconnectAlertAuthorization(authorization, operationID: operationID)
        }
    }

    func checkLocalDevVPNInstallation() {
        continueGuidedLaunchAfterLocalDevVPNIfNeeded()
    }

    func refreshLocalDevVPNAvailability() {
        isLocalDevVPNInstalled = DriftTunnel.active
    }

    private func refreshSideStoreAvailability() {
        guard let url = sideStorePairingURL() else {
            isSideStoreAvailable = false
            return
        }
        isSideStoreAvailable = UIApplication.shared.canOpenURL(url)
    }

    func sideStorePairingURL() -> URL? {
        var components = URLComponents()
        components.scheme = "sidestore"
        components.host = "pairing"
        components.queryItems = [URLQueryItem(name: "urlname", value: Self.pairingCallbackScheme)]
        return components.url
    }

    private func refreshDisconnectAlertSettings() {
        let operationID = UUID()
        notificationSettingsOperationID = operationID
        isUpdatingDisconnectAlerts = true

        Task { [weak self] in
            guard let self else { return }
            let authorization = await SimulationNotificationMonitor.shared.authorizationState()
            guard notificationSettingsOperationID == operationID else { return }

            if !hasStoredDisconnectAlertsPreference {
                hasStoredDisconnectAlertsPreference = true
                disconnectAlertsPreference = authorization == .authorized
                UserDefaults.standard.set(disconnectAlertsPreference, forKey: Self.disconnectAlertsKey)
            }

            applyDisconnectAlertAuthorization(authorization, operationID: operationID)
        }
    }

    private func applyDisconnectAlertAuthorization(
        _ authorization: SimulationNotificationAuthorization,
        operationID: UUID
    ) {
        guard notificationSettingsOperationID == operationID else { return }

        let enabled = disconnectAlertsPreference && authorization == .authorized
        disconnectAlertsEnabled = enabled
        disconnectAlertsDenied = disconnectAlertsPreference && authorization == .denied
        isUpdatingDisconnectAlerts = false
        notificationSettingsOperationID = nil
        SimulationNotificationMonitor.shared.setAlertsEnabled(enabled)
    }

    func applicationBecameActive() {
        isApplicationActive = true
        refreshLocalDevVPNAvailability()
        refreshSideStoreAvailability()
        refreshDisconnectAlertSettings()
        if isLocalDevVPNInstalled,
           case .needsLocalDevVPN = cellularLaunchState {
            continueGuidedLaunchAfterLocalDevVPNIfNeeded()
        }
        if case .openingLocalDevVPN = cellularLaunchState,
           didLeaveForLocalDevVPN {
            localDevVPNDidReturn()
        }
        guard cellularLaunchOperationID == nil else { return }
        guard !cellularHandoffState.pausesLocationWrites else { return }
        guard let coordinate = simulatedCoordinate,
              let sessionID = simulationSessionID else { return }

        Task {
            do {
                try await bridge.setLocation(coordinate)
                guard simulationSessionID == sessionID else { return }
                SimulationNotificationMonitor.shared.recordHeartbeat(for: sessionID)
            } catch {
                guard simulationSessionID == sessionID else { return }
                simulationConnectionFailed(error, notificationSessionID: sessionID)
            }
        }
    }

    func applicationBecameInactive() {
        isApplicationActive = false
        if case .openingLocalDevVPN = cellularLaunchState {
            didLeaveForLocalDevVPN = true
        }
    }
}


import Darwin
enum DriftTunnel {
    static var active: Bool { routeProblem == nil }

    // A UDP connect selects a local route without sending a payload.
    static var routeProblem: String? {
        var head: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&head) == 0 else { return "Unable to read network interfaces. Try again." }
        defer { freeifaddrs(head) }
        var cur = head
        var tunnels = Set<UInt32>()
        while let item = cur?.pointee {
            cur = item.ifa_next
            guard String(cString:item.ifa_name).hasPrefix("utun"),
                  let addr = item.ifa_addr, addr.pointee.sa_family == AF_INET else { continue }
            tunnels.insert(addr.withMemoryRebound(to:sockaddr_in.self,capacity:1){ $0.pointee.sin_addr.s_addr })
        }
        guard !tunnels.isEmpty else { return "No IPv4 VPN detected. Connect the Drift profile in Clash Mi and return here." }
        let fd = Darwin.socket(AF_INET, SOCK_DGRAM, 0)
        guard fd >= 0 else { return "Could not check the local route. Try again." }
        defer { Darwin.close(fd) }
        var dest = sockaddr_in()
        let size = socklen_t(MemoryLayout<sockaddr_in>.size)
        dest.sin_len = UInt8(size)
        dest.sin_family = sa_family_t(AF_INET)
        dest.sin_port = DeviceBridge.remotePairingPort.bigEndian
        dest.sin_addr.s_addr = inet_addr(DeviceBridge.localDevVPNAddress)
        let rc = withUnsafePointer(to:&dest) { ptr in
            ptr.withMemoryRebound(to:sockaddr.self,capacity:1) { Darwin.connect(fd,$0,size) }
        }
        guard rc == 0 else { return "VPN detected, but the local route is unavailable. Check Local Network access for Drift." }
        var source = sockaddr_in()
        var length = size
        let result = withUnsafeMutablePointer(to:&source) { ptr in
            ptr.withMemoryRebound(to:sockaddr.self,capacity:1) { Darwin.getsockname(fd,$0,&length) }
        }
        guard result == 0, tunnels.contains(source.sin_addr.s_addr) else {
            return "VPN detected, but 10.7.0.1 is outside the tunnel. Check that Drift.yaml is selected in Clash Mi and reconnect."
        }
        return nil
    }

    static var profile: URL? {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("Drift.yaml")
        let yaml = """
        mode: rule
        ipv6: false
        allow-lan: false
        proxies:
          - {name: Local, type: direct}
        proxy-groups:
          - {name: Drift, type: select, proxies: [Local]}
        rules:
          - MATCH,DIRECT
        dns:
          enable: false
          fake-ip-range: 10.7.1.1/16
        tun:
          enable: true
          stack: gvisor
          mtu: 1280
          auto-route: true
          loopback-address: [10.7.0.1]
          route-address: [10.7.0.0/16]
          inet4-route-address: [10.7.0.0/16]
          route-exclude-address: [0.0.0.0/0]
          inet4-route-exclude-address: [0.0.0.0/0]
        """
        do { try yaml.write(to:file,atomically:true,encoding:.utf8); return file }
        catch { return nil }
    }
}
