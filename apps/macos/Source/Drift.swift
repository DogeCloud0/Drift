import MapKit
import SwiftUI

typealias LocalState<T> = SwiftUI.State<T>
typealias Point = CLLocationCoordinate2D
func run(_ args: [String]) async throws -> String {
  try await Task.detached {
    let p = Process()
    let pipe = Pipe()
    p.executableURL = URL(fileURLWithPath: "/usr/bin/xcrun")
    p.arguments = ["devicectl"] + args + ["--timeout", "25"]
    p.standardOutput = pipe
    p.standardError = pipe
    try p.run()
    let output = String(decoding: pipe.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
    p.waitUntilExit()
    if p.terminationStatus != 0 {
      throw NSError(
        domain: "Xcode", code: 1, userInfo: [NSLocalizedDescriptionKey: String(output.prefix(600))])
    }
    return output
  }.value
}
@main struct Drift: App {
  var body: some Scene {
    Window("Drift", id: "main") { Panel().frame(minWidth: 890, minHeight: 665) }.defaultSize(
      width: 1100, height: 740)
  }
}
struct Panel: View {
  @LocalState var phone = ""
  @LocalState var query = ""
  @LocalState var route = false
  @LocalState var points: [Point] = []
  @LocalState var camera: MapCameraPosition = .region(
    .init(
      center: Point(latitude: 37.7749, longitude: -122.4194), latitudinalMeters: 8000,
      longitudinalMeters: 8000))
  @LocalState var speed = 1.4
  @LocalState var busy = false
  @LocalState var message =
    "Connect and unlock your iPhone. Trust this Mac and enable Developer Mode in Settings › Privacy & Security."
  @LocalState var devices = ""
  @LocalState var showing = false
  @LocalState var satellite = false
  func add(_ p: Point) {
    if route { points.append(p) } else { points = [p] }
  }
  func search() async throws {
    let parts = query.components(separatedBy: ",").map {
      $0.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    let p: Point
    if parts.count == 2, let a = Double(parts[0]), let b = Double(parts[1]) {
      p = Point(latitude: a, longitude: b)
      guard CLLocationCoordinate2DIsValid(p) else {
        message = "Coordinates out of range."
        return
      }
    } else {
      let req = MKLocalSearch.Request()
      req.naturalLanguageQuery = query
      let items = try await MKLocalSearch(request: req).start().mapItems
      guard let item = items.first else {
        message = "No results"
        return
      }
      p = item.placemark.coordinate
      query = item.name ?? query
    }
    add(p)
    camera = .region(.init(center: p, latitudinalMeters: 1600, longitudinalMeters: 1600))
    message = "Check the pin before applying."
  }
  func perform(_ action: @escaping () async throws -> Void) {
    guard !busy else { return }
    busy = true
    Task { @MainActor in
      defer { busy = false }
      do { try await action() } catch { message = error.localizedDescription }
    }
  }
  func apply(_ clear: Bool) {
    let file = FileManager.default.temporaryDirectory.appendingPathComponent(
      UUID().uuidString + ".json")
    let target = phone.trimmingCharacters(in: .whitespacesAndNewlines)
    var args = [
      "device", "simulate", "location", clear ? "clear" : route ? "route" : "coordinate",
      "--device", target,
    ]
    if !clear, let p = points.last {
      if route {
        args += ["--route-file", file.path]
      } else {
        args += ["--latitude=\(p.latitude)", "--longitude=\(p.longitude)"]
      }
    }
    perform {
      defer { try? FileManager.default.removeItem(at: file) }
      if route && !clear {
        let config: [String: Any] = [
          "mode": "interval", "interval": 1, "speed": speed,
          "waypoints": points.map { ["latitude": $0.latitude, "longitude": $0.longitude] },
        ]
        try JSONSerialization.data(withJSONObject: config).write(to: file, options: .atomic)
      }
      _ = try await run(args)
      message =
        clear
        ? "Simulation cleared on \(target)."
        : "Simulation started on \(target). Restore GPS when finished."
    }
  }
  var body: some View {
    HStack(spacing: 0) {
      VStack(alignment: .leading, spacing: 16) {
        Label("Drift", systemImage: "location.north.circle.fill").font(.largeTitle.bold())
          .foregroundStyle(.mint)
        HStack {
          Text("IPHONE").font(.caption.bold())
          Spacer()
          Button("List devices") {
            perform {
              devices = try await run(["list", "devices"])
              showing = true
            }
          }
        }
        TextField("Exact iPhone name or device ID", text: $phone).textFieldStyle(.roundedBorder)
        Divider()
        Picker("", selection: $route) {
          Text("Single pin").tag(false)
          Text("Route").tag(true)
        }.labelsHidden().pickerStyle(.segmented).onChange(of: route) { _, _ in points.removeAll() }
        HStack {
          TextField("Place or latitude, longitude", text: $query).onSubmit {
            perform { try await search() }
          }
          Button {
            perform { try await search() }
          } label: {
            Image(systemName: "magnifyingglass")
          }
        }
        Text(
          route
            ? "Click the map to add stops in order. Travel follows straight lines."
            : "Click anywhere on the map to drop a pin."
        ).foregroundStyle(.secondary)
        if route {
          Picker("Speed", selection: $speed) {
            Text("Walk · 1.4 m/s").tag(1.4)
            Text("Cycle · 5 m/s").tag(5.0)
            Text("Drive · 14 m/s").tag(14.0)
          }
        }
        if let p = points.last {
          Text(String(format: "%.6f, %.6f", p.latitude, p.longitude)).monospacedDigit().font(
            .headline)
          HStack {
            Text(route ? "\(points.count) stops" : "Selected pin")
            Spacer()
            Button("Undo") { points.removeLast() }
            Button("Reset") { points.removeAll() }
          }
        }
        Spacer()
        if busy { ProgressView().controlSize(.small) }
        ScrollView {
          Text(message).textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading)
        }.frame(height: 80)
        if busy {
          Text("Waiting for the current request…")
        } else if phone.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
          Text("Enter your iPhone name or paste its ID from List devices.").foregroundStyle(.orange)
        } else if points.isEmpty {
          Text("Click the map or press Return in search to select a location.").foregroundStyle(
            .orange)
        } else if route && points.count < 2 {
          Text("Add a second stop on the map.").foregroundStyle(.orange)
        }
        Button {
          apply(false)
        } label: {
          Label(route ? "Start route" : "Set location", systemImage: "location.fill").frame(
            maxWidth: .infinity)
        }.buttonStyle(.borderedProminent).disabled(
          points.count < (route ? 2 : 1)
            || phone.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        Button {
          apply(true)
        } label: {
          Label("Restore GPS", systemImage: "arrow.counterclockwise").frame(maxWidth: .infinity)
        }.disabled(phone.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        Text("Closing Drift may leave simulation active.").font(.caption).foregroundStyle(
          .secondary)
      }.controlSize(.large).padding(22).frame(width: 315).background(.regularMaterial).disabled(
        busy)
      MapReader { proxy in
        Map(position: $camera) {
          if points.count > 1 { MapPolyline(coordinates: points).stroke(.mint, lineWidth: 5) }
          ForEach(points.indices, id: \.self) { i in
            Marker(route ? "Stop \(i+1)" : "Destination", coordinate: points[i]).tint(.indigo)
          }
        }.mapStyle(satellite ? .hybrid : .standard).mapControls {
          MapZoomStepper()
          MapCompass()
        }
        .onTapGesture { pos in if !busy, let p = proxy.convert(pos, from: .local) { add(p) } }
        .overlay(alignment: .topLeading) {
          Button(satellite ? "Street map" : "Satellite") { satellite.toggle() }.padding()
        }
      }
    }.tint(.indigo).sheet(isPresented: $showing) {
      VStack(alignment: .leading) {
        Text("Copy an iPhone name or identifier into the device field.").font(.headline)
        ScrollView([.vertical, .horizontal]) {
          Text(devices).font(.system(.body, design: .monospaced)).textSelection(.enabled)
        }
        Button("Done") { showing = false }
      }.padding().frame(width: 740, height: 300)
    }
  }
}
