import SwiftUI
import SceneKit
import GLTFKit2

/// The courier's world in three dimensions: a real camera behind a real
/// figure, streets with depth, sun, shadows and haze. `RunnerModel` still
/// decides what happens; this only shows it.
private func v3(_ x: Double, _ y: Double, _ z: Double) -> SCNVector3 { SCNVector3(Float(x), Float(y), Float(z)) }

private func ui(_ hex: Int, _ alpha: CGFloat = 1) -> UIColor {
    UIColor(red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}

private func matte(_ contents: Any, emission: Any? = nil) -> SCNMaterial {
    let material = SCNMaterial()
    material.lightingModel = .physicallyBased
    material.diffuse.contents = contents
    material.metalness.contents = NSNumber(value: 0.0)
    material.roughness.contents = NSNumber(value: 0.8)
    if let emission { material.emission.contents = emission }
    return material
}

private func piece(_ geometry: SCNGeometry, _ contents: Any, at position: SCNVector3 = SCNVector3Zero, emission: Any? = nil) -> SCNNode {
    geometry.materials = [matte(contents, emission: emission)]
    let node = SCNNode(geometry: geometry)
    node.position = position
    return node
}

/// A deterministic scatter, so the same street comes back the same.
private func scatter(_ a: Int, _ b: Int) -> Int {
    var x = UInt64(bitPattern: Int64(a &* 73_856_093 ^ b &* 19_349_663))
    x ^= x >> 33
    x = x &* 0xff51_afd7_ed55_8ccd
    x ^= x >> 33
    return Int(x % 1_000_003)
}

/// Sculpted models (public-domain packs by Quaternius), loaded from the bundle.
private enum Models {
    static func load(_ file: String) -> (node: SCNNode, clips: [String: SCNAnimationPlayer])? {
        guard let url = Bundle.main.url(forResource: file, withExtension: "glb"),
              let asset = try? GLTFAsset(url: url, options: [:]) else { return nil }
        let source = GLTFSCNSceneSource(asset: asset)
        guard let scene = source.defaultScene else { return nil }
        let holder = SCNNode()
        for child in scene.rootNode.childNodes { holder.addChildNode(child) }
        var clips: [String: SCNAnimationPlayer] = [:]
        for animation in source.animations {
            let name = (animation.name as String?) ?? ""
            clips[name.components(separatedBy: "|").last ?? name] = animation.animationPlayer
        }
        return (holder, clips)
    }

    static func finish(_ node: SCNNode, _ paint: (String, SCNMaterial) -> Void) {
        node.enumerateHierarchy { child, _ in
            for material in child.geometry?.materials ?? [] {
                material.lightingModel = .physicallyBased
                material.metalness.contents = NSNumber(value: 0.0)
                material.roughness.contents = NSNumber(value: 0.82)
                paint(material.name ?? "", material)
            }
        }
    }

    /// A still model standing on the ground. Anchored: its front wall sits on z = 0 and it runs back from there.
    static func piece(_ kit: RunnerKit, anchored: Bool, paint: (String, SCNMaterial) -> Void = { _, _ in }) -> SCNNode? {
        guard let loaded = load(kit.file) else { return nil }
        let inner = loaded.node
        inner.scale = v3(kit.scale, kit.scale, kit.scale)
        inner.position = v3(-kit.mid * kit.scale, -kit.low * kit.scale, anchored ? -kit.front * kit.scale : 0)
        finish(inner, paint)
        let wrap = SCNNode()
        wrap.addChildNode(inner)
        return wrap
    }
}

/// How a part of the world is lit and built.
struct RunnerClimate {
    var skyTop: Int
    var skyLow: Int
    var haze: Int
    var ground: Int
    var road: Int
    var kerb: Int
    var sun: Int
    var sunPower: Double
    var fill: Int
    var fillPower: Double
    var night = false
    var walls: [Int]
    var roofs: [Int]
    var trim: Int
    /// 0 flat roofs, 1 pitched roofs, 2 brick with chimneys, 3 glass towers.
    var style: Int

    static let all: [RunnerClimate] = [
        RunnerClimate(skyTop: 0x4FA3E8, skyLow: 0xFBE3B4, haze: 0xF6E0B4, ground: 0xC9A562, road: 0xD4BB88, kerb: 0xC59B55,
                      sun: 0xFFF1D0, sunPower: 1150, fill: 0xFFE2B8, fillPower: 520,
                      walls: [0xE8C27A, 0xDDB368, 0xF0D49A, 0xD6A65C], roofs: [0xC98F4A, 0xB9793C], trim: 0x2F6FDE, style: 0),
        RunnerClimate(skyTop: 0x2F6FDE, skyLow: 0xCFE4F8, haze: 0xD5E6F2, ground: 0x76A65A, road: 0xB7A486, kerb: 0x8A7A62,
                      sun: 0xFFF6E0, sunPower: 1100, fill: 0xDCE8FF, fillPower: 520,
                      walls: [0xF2E6CC, 0xE9D7B0, 0xF6EEDC, 0xE2C99A], roofs: [0xC8452C, 0xB23A24, 0x8E5A3A], trim: 0x6B4423, style: 1),
        RunnerClimate(skyTop: 0xE8663A, skyLow: 0xF7C873, haze: 0xF0B878, ground: 0x7E6A5C, road: 0x8F8780, kerb: 0x5C4E46,
                      sun: 0xFFC890, sunPower: 1000, fill: 0xFFD0B0, fillPower: 480,
                      walls: [0xB5482E, 0xA63F28, 0xC25638, 0x9A3A26], roofs: [0x4A4550, 0x3A3640], trim: 0xF2C14E, style: 2),
        RunnerClimate(skyTop: 0x070B24, skyLow: 0x27357E, haze: 0x1E2A66, ground: 0x1D2136, road: 0x363B50, kerb: 0x14182A,
                      sun: 0x9FB4FF, sunPower: 520, fill: 0x6F7FD0, fillPower: 420, night: true,
                      walls: [0x1E2A52, 0x24336A, 0x1A2244, 0x2B3B7A], roofs: [0x141A36], trim: 0xF2C14E, style: 3),
        RunnerClimate(skyTop: 0x2D84E6, skyLow: 0xCDE8FA, haze: 0xD3E9F7, ground: 0x69AD64, road: 0x80848C, kerb: 0xCFC9BC,
                      sun: 0xFFF8E8, sunPower: 1150, fill: 0xDCEBFF, fillPower: 540,
                      walls: [0x8FC0EA, 0xF3EEE4, 0xE8452C, 0x6FA8DC], roofs: [0x5F6B7A, 0xD9D4C8], trim: 0xFFFFFF, style: 3),
    ]
}

/// Images drawn once in code: road surfaces, window grids, signs.
private enum Paint {
    static func image(_ size: CGSize, _ draw: (CGContext, CGSize) -> Void) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false
        return UIGraphicsImageRenderer(size: size, format: format).image { draw($0.cgContext, size) }
    }

    static func sky(top: Int, low: Int) -> UIImage {
        image(CGSize(width: 8, height: 512)) { context, size in
            let colors = [ui(top).cgColor, ui(top).cgColor, ui(low).cgColor, ui(low).cgColor] as CFArray
            let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 0.18, 0.5, 1])!
            context.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 0, y: size.height), options: [])
        }
    }

    /// One tile of road, eight metres long: grain, two dashed lane lines, two edge lines.
    static func road(_ base: Int, night: Bool) -> UIImage {
        image(CGSize(width: 512, height: 512)) { context, size in
            context.setFillColor(ui(base).cgColor)
            context.fill(CGRect(origin: .zero, size: size))
            var seed: UInt64 = 7
            func next() -> CGFloat {
                seed = seed &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
                return CGFloat((seed >> 33) % 10_000) / 10_000
            }
            for _ in 0..<5000 {
                let dark = next() > 0.5
                context.setFillColor((dark ? UIColor.black : UIColor.white).withAlphaComponent(0.02 + 0.03 * next()).cgColor)
                let side = 1 + next() * 2
                context.fill(CGRect(x: next() * size.width, y: next() * size.height, width: side, height: side * (0.6 + next())))
            }
            let line = UIColor.white.withAlphaComponent(night ? 0.8 : 0.72).cgColor
            context.setFillColor(line)
            for lane in [1.0 / 3, 2.0 / 3] {
                context.fill(CGRect(x: size.width * lane - 5, y: 0, width: 10, height: size.height * 0.45))
            }
            context.fill(CGRect(x: 14, y: 0, width: 9, height: size.height))
            context.fill(CGRect(x: size.width - 23, y: 0, width: 9, height: size.height))
        }
    }

    static func ground(_ base: Int) -> UIImage {
        image(CGSize(width: 256, height: 256)) { context, size in
            context.setFillColor(ui(base).cgColor)
            context.fill(CGRect(origin: .zero, size: size))
            var seed: UInt64 = 99
            func next() -> CGFloat {
                seed = seed &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
                return CGFloat((seed >> 33) % 10_000) / 10_000
            }
            for _ in 0..<500 {
                context.setFillColor((next() > 0.5 ? UIColor.black : UIColor.white).withAlphaComponent(0.04 + 0.05 * next()).cgColor)
                let side = 3 + next() * 9
                context.fillEllipse(in: CGRect(x: next() * size.width, y: next() * size.height, width: side, height: side * 0.7))
            }
        }
    }

    /// A wall with rows of windows. At night some are lit, and the same grid glows.
    static func wall(_ base: Int, style: Int, night: Bool, seed start: Int, glow: Bool = false) -> UIImage {
        image(CGSize(width: 256, height: 256)) { context, size in
            context.setFillColor((glow ? UIColor.black : ui(base)).cgColor)
            context.fill(CGRect(origin: .zero, size: size))
            var seed = UInt64(start &+ 11)
            func next() -> CGFloat {
                seed = seed &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
                return CGFloat((seed >> 33) % 10_000) / 10_000
            }
            if !glow, style == 2 {
                // Brick courses.
                context.setFillColor(UIColor.black.withAlphaComponent(0.12).cgColor)
                var y: CGFloat = 0
                while y < size.height {
                    context.fill(CGRect(x: 0, y: y, width: size.width, height: 2))
                    y += 16
                }
            }
            let columns = style == 3 ? 4 : 2, rows = style == 3 ? 4 : 2
            let cellW = size.width / CGFloat(columns), cellH = size.height / CGFloat(rows)
            for row in 0..<rows {
                for column in 0..<columns {
                    let inset: CGFloat = style == 3 ? 7 : 30
                    var rect = CGRect(x: CGFloat(column) * cellW + inset, y: CGFloat(row) * cellH + inset * (style == 3 ? 1 : 0.8),
                                      width: cellW - inset * 2, height: cellH - inset * (style == 3 ? 2 : 1.9))
                    if style == 0 { rect = rect.insetBy(dx: 10, dy: 6) }
                    let lit = night && next() > 0.45
                    if glow {
                        if lit {
                            context.setFillColor(ui(next() > 0.3 ? 0xFFD98A : 0xBFE0FF).cgColor)
                            context.fill(rect)
                        }
                        continue
                    }
                    let glass: UIColor = night ? (lit ? ui(0xFFE2A0) : ui(0x0E1430)) : (style == 3 ? ui(0x9CCBF0) : ui(0x2E3E5C))
                    context.setFillColor(glass.cgColor)
                    if style == 1 || style == 0 {
                        context.addPath(UIBezierPath(roundedRect: rect, byRoundingCorners: [.topLeft, .topRight],
                                                     cornerRadii: CGSize(width: style == 0 ? rect.width / 2 : 8, height: 8)).cgPath)
                        context.fillPath()
                    } else {
                        context.fill(rect)
                    }
                    if !night, style == 3 {
                        // A streak of sky in the glass.
                        context.setFillColor(UIColor.white.withAlphaComponent(0.28).cgColor)
                        context.fill(CGRect(x: rect.minX, y: rect.minY, width: rect.width * 0.35, height: rect.height))
                    }
                    if style != 3 {
                        context.setStrokeColor((style == 2 ? ui(0xF3EEE4) : ui(0x6B4423)).cgColor)
                        context.setLineWidth(4)
                        context.stroke(rect)
                        context.setLineWidth(2)
                        context.move(to: CGPoint(x: rect.midX, y: rect.minY))
                        context.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
                        context.strokePath()
                    }
                }
            }
        }
    }

    static func stripes() -> UIImage {
        image(CGSize(width: 256, height: 64)) { context, size in
            context.setFillColor(ui(0xF3EEE4).cgColor)
            context.fill(CGRect(origin: .zero, size: size))
            context.setFillColor(ui(0xE8452C).cgColor)
            var x: CGFloat = -64
            while x < size.width {
                context.move(to: CGPoint(x: x, y: size.height))
                context.addLine(to: CGPoint(x: x + 32, y: size.height))
                context.addLine(to: CGPoint(x: x + 64, y: 0))
                context.addLine(to: CGPoint(x: x + 32, y: 0))
                context.closePath()
                context.fillPath()
                x += 64
            }
        }
    }

    static func dot() -> UIImage {
        image(CGSize(width: 64, height: 64)) { context, size in
            let colors = [UIColor.white.cgColor, UIColor.white.withAlphaComponent(0).cgColor] as CFArray
            let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 1])!
            context.drawRadialGradient(gradient, startCenter: CGPoint(x: 32, y: 32), startRadius: 0,
                                       endCenter: CGPoint(x: 32, y: 32), endRadius: 32, options: [])
        }
    }

    static func sign(_ name: String, _ distance: String) -> UIImage {
        image(CGSize(width: 512, height: 256)) { context, size in
            let board = UIBezierPath(roundedRect: CGRect(origin: .zero, size: size).insetBy(dx: 4, dy: 4), cornerRadius: 34)
            context.setFillColor(ui(0x17130E).cgColor)
            context.addPath(board.cgPath)
            context.fillPath()
            context.setStrokeColor(ui(0xF2C14E).cgColor)
            context.setLineWidth(8)
            context.addPath(UIBezierPath(roundedRect: CGRect(origin: .zero, size: size).insetBy(dx: 16, dy: 16), cornerRadius: 24).cgPath)
            context.strokePath()
            let style = NSMutableParagraphStyle()
            style.alignment = .center
            style.baseWritingDirection = .rightToLeft
            (name as NSString).draw(in: CGRect(x: 20, y: 34, width: size.width - 40, height: 110), withAttributes: [
                .font: UIFont.systemFont(ofSize: 84, weight: .black), .foregroundColor: UIColor.white, .paragraphStyle: style])
            (distance as NSString).draw(in: CGRect(x: 20, y: 146, width: size.width - 40, height: 80), withAttributes: [
                .font: UIFont.systemFont(ofSize: 60, weight: .heavy), .foregroundColor: ui(0xF2C14E), .paragraphStyle: style])
        }
    }
}

final class RunnerWorld: NSObject, SCNSceneRendererDelegate {
    let scene = SCNScene()
    let camera = SCNNode()

    private let hero = SCNNode()
    private let body = SCNNode()
    private var rig: SCNNode?
    private var clips: [String: SCNAnimationPlayer] = [:]
    private var pose = ""
    private var sprint = false
    private var swaying = false
    private let wind = SCNParticleSystem()
    private var protos: [String: SCNNode] = [:]
    private var crowd: [SCNNode] = []
    private var arms: [SCNNode] = []
    private var legs: [SCNNode] = []
    private let scarf = SCNNode()
    private let dust = SCNParticleSystem()

    private let sun = SCNNode()
    private let fill = SCNNode()
    private let road = SCNNode()
    private let ground = SCNNode()
    private var kerbs: [SCNNode] = []
    private let landmark = SCNNode()
    private let hills = SCNNode()
    private let clouds = SCNNode()

    private struct Lot {
        let holder = SCNNode()
        var index = Int.min
    }
    private var lots: [[Lot]] = [[], []]
    private var props: [[Lot]] = [[], []]
    private var signs: [SCNNode] = []
    private var signKey = ""
    private var things: [Int: SCNNode] = [:]
    private var climate = -1
    private var landmarkArt = ""
    private var houses: [Int: [SCNNode]] = [:]
    private var greens: [Int: [SCNNode]] = [:]
    private let spark = Paint.dot()

    static let lane = 2.0
    private static let pitch = 9.0
    private static let tile = 8.0

    /// The game is stepped once for every picture drawn, on the drawing thread: nothing can stutter between them.
    weak var model: RunnerModel?
    var origin = 0
    var onEvent: ((RunnerModel.Event) -> Void)?
    private var lastLeg = 0
    private var eye = (x: 0.0, y: 3.3, z: 6.6, pitch: -0.17, kick: 0.0)
    private var lastTime = 0.0
    private var wasHigh = false

    func renderer(_ renderer: SCNSceneRenderer, updateAtTime time: TimeInterval) {
        guard let model else { return }
        let now = Date()
        let event = model.step(to: now)
        update(model, origin: origin, time: now.timeIntervalSinceReferenceDate)
        if event != .none || model.leg != lastLeg {
            lastLeg = model.leg
            DispatchQueue.main.async { self.onEvent?(event) }
        }
    }

    override init() {
        super.init()
        scene.background.contents = Paint.sky(top: 0x4FA3E8, low: 0xFBE3B4)

        // The eye: behind and above the courier, looking down the road.
        let lens = SCNCamera()
        lens.fieldOfView = 58
        lens.zNear = 0.2
        lens.zFar = 520
        lens.wantsHDR = true
        lens.wantsExposureAdaptation = false
        lens.bloomIntensity = 0.35
        lens.bloomThreshold = 1.0
        lens.bloomBlurRadius = 10
        lens.screenSpaceAmbientOcclusionIntensity = 0
        lens.screenSpaceAmbientOcclusionRadius = 1.6
        lens.motionBlurIntensity = 0.35
        lens.vignettingIntensity = 0.45
        lens.vignettingPower = 1.2
        lens.saturation = 1.12
        lens.contrast = 0.12
        camera.camera = lens
        camera.position = v3(0, 3.5, 7.4)
        camera.eulerAngles = v3(-0.17, 0, 0)
        scene.rootNode.addChildNode(camera)

        let daylight = SCNLight()
        daylight.type = .directional
        daylight.castsShadow = true
        daylight.shadowMode = .forward
        daylight.shadowColor = UIColor(white: 0, alpha: 0.42)
        daylight.shadowRadius = 4
        daylight.shadowSampleCount = 6
        daylight.shadowMapSize = CGSize(width: 2048, height: 2048)
        daylight.automaticallyAdjustsShadowProjection = true
        daylight.maximumShadowDistance = 70
        sun.light = daylight
        sun.eulerAngles = v3(-0.95, 0.75, 0)
        scene.rootNode.addChildNode(sun)

        let soft = SCNLight()
        soft.type = .ambient
        fill.light = soft
        scene.rootNode.addChildNode(fill)
        if let url = Bundle.main.url(forResource: "run-env", withExtension: "jpg"), let around = UIImage(contentsOfFile: url.path) {
            scene.lightingEnvironment.contents = around
        }

        // Ground, road and kerbs: long strips that slide under the runner and jump back a tile at a time.
        let earth = SCNPlane(width: 600, height: 620)
        ground.geometry = earth
        ground.eulerAngles = v3(-.pi / 2, 0, 0)
        ground.position = v3(0, -0.02, -250)
        scene.rootNode.addChildNode(ground)

        let strip = SCNPlane(width: 6.9, height: 320)
        road.geometry = strip
        road.eulerAngles = v3(-.pi / 2, 0, 0)
        road.position = v3(0, 0, -140)
        scene.rootNode.addChildNode(road)

        for side in [-1.0, 1.0] {
            let kerb = SCNNode(geometry: SCNBox(width: 2.6, height: 0.22, length: 320, chamferRadius: 0.04))
            kerb.position = v3(side * 4.75, 0.11, -140)
            kerbs.append(kerb)
            scene.rootNode.addChildNode(kerb)
        }

        // Far hills, clouds and the painted landmark of the city ahead.
        for index in 0..<16 {
            let far = index % 2 == 0
            let cone = SCNCone(topRadius: 0, bottomRadius: CGFloat(40 + scatter(index, 3) % 40), height: CGFloat(22 + scatter(index, 5) % 34))
            cone.radialSegmentCount = 7
            let hill = SCNNode(geometry: cone)
            hill.position = v3(Double(index - 8) * 46 + Double(scatter(index, 9) % 20), Double(cone.height) / 2 - 3, far ? -400 : -330)
            hill.castsShadow = false
            hills.addChildNode(hill)
        }
        scene.rootNode.addChildNode(hills)

        for index in 0..<9 {
            let puff = SCNNode()
            for part in 0..<3 {
                let ball = SCNSphere(radius: CGFloat(7 + scatter(index, part) % 6))
                ball.segmentCount = 12
                let material = SCNMaterial()
                material.lightingModel = .constant
                material.diffuse.contents = UIColor(white: 1, alpha: 0.92)
                ball.materials = [material]
                let node = SCNNode(geometry: ball)
                node.position = v3(Double(part) * 9 - 9, Double(part % 2) * 2.5, 0)
                node.scale = v3(1.5, 0.55, 1)
                node.castsShadow = false
                puff.addChildNode(node)
            }
            puff.position = v3(Double(scatter(index, 21) % 420) - 210, 62 + Double(scatter(index, 4) % 40), -260 - Double(scatter(index, 8) % 120))
            clouds.addChildNode(puff)
        }
        scene.rootNode.addChildNode(clouds)

        let canvas = SCNPlane(width: 120, height: 120)
        let paintMaterial = SCNMaterial()
        paintMaterial.lightingModel = .constant
        paintMaterial.isDoubleSided = true
        canvas.materials = [paintMaterial]
        landmark.geometry = canvas
        landmark.castsShadow = false
        landmark.isHidden = true
        scene.rootNode.addChildNode(landmark)

        // The street: a row of lots on each side, refilled as they pass behind.
        for side in 0..<2 {
            for _ in 0..<18 {
                let lot = Lot()
                scene.rootNode.addChildNode(lot.holder)
                lots[side].append(lot)
                let prop = Lot()
                scene.rootNode.addChildNode(prop.holder)
                props[side].append(prop)
            }
        }
        for _ in 0..<3 {
            let sign = SCNNode()
            sign.isHidden = true
            signs.append(sign)
            scene.rootNode.addChildNode(sign)
        }

        buildHero()
        gather()

        // The air rushing past: thin streaks that give the speed away.
        wind.particleImage = spark
        wind.birthRate = 4
        wind.particleLifeSpan = 2.2
        wind.particleSize = 0.035
        wind.particleSizeVariation = 0.02
        wind.particleColor = UIColor(white: 1, alpha: 0.5)
        wind.emitterShape = SCNBox(width: 13, height: 5, length: 2, chamferRadius: 0)
        wind.emittingDirection = v3(0, 0, 1)
        wind.spreadingAngle = 1
        wind.particleVelocity = 0.6
        wind.stretchFactor = 0.035
        wind.blendMode = .additive
        wind.isLightingEnabled = false
        let breeze = SCNNode()
        breeze.position = v3(0, 3.2, -34)
        breeze.addParticleSystem(wind)
        scene.rootNode.addChildNode(breeze)
        scene.rootNode.addChildNode(hero)
        scene.fogDensityExponent = 1.4
    }

    // MARK: The courier

    private func buildHero() {
        // The detailed runner first; the simpler courier if it cannot be read.
        let casts: [(file: String, clips: [String: String])] = [
            ("runner", ["Run": "Sprint_Loop", "Roll": "Roll", "Death": "Death01", "Idle": "Idle_Loop", "Jump": "Jump_Loop"]),
            ("courier", ["Run": "Run", "Roll": "Roll", "Death": "Death", "Idle": "Idle"]),
        ]
        for cast in casts {
            guard rig == nil, let loaded = Models.load(cast.file) else { continue }
            let node = loaded.node
            node.eulerAngles = v3(0, .pi, 0)
            if cast.file == "runner" {
                node.enumerateHierarchy { child, _ in
                    for material in child.geometry?.materials ?? [] where material.name == "MI_Hair_1" {
                        material.diffuse.contents = ui(0x2B1D12)
                    }
                }
                if let back = node.childNode(withName: "spine_03", recursively: true) {
                    // The mail bag, carried on the upper back.
                    let bag = SCNNode()
                    bag.transform = SCNMatrix4(m11: 1, m12: 0, m13: 0, m14: 0, m21: 0, m22: 0.9745, m23: 0.2246, m24: 0,
                                               m31: 0, m32: -0.2246, m33: 0.9745, m34: 0, m41: 0, m42: 0.0943, m43: -0.1906, m44: 1)
                    let leather = ui(0x7A4A22)
                    bag.addChildNode(piece(SCNBox(width: 0.3, height: 0.36, length: 0.15, chamferRadius: 0.05), leather))
                    bag.addChildNode(piece(SCNBox(width: 0.31, height: 0.13, length: 0.16, chamferRadius: 0.04), ui(0x8E5A2C), at: v3(0, 0.12, -0.005)))
                    bag.addChildNode(piece(SCNBox(width: 0.06, height: 0.06, length: 0.02, chamferRadius: 0.01), ui(0xF2C14E), at: v3(0, 0.05, -0.085)))
                    back.addChildNode(bag)
                }
            } else {
                Models.finish(node) { name, material in
                    material.roughness.contents = NSNumber(value: 0.7)
                    if name == "Green" { material.diffuse.contents = ui(0x2F6FDE) }
                    if name == "LightGreen" { material.diffuse.contents = ui(0x5C93F0) }
                }
                node.scale = v3(1.12, 1.12, 1.12)
            }
            hero.addChildNode(node)
            rig = node
            for (key, clip) in cast.clips {
                guard let player = loaded.clips[clip] else { continue }
                player.animation.usesSceneTimeBase = false
                player.animation.blendInDuration = key == "Jump" ? 0.08 : 0.12
                if key == "Death" || key == "Roll" {
                    player.animation.repeatCount = 1
                    player.animation.isRemovedOnCompletion = false
                }
                if key == "Roll" { player.speed = CGFloat(max(1, player.animation.duration / 0.85)) }
                node.addAnimationPlayer(player, forKey: key)
                player.stop()
                clips[key] = player
            }
            sprint = cast.file == "runner"
        }
        let coat = 0x2F6FDE, cap = 0xE2A93B, skin = 0xF0C9A0, trousers = 0xD9A441, leather = 0x7A4A22, red = 0xE8452C

        body.addChildNode(piece(SCNCapsule(capRadius: 0.27, height: 0.82), ui(coat), at: v3(0, 1.22, 0)))
        body.addChildNode(piece(SCNCone(topRadius: 0.27, bottomRadius: 0.4, height: 0.42), ui(coat), at: v3(0, 0.9, 0)))
        body.addChildNode(piece(SCNSphere(radius: 0.25), ui(skin), at: v3(0, 1.82, 0)))
        // Hair at the back, a soft cap and its peak.
        body.addChildNode(piece(SCNSphere(radius: 0.255), ui(0x5A3A22), at: v3(0, 1.84, 0.045)))
        let crown = piece(SCNSphere(radius: 0.31), ui(cap), at: v3(0, 1.98, 0.02))
        crown.scale = v3(1.08, 0.5, 1.12)
        body.addChildNode(crown)
        let peak = piece(SCNCylinder(radius: 0.2, height: 0.035), ui(cap), at: v3(0, 1.93, -0.24))
        body.addChildNode(peak)
        body.addChildNode(piece(SCNSphere(radius: 0.045), ui(cap), at: v3(0, 2.13, 0.02)))

        let ring = piece(SCNTorus(ringRadius: 0.2, pipeRadius: 0.07), ui(red), at: v3(0, 1.56, 0))
        body.addChildNode(ring)
        scarf.position = v3(0.14, 1.56, 0.16)
        scarf.addChildNode(piece(SCNBox(width: 0.13, height: 0.05, length: 0.5, chamferRadius: 0.02), ui(red), at: v3(0, 0, 0.25)))
        body.addChildNode(scarf)

        let pack = piece(SCNBox(width: 0.4, height: 0.44, length: 0.2, chamferRadius: 0.06), ui(leather), at: v3(0, 1.25, 0.31))
        body.addChildNode(pack)
        body.addChildNode(piece(SCNBox(width: 0.42, height: 0.14, length: 0.22, chamferRadius: 0.04), ui(0x8E5A2C), at: v3(0, 1.4, 0.31)))
        body.addChildNode(piece(SCNBox(width: 0.08, height: 0.08, length: 0.03, chamferRadius: 0.01), ui(cap), at: v3(0, 1.3, 0.42)))

        for side in [-1.0, 1.0] {
            let shoulder = SCNNode()
            shoulder.position = v3(side * 0.35, 1.5, 0)
            shoulder.addChildNode(piece(SCNCapsule(capRadius: 0.09, height: 0.62), ui(coat), at: v3(0, -0.27, 0)))
            shoulder.addChildNode(piece(SCNSphere(radius: 0.095), ui(skin), at: v3(0, -0.6, 0)))
            arms.append(shoulder)
            body.addChildNode(shoulder)

            let hip = SCNNode()
            hip.position = v3(side * 0.15, 0.86, 0)
            hip.addChildNode(piece(SCNCapsule(capRadius: 0.11, height: 0.8), ui(trousers), at: v3(0, -0.38, 0)))
            hip.addChildNode(piece(SCNBox(width: 0.19, height: 0.14, length: 0.34, chamferRadius: 0.05), ui(0x4A2E18), at: v3(0, -0.79, -0.07)))
            legs.append(hip)
            body.addChildNode(hip)
        }
        if rig == nil { hero.addChildNode(body) }

        dust.particleImage = spark
        dust.birthRate = 0
        dust.particleLifeSpan = 0.4
        dust.particleLifeSpanVariation = 0.2
        dust.particleSize = 0.16
        dust.particleSizeVariation = 0.08
        dust.particleColor = UIColor(white: 1, alpha: 0.5)
        dust.particleVelocity = 1.2
        dust.particleVelocityVariation = 0.8
        dust.spreadingAngle = 50
        dust.emittingDirection = v3(0, 0.6, 1)
        dust.acceleration = v3(0, 0.6, 9)
        dust.blendMode = .alpha
        dust.isLightingEnabled = false
        let fade = CABasicAnimation(keyPath: "opacity")
        fade.fromValue = 0.55
        fade.toValue = 0
        dust.propertyControllers = [.opacity: SCNParticlePropertyController(animation: fade)]
        let feet = SCNNode()
        feet.position = v3(0, 0.08, 0.2)
        feet.addParticleSystem(dust)
        hero.addChildNode(feet)
    }

    /// People on the pavement, who wave as the courier passes.
    private func gather() {
        let shirts = [0xE8452C, 0xF2C14E, 0x3FBF7F, 0xF3EEE4]
        for index in 0..<4 {
            guard let loaded = Models.load("courier") else { return }
            let node = loaded.node
            Models.finish(node) { name, material in
                if name == "Green" { material.diffuse.contents = ui(shirts[index]) }
                if name == "LightGreen" { material.diffuse.contents = Self.mix(shirts[index], 0xFFFFFF, 0.3) }
            }
            node.childNode(withName: "Backpack", recursively: true)?.isHidden = true
            if let player = loaded.clips[index % 2 == 0 ? "Wave" : "Walk"] {
                player.animation.usesSceneTimeBase = false
                node.addAnimationPlayer(player, forKey: "stand")
                player.play()
            }
            let holder = SCNNode()
            holder.addChildNode(node)
            scene.rootNode.addChildNode(holder)
            crowd.append(holder)
        }
    }

    // MARK: Pieces of the street

    private func colours(_ look: Int, _ variant: Int) -> (String, SCNMaterial) -> Void {
        let place = RunnerClimate.all[look]
        let wall = place.walls[variant % place.walls.count]
        let recolour = look == 0 || look == 3 || look == 4
        return { name, material in
            switch name {
            case "Glass":
                material.roughness.contents = NSNumber(value: 0.1)
                material.metalness.contents = NSNumber(value: 0.75)
                material.diffuse.contents = place.night ? ui(0x141A30) : ui(0x6FA3CF)
                if place.night, variant % 3 != 2 { material.emission.contents = ui(variant % 2 == 0 ? 0xFFD98A : 0xBFE0FF) }
            case "Windows" where place.night:
                material.diffuse.contents = ui(0x2A2412)
                material.emission.contents = ui(variant % 2 == 0 ? 0xE9B960 : 0x9FC4E8)
            case "Windows" where look == 1:
                material.roughness.contents = NSNumber(value: 0.15)
                material.metalness.contents = NSNumber(value: 0.6)
            case "Main" where recolour: material.diffuse.contents = ui(wall)
            case "Bricks" where recolour: material.diffuse.contents = Self.mix(wall, 0x000000, 0.16)
            case "Dark" where recolour: material.diffuse.contents = ui([0x9A7848, 0, 0, 0x141A30, 0x6E7682][look])
            case "White" where look == 0: material.diffuse.contents = ui(0xF3E6C6)
            default: break
            }
        }
    }

    /// The houses of a land, each with its street wall on z = 0.
    private func homes(_ look: Int) -> [SCNNode] {
        let kits = RunnerKit.houses[look]
        let built = kits.enumerated().compactMap { Models.piece($0.element, anchored: true, paint: colours(look, $0.offset)) }
        if built.count == kits.count {
            // Walls gather grime near the ground and stay cleaner higher up.
            let head = """
            float3 worldly = (scn_frame.inverseViewTransform * float4(_surface.position, 1.0)).xyz;
            float3 facing = normalize((scn_frame.inverseViewTransform * float4(_surface.normal, 0.0)).xyz);
            float3 local = worldly - scn_node.modelTransform[3].xyz;
            float grime = mix(0.62, 1.0, smoothstep(0.0, 3.2, worldly.y));
            """
            // Courses of brick or dressed stone, drawn by arithmetic on where the wall is; they fade out with distance.
            func courses(_ wide: Double, _ tall: Double, _ depth: Double) -> String {
                head + """
                float along = abs(facing.x) > abs(facing.z) ? local.z : local.x;
                float row = floor(local.y / \(tall));
                float u = along / \(wide) + 0.5 * fmod(row, 2.0);
                float2 cell = float2(fract(u), fract(local.y / \(tall)));
                float joint = smoothstep(0.0, 0.07, cell.x) * (1.0 - smoothstep(0.93, 1.0, cell.x)) * smoothstep(0.0, 0.13, cell.y) * (1.0 - smoothstep(0.87, 1.0, cell.y));
                float tone = fract(sin(dot(float2(floor(u), row), float2(12.9898, 78.233))) * 43758.5453);
                float closeby = clamp(1.0 - length(_surface.position) / 60.0, 0.0, 1.0) * step(abs(facing.y), 0.5);
                float stone = (1.0 - \(depth) + \(depth) * joint) * (0.9 + 0.2 * tone);
                _surface.diffuse.rgb *= grime * mix(1.0, stone, closeby);
                """
            }
            let plain = head + "_surface.diffuse.rgb *= grime;"
            let brick = courses(0.62, 0.26, 0.34), ashlar = courses(1.3, 0.55, 0.2)
            for house in built {
                house.enumerateHierarchy { child, _ in
                    for material in child.geometry?.materials ?? [] {
                        let name = material.name ?? ""
                        let walls = name.contains("Brick") || name.contains("Stone") ? brick
                            : (["Main", "Plaster", "Beige", "LightYellow"].contains(name) ? ashlar : plain)
                        material.shaderModifiers = [.surface: walls]
                    }
                }
            }
            return built
        }
        return (0..<4).map { variant in
            let wrap = SCNNode()
            let old = house(look, variant)
            old.eulerAngles = v3(0, -.pi / 2, 0)
            old.position = v3(0, 0, -3.3)
            wrap.addChildNode(old)
            return wrap
        }
    }

    private func plants(_ look: Int) -> [SCNNode] {
        let place = RunnerClimate.all[look]
        let built = RunnerKit.greens[look].compactMap { kit -> SCNNode? in
            guard let model = Models.piece(kit, anchored: false) else { return nil }
            if kit.file.hasPrefix("sp_") {
                let glow = ui(place.night ? 0xFFE2A0 : 0xFFF3C4)
                for z in [-0.55, 0.55] {
                    let lamp = piece(SCNSphere(radius: 0.17), glow, at: v3(0, 4.42, z), emission: place.night || look == 2 ? glow : nil)
                    lamp.castsShadow = false
                    model.addChildNode(lamp)
                }
            }
            return model
        }
        return built.isEmpty ? [green(look)] : built
    }

    private func proto(_ kit: RunnerKit, paint: (String, SCNMaterial) -> Void = { _, _ in }) -> SCNNode? {
        if let known = protos[kit.file] { return known.clone() }
        guard let made = Models.piece(kit, anchored: false, paint: paint) else { return nil }
        protos[kit.file] = made
        return made.clone()
    }

    private func house(_ look: Int, _ variant: Int) -> SCNNode {
        let climate = RunnerClimate.all[look]
        let node = SCNNode()
        let wall = climate.walls[variant % climate.walls.count]
        let width = 6.2, depth = 8.4
        let heights: [[Double]] = [[5.5, 7.5, 4.6, 6.5], [5.5, 7.5, 4.6, 6.5], [8, 9.5, 7, 11], [16, 24, 12, 30]]
        let tall = heights[climate.style][variant % 4]
        let box = SCNBox(width: width, height: tall, length: depth, chamferRadius: climate.style == 3 ? 0.05 : 0.14)
        let face = matte(Paint.wall(wall, style: climate.style, night: climate.night, seed: look * 10 + variant),
                         emission: climate.night ? Paint.wall(wall, style: climate.style, night: true, seed: look * 10 + variant, glow: true) : nil)
        let grid = climate.style == 3 ? 4.0 : 4.6
        for property in [face.diffuse, face.emission] {
            property.wrapS = .repeat
            property.wrapT = .repeat
            property.contentsTransform = SCNMatrix4MakeScale(Float(depth / grid), Float(tall / grid), 1)
        }
        let top = matte(ui(climate.roofs[variant % climate.roofs.count]))
        box.materials = [face, face, face, face, top, top]
        let shell = SCNNode(geometry: box)
        shell.position = v3(0, tall / 2, 0)
        node.addChildNode(shell)

        switch climate.style {
        case 0:
            // Flat roof with a parapet, an awning over the street, sometimes a dome.
            node.addChildNode(piece(SCNBox(width: width + 0.3, height: 0.5, length: depth + 0.3, chamferRadius: 0.1), ui(wall), at: v3(0, tall + 0.1, 0)))
            if variant % 2 == 0 {
                let dome = piece(SCNSphere(radius: 1.7), ui(variant % 4 == 0 ? climate.trim : 0xF0D49A), at: v3(0, tall + 0.2, 0.6))
                dome.scale = v3(1, 0.8, 1)
                node.addChildNode(dome)
            }
            let awning = piece(SCNBox(width: 1.9, height: 0.08, length: 4.4, chamferRadius: 0.02), ui(variant % 2 == 0 ? 0xE8452C : climate.trim), at: v3(0, 2.7, 0))
            awning.name = "awning"
            node.addChildNode(awning)
        case 1:
            let roof = SCNPyramid(width: width + 0.7, height: 3.4, length: depth + 0.7)
            node.addChildNode(piece(roof, ui(climate.roofs[variant % climate.roofs.count]), at: v3(0, tall, 0)))
            // Timber beams across the plaster.
            for level in stride(from: 2.6, to: tall, by: 2.6) {
                node.addChildNode(piece(SCNBox(width: width + 0.1, height: 0.2, length: depth + 0.1, chamferRadius: 0), ui(climate.trim), at: v3(0, level, 0)))
            }
            if variant % 3 == 0 {
                node.addChildNode(piece(SCNCylinder(radius: 1.3, height: tall + 4), ui(0xD9C7A0), at: v3(0, (tall + 4) / 2, -depth / 2 + 0.6)))
                node.addChildNode(piece(SCNCone(topRadius: 0, bottomRadius: 1.6, height: 3), ui(0x2F6FDE), at: v3(0, tall + 5.5, -depth / 2 + 0.6)))
            }
        case 2:
            node.addChildNode(piece(SCNBox(width: width + 0.3, height: 0.35, length: depth + 0.3, chamferRadius: 0.05), ui(0xE9DCC0), at: v3(0, tall + 0.05, 0)))
            for index in 0..<2 {
                node.addChildNode(piece(SCNBox(width: 0.8, height: 2.2, length: 0.8, chamferRadius: 0.05), ui(0x8E3622),
                                        at: v3(index == 0 ? -1.4 : 1.5, tall + 1.1, index == 0 ? -2 : 2.2)))
            }
            if variant % 4 == 1 {
                let stack = piece(SCNCylinder(radius: 0.7, height: tall + 9), ui(0x9A3A26), at: v3(0.6, (tall + 9) / 2, -1))
                node.addChildNode(stack)
                let smoke = SCNParticleSystem()
                smoke.particleImage = spark
                smoke.birthRate = 7
                smoke.particleLifeSpan = 5
                smoke.particleSize = 2.2
                smoke.particleSizeVariation = 0.8
                smoke.particleColor = UIColor(white: 0.25, alpha: 0.5)
                smoke.particleVelocity = 2.6
                smoke.spreadingAngle = 14
                smoke.emittingDirection = v3(0.3, 1, 0)
                smoke.blendMode = .alpha
                smoke.isLightingEnabled = false
                let chimney = SCNNode()
                chimney.position = v3(0.6, tall + 9.2, -1)
                chimney.addParticleSystem(smoke)
                node.addChildNode(chimney)
            }
            node.addChildNode(piece(SCNBox(width: 1.6, height: 0.08, length: 3.6, chamferRadius: 0.02), ui(variant % 2 == 0 ? 0x2F6FDE : 0xF2C14E), at: v3(0, 3.0, 0)))
        default:
            // A crown on the tower, and a lit sign's worth of colour low down.
            node.addChildNode(piece(SCNBox(width: width * 0.6, height: 1.6, length: depth * 0.6, chamferRadius: 0.05), ui(climate.roofs[0]), at: v3(0, tall + 0.8, 0)))
            let band = ui([0xE8452C, 0xF2C14E, 0x2F6FDE, 0x3FBF7F][variant % 4])
            node.addChildNode(piece(SCNBox(width: width + 0.16, height: 0.5, length: depth + 0.1, chamferRadius: 0.05), band,
                                    at: v3(0, 3.6, 0), emission: climate.night ? band : nil))
        }
        node.enumerateChildNodes { child, _ in
            if child.name == "awning" { child.position.x = Float(width / 2 + 0.7) }
        }
        return node
    }

    private func green(_ look: Int) -> SCNNode {
        let climate = RunnerClimate.all[look]
        let node = SCNNode()
        switch climate.style {
        case 0:
            // A date palm.
            node.addChildNode(piece(SCNCylinder(radius: 0.16, height: 4.6), ui(0x8E6A3A), at: v3(0, 2.3, 0)))
            for index in 0..<7 {
                let frond = piece(SCNBox(width: 0.45, height: 0.05, length: 2.3, chamferRadius: 0.02), ui(0x3E8F4E), at: v3(0, 0, 1.0))
                let arm = SCNNode()
                arm.position = v3(0, 4.6, 0)
                arm.eulerAngles = v3(0.45, Double(index) / 7 * 2 * .pi, 0)
                arm.addChildNode(frond)
                node.addChildNode(arm)
            }
        case 1, 4:
            node.addChildNode(piece(SCNCylinder(radius: 0.14, height: 1.9), ui(0x6B4423), at: v3(0, 0.95, 0)))
            let crown = SCNSphere(radius: 1.25)
            crown.segmentCount = 10
            node.addChildNode(piece(crown, ui(look == 1 ? 0x3F8F4A : 0x4FAE5A), at: v3(0, 2.7, 0)))
            let second = SCNSphere(radius: 0.85)
            second.segmentCount = 10
            node.addChildNode(piece(second, ui(look == 1 ? 0x4FA35A : 0x62C06C), at: v3(0.5, 3.4, 0.2)))
        default:
            // A street lamp.
            node.addChildNode(piece(SCNCylinder(radius: 0.07, height: 4.2), ui(0x1C1C22), at: v3(0, 2.1, 0)))
            node.addChildNode(piece(SCNBox(width: 0.9, height: 0.07, length: 0.07, chamferRadius: 0), ui(0x1C1C22), at: v3(0.4, 4.2, 0)))
            let glow = ui(climate.night ? 0xFFE2A0 : 0xFFF3C4)
            node.addChildNode(piece(SCNSphere(radius: 0.22), glow, at: v3(0.82, 4.08, 0), emission: glow))
        }
        return node
    }

    private func thing(_ kind: RunnerModel.Kind) -> SCNNode {
        let node = SCNNode()
        switch kind {
        case .barrel where proto(RunnerKit.barrel) != nil:
            if let model = proto(RunnerKit.barrel) { node.addChildNode(model) }
        case .cart where proto(RunnerKit.cart) != nil:
            if let model = proto(RunnerKit.cart) { node.addChildNode(model) }
        case .barrier where proto(RunnerKit.fence) != nil:
            if let model = proto(RunnerKit.fence) { node.addChildNode(model) }
        case .coin where proto(RunnerKit.coin) != nil:
            let gold: (String, SCNMaterial) -> Void = { name, material in
                material.diffuse.contents = ui(name == "Yellow" ? 0xF6C445 : 0xD99A1E)
                material.metalness.contents = NSNumber(value: 1.0)
                material.roughness.contents = NSNumber(value: 0.28)
                material.emission.contents = ui(0x3A2600)
            }
            if let model = proto(RunnerKit.coin, paint: gold) {
                model.position = v3(0, -0.31, 0)
                node.addChildNode(model)
            }
        case .barrel:
            node.addChildNode(piece(SCNCylinder(radius: 0.56, height: 1.15), ui(0xC98A3A), at: v3(0, 0.58, 0)))
            for level in [0.22, 0.58, 0.94] {
                node.addChildNode(piece(SCNCylinder(radius: 0.585, height: 0.09), ui(0x2F6FDE), at: v3(0, level, 0)))
            }
            node.addChildNode(piece(SCNCylinder(radius: 0.5, height: 0.03), ui(0x9A6426), at: v3(0, 1.16, 0)))
        case .cart:
            node.addChildNode(piece(SCNBox(width: 1.7, height: 0.62, length: 1.15, chamferRadius: 0.05), ui(0xE8452C), at: v3(0, 0.86, 0)))
            let hay = piece(SCNSphere(radius: 0.82), ui(0xF2C14E), at: v3(0, 1.28, 0))
            hay.scale = v3(1.02, 0.62, 0.7)
            node.addChildNode(hay)
            for x in [-0.6, 0.6] {
                for z in [-0.62, 0.62] {
                    let wheel = piece(SCNCylinder(radius: 0.42, height: 0.1), ui(0x2F6FDE), at: v3(x, 0.42, z))
                    wheel.eulerAngles = v3(.pi / 2, 0, 0)
                    node.addChildNode(wheel)
                    let hub = piece(SCNCylinder(radius: 0.12, height: 0.13), ui(0xF2C14E), at: v3(x, 0.42, z))
                    hub.eulerAngles = v3(.pi / 2, 0, 0)
                    node.addChildNode(hub)
                }
            }
        case .barrier:
            let board = SCNBox(width: 1.9, height: 0.36, length: 0.12, chamferRadius: 0.03)
            let face = matte(Paint.stripes())
            board.materials = [face]
            let plank = SCNNode(geometry: board)
            plank.position = v3(0, 0.74, 0)
            node.addChildNode(plank)
            for x in [-0.84, 0.84] {
                node.addChildNode(piece(SCNBox(width: 0.15, height: 0.95, length: 0.15, chamferRadius: 0.03), ui(0xF2C14E), at: v3(x, 0.475, 0)))
                node.addChildNode(piece(SCNBox(width: 0.34, height: 0.12, length: 0.5, chamferRadius: 0.03), ui(0x2F6FDE), at: v3(x, 0.06, 0)))
            }
        case .beam:
            for x in [-0.95, 0.95] {
                node.addChildNode(piece(SCNBox(width: 0.18, height: 2.5, length: 0.18, chamferRadius: 0.03), ui(0xD9A441), at: v3(x, 1.25, 0)))
                node.addChildNode(piece(SCNBox(width: 0.36, height: 0.14, length: 0.36, chamferRadius: 0.03), ui(0x2F6FDE), at: v3(x, 0.07, 0)))
                let lantern = ui(0xFFE08A)
                node.addChildNode(piece(SCNSphere(radius: 0.13), lantern, at: v3(x * 0.55, 1.55, 0), emission: lantern))
            }
            node.addChildNode(piece(SCNBox(width: 2.2, height: 0.3, length: 0.22, chamferRadius: 0.04), ui(0xE8452C), at: v3(0, 1.95, 0)))
        case .coin:
            let gold = ui(0xF6C445)
            let disc = piece(SCNCylinder(radius: 0.3, height: 0.07), gold, emission: ui(0x5A3D00))
            disc.geometry?.firstMaterial?.specular.contents = UIColor.white
            disc.eulerAngles = v3(.pi / 2, 0, 0)
            node.addChildNode(disc)
        case .magnet, .boots, .scroll:
            let name = kind == .magnet ? "run-magnet" : (kind == .boots ? "run-boots" : "run-scroll")
            let card = SCNPlane(width: 1.25, height: 1.25)
            let material = SCNMaterial()
            material.lightingModel = .constant
            material.isDoubleSided = true
            material.diffuse.contents = UIImage(named: name) ?? ui(0xE8452C)
            card.materials = [material]
            let picture = SCNNode(geometry: card)
            picture.constraints = [SCNBillboardConstraint()]
            node.addChildNode(picture)
            let halo = ui(0xFFE08A, 0.35)
            let ring = piece(SCNTorus(ringRadius: 0.78, pipeRadius: 0.035), halo, emission: ui(0xFFE08A))
            ring.eulerAngles = v3(.pi / 2, 0, 0)
            ring.name = "ring"
            node.addChildNode(ring)
        }
        if kind == .coin || kind == .magnet || kind == .boots || kind == .scroll {
            node.enumerateChildNodes { child, _ in child.castsShadow = false }
        }
        return node
    }

    // MARK: Light and land

    private func wear(_ look: Int) {
        guard look != climate else { return }
        climate = look
        let place = RunnerClimate.all[look]
        // A photographed sky lights the land it hangs over (Poly Haven panoramas, public domain).
        let heaven = ["day", "dusk", "dusk", "night", "day"][look]
        let horizon = [0xC9C2B0, 0xA9AEA8, 0xB7A690, 0x23252F, 0x9CA1AE][look]
        if let far = Self.picture("sky-" + heaven), let near = Self.picture("env-" + heaven) {
            scene.background.contents = far
            scene.lightingEnvironment.contents = near
            scene.fogColor = ui(horizon)
            hills.isHidden = true
            clouds.isHidden = true
        } else {
            scene.background.contents = Paint.sky(top: place.skyTop, low: place.skyLow)
            scene.fogColor = ui(place.haze)
            clouds.isHidden = place.night
        }
        scene.fogStartDistance = place.night ? 40 : 60
        scene.fogEndDistance = place.night ? 210 : 280
        sun.light?.color = ui(place.sun)
        sun.light?.intensity = CGFloat(place.sunPower * 0.8)
        fill.light?.color = ui(place.fill)
        fill.light?.intensity = CGFloat(place.fillPower * 0.3)
        scene.lightingEnvironment.intensity = place.night ? 1.1 : (look == 0 ? 1.45 : 1.15)

        let surface = ["road-sand", "road-cobble", "road-asphalt", "road-asphalt", "road-asphalt"][look]
        let asphalt = matte(Self.picture(surface) ?? Paint.road(place.road, night: place.night))
        asphalt.normal.contents = Self.picture(surface + "-n")
        asphalt.roughness.contents = NSNumber(value: place.night ? 0.38 : (look == 0 ? 0.95 : 0.72))
        if place.night { asphalt.multiply.contents = ui(0xA8B0D0) }
        for property in [asphalt.diffuse, asphalt.normal] {
            property.wrapS = .repeat
            property.wrapT = .repeat
            property.contentsTransform = SCNMatrix4MakeScale(1, Float(320 / Self.tile), 1)
            property.mipFilter = .linear
            property.maxAnisotropy = 8
        }
        road.geometry?.materials = [asphalt]

        let earth = matte(Paint.ground(place.ground))
        earth.diffuse.wrapS = .repeat
        earth.diffuse.wrapT = .repeat
        earth.diffuse.contentsTransform = SCNMatrix4MakeScale(75, 77.5, 1)
        earth.diffuse.mipFilter = .linear
        ground.geometry?.materials = [earth]

        let slabs = matte((Self.picture("road-pave") as Any?) ?? ui(place.kerb))
        slabs.normal.contents = Self.picture("road-pave-n")
        slabs.multiply.contents = Self.mix(place.kerb, 0xFFFFFF, 0.45)
        for property in [slabs.diffuse, slabs.normal] {
            property.wrapS = .repeat
            property.wrapT = .repeat
            property.contentsTransform = SCNMatrix4MakeScale(1, Float(320 / Self.tile), 1)
            property.mipFilter = .linear
            property.maxAnisotropy = 8
        }
        let edge = matte(Self.mix(place.kerb, 0xFFFFFF, 0.3))
        for kerb in kerbs { kerb.geometry?.materials = [edge, edge, edge, edge, slabs, edge] }
        swaying = look == 0 || look == 1 || look == 4
        dust.particleColor = Self.mix(place.road, 0xFFFFFF, 0.5).withAlphaComponent(0.55)
    }

    private static var pictures: [String: UIImage] = [:]
    private static func picture(_ name: String) -> UIImage? {
        if let known = pictures[name] { return known }
        guard let url = Bundle.main.url(forResource: name, withExtension: "jpg"), let image = UIImage(contentsOfFile: url.path) else { return nil }
        pictures[name] = image
        return image
    }

    private static func mix(_ a: Int, _ b: Int, _ t: Double) -> UIColor {
        func channel(_ shift: Int) -> CGFloat {
            let x = Double((a >> shift) & 0xFF), y = Double((b >> shift) & 0xFF)
            return CGFloat((x + (y - x) * t) / 255)
        }
        return UIColor(red: channel(16), green: channel(8), blue: channel(0), alpha: 1)
    }

    // MARK: Every frame

    func update(_ model: RunnerModel, origin: Int, time: Double) {
        let from = RunnerRoute.stop(origin + model.leg), to = RunnerRoute.stop(origin + model.leg + 1)
        let into = model.into
        wear(into < 0.5 ? from.look : to.look)

        // The strips slide a tile and snap back; nobody can tell.
        let slip = model.distance.truncatingRemainder(dividingBy: Self.tile)
        road.position.z = Float(-140 + slip)
        for kerb in kerbs { kerb.position.z = Float(-140 + slip) }
        wind.particleVelocity = CGFloat(model.running ? model.speed * 1.6 : 0.6)
        wind.birthRate = model.running ? CGFloat(10 + model.speed * 1.2) : 4
        ground.position.z = Float(-250 + slip)

        // The city ahead: its landmark grows out of the haze.
        if to.art != landmarkArt {
            landmarkArt = to.art
            landmark.geometry?.firstMaterial?.diffuse.contents = UIImage(named: to.art)
        }
        if UIImage(named: to.art) != nil, into > 0.1, !RunnerClimate.all[climate < 0 ? 0 : climate].night {
            let near = min(1, (into - 0.1) / 0.9)
            landmark.isHidden = false
            let size = 0.5 + 0.3 * near
            landmark.scale = v3(size, size, 1)
            landmark.position = v3(0, 60 * size - 2, -300 + 150 * near * near)
            landmark.opacity = CGFloat(min(1, (into - 0.1) * 6))
        } else {
            landmark.isHidden = true
        }

        street(model, origin: origin)
        for (index, person) in crowd.enumerated() {
            // Two stand and wave; two walk the same way as the courier and are overtaken.
            let walks = index % 2 == 1
            let period = 64.0, offset = Double(index) * 16 + 9
            let along = model.distance - (walks ? time.truncatingRemainder(dividingBy: 100_000) * 1.3 : 0)
            let turn = ((along - 6 - offset) / period).rounded(.up)
            let place = turn * period + offset
            let side = scatter(Int(turn), index + 40) % 2 == 0 ? -1.0 : 1.0
            person.position = v3(side * (walks ? 4.0 : 5.4), 0.22, along - place)
            person.eulerAngles = v3(0, walks ? .pi : (side < 0 ? .pi / 2 : -.pi / 2), 0)
        }
        signposts(model, from: from, to: to)
        items(model, time: time)
        courier(model, time: time)

        let lens = camera.camera
        lens?.fieldOfView = CGFloat(58 + min(10, max(0, model.speed - 10) * 0.7))
        // The eye is a second runner: it rises with a jump, drops under a beam, leans into a turn and feels the landing.
        let dt = min(0.05, max(0, time - lastTime))
        lastTime = time
        let low = model.slide > 0 && model.height <= 0.05
        let since = time - model.crashedAt.timeIntervalSinceReferenceDate
        let shake = model.crashed ? sin(time * 55) * max(0, 0.3 - since) : 0
        if wasHigh, model.height <= 0.02 { eye.kick = -0.22 }
        wasHigh = model.height > 0.3
        eye.kick += (0 - eye.kick) * min(1, dt * 9)
        let ease = min(1, dt * 11)
        let wantX = model.x * Self.lane * 0.72
        let lean = wantX - eye.x
        eye.x += lean * min(1, dt * 7)
        eye.y += ((low ? 1.75 : 3.3) + model.height * 1.15 + (model.crashed ? -0.6 * min(1, since) : 0) - eye.y) * ease
        eye.z += ((low ? 5.6 : (model.crashed ? 5.2 : 6.6)) - eye.z) * ease
        eye.pitch += ((low ? -0.05 : -0.17) - model.height * 0.05 - eye.pitch) * ease
        let stride = model.running && model.height <= 0.05 && !low ? sin(time * (9 + model.speed * 0.35) * 2) * 0.035 : 0
        camera.position = v3(eye.x + shake, eye.y + eye.kick + stride, eye.z)
        camera.eulerAngles = v3(eye.pitch + eye.kick * 0.08, -model.x * 0.03, -lean * 0.05)
    }

    private func street(_ model: RunnerModel, origin: Int) {
        let sway = lastTime.truncatingRemainder(dividingBy: 10_000)
        let first = Int((model.distance / Self.pitch).rounded(.down)) - 1
        for side in 0..<2 {
            let sign = side == 0 ? -1.0 : 1.0
            for slot in 0..<lots[side].count {
                let index = first + slot
                let place = Double(index) * Self.pitch
                let ahead = place - model.distance
                let look = RunnerRoute.stop(origin + Int((place / RunnerModel.legLength).rounded())).look
                if lots[side][slot].index != index * 8 + look {
                    lots[side][slot].index = index * 8 + look
                    let holder = lots[side][slot].holder
                    holder.childNodes.forEach { $0.removeFromParentNode() }
                    if houses[look] == nil { houses[look] = homes(look) }
                    let row = houses[look] ?? []
                    if !row.isEmpty {
                        // The street wall of the house turns to the road on either side.
                        let home = row[scatter(index, side) % row.count].clone()
                        home.eulerAngles = v3(0, sign < 0 ? .pi / 2 : -.pi / 2, 0)
                        holder.addChildNode(home)
                    }
                    let grown = props[side][slot].holder
                    grown.childNodes.forEach { $0.removeFromParentNode() }
                    if scatter(index, side + 7) % 2 == 0 {
                        if greens[look] == nil { greens[look] = plants(look) }
                        let row = greens[look] ?? []
                        if !row.isEmpty {
                            let plant = row[scatter(index, side + 3) % row.count].clone()
                            plant.eulerAngles = v3(0, Double(scatter(index, side + 5) % 6), 0)
                            grown.addChildNode(plant)
                        }
                    }
                }
                lots[side][slot].holder.position = v3(sign * 6.4, 0, -ahead)
                props[side][slot].holder.position = v3(sign * 4.7, 0.22, -ahead - Self.pitch / 2)
                props[side][slot].holder.eulerAngles = swaying ? v3(sin(sway * 1.1 + Double(index)) * 0.022, 0, sin(sway * 0.8 + Double(index) * 1.7) * 0.03) : v3(0, 0, 0)
            }
        }
    }

    private func signposts(_ model: RunnerModel, from: RunnerStop, to: RunnerStop) {
        let total = RunnerRoute.km(from, to)
        let every = RunnerModel.legLength / 4
        let key = "\(model.leg)-\(to.id)"
        if key != signKey {
            signKey = key
            for (mark, sign) in signs.enumerated() {
                sign.childNodes.forEach { $0.removeFromParentNode() }
                let left = total * (1 - Double(mark + 1) / 4)
                sign.addChildNode(piece(SCNCylinder(radius: 0.09, height: 3.2), ui(0x4A3A2A), at: v3(0, 1.6, 0)))
                let board = SCNBox(width: 3.0, height: 1.5, length: 0.12, chamferRadius: 0.05)
                let face = matte(Paint.sign(to.name, RunnerRoute.number(left) + " ק״מ"))
                face.lightingModel = .constant
                let edge = matte(ui(0x17130E))
                board.materials = [face, edge, edge, edge, edge, edge]
                let plate = SCNNode(geometry: board)
                plate.position = v3(0, 3.6, 0)
                sign.addChildNode(plate)
            }
        }
        for (mark, sign) in signs.enumerated() {
            let place = Double(model.leg) * RunnerModel.legLength + Double(mark + 1) * every
            let ahead = place - model.distance
            sign.isHidden = ahead < -6 || ahead > 150
            sign.position = v3(4.2, 0.2, -ahead)
        }
    }

    private func items(_ model: RunnerModel, time: Double) {
        var alive = Set<Int>()
        for item in model.items {
            let solid = item.kind == .barrel || item.kind == .cart
            guard !item.taken || solid else { continue }
            let ahead = item.z - model.distance
            guard ahead < 150 else { continue }
            alive.insert(item.id)
            let node: SCNNode
            if let known = things[item.id] {
                node = known
            } else {
                node = thing(item.kind)
                things[item.id] = node
                scene.rootNode.addChildNode(node)
            }
            let x = Double(item.lane - 1) * Self.lane
            switch item.kind {
            case .coin:
                node.position = v3(x, 0.95 + item.lift * 1.25, -ahead)
                node.eulerAngles = v3(0, time * 4 + item.z * 0.6, 0)
            case .magnet, .boots, .scroll:
                node.position = v3(x, 1.35 + sin(time * 3 + item.z) * 0.12, -ahead)
                node.childNode(withName: "ring", recursively: false)?.eulerAngles = v3(.pi / 2, 0, time * 2)
            default:
                node.position = v3(x, 0, -ahead)
                if item.taken, solid {
                    // Smashed through with the winged boots: it tumbles away.
                    node.opacity = 0.35
                    node.eulerAngles = v3(time * 6, 0, time * 4)
                    node.position.y = 0.8
                }
            }
        }
        for (id, node) in things where !alive.contains(id) {
            node.removeFromParentNode()
            things[id] = nil
        }
    }

    /// A puff of gold where a coin was taken.
    func sparkle(lane: Double, height: Double) {
        let burst = SCNParticleSystem()
        burst.particleImage = spark
        burst.loops = false
        burst.emissionDuration = 0.05
        burst.birthRate = 160
        burst.particleLifeSpan = 0.28
        burst.particleSize = 0.06
        burst.particleSizeVariation = 0.03
        burst.particleColor = ui(0xFFE08A)
        burst.particleVelocity = 2.6
        burst.particleVelocityVariation = 2
        burst.spreadingAngle = 180
        burst.acceleration = v3(0, -4, 10)
        burst.blendMode = .additive
        burst.isLightingEnabled = false
        scene.addParticleSystem(burst, transform: SCNMatrix4MakeTranslation(Float(lane * Self.lane), Float(1.0 + height * 1.3), -0.3))
    }

    private func courier(_ model: RunnerModel, time: Double) {
        let grounded = model.height <= 0.05
        let sliding = model.slide > 0 && grounded
        let step = time * (9 + model.speed * 0.35)
        let moving = model.running || (model.distance > 0 && !model.crashed)
        let swing = moving ? sin(step) : 0
        let lean = (Double(model.lane - 1) - model.x)

        hero.position = v3(model.x * Self.lane, model.height * 1.35, 0)
        hero.eulerAngles = v3(0, -lean * 0.35, -lean * 0.3)

        if rig != nil {
            let air = !grounded && clips["Jump"] != nil
            let state = model.crashed ? "Death" : (sliding ? "Roll" : (air ? "Jump" : (moving ? "Run" : "Idle")))
            if state != pose {
                clips[pose]?.stop(withBlendOutDuration: 0.12)
                pose = state
                clips[state]?.play()
            }
            clips["Run"]?.speed = sprint ? CGFloat(0.82 + model.speed * 0.014) : (grounded ? CGFloat(0.85 + model.speed * 0.025) : 0.4)
            dust.birthRate = moving && grounded ? (sliding ? 60 : 12) : 0
            return
        }
        var pitch = -0.2, lift = 0.0
        var leg = (swing * 1.0, -swing * 1.0), arm = (-swing * 1.1, swing * 1.1)
        if model.crashed {
            let since = min(1, time - model.crashedAt.timeIntervalSinceReferenceDate)
            pitch = 1.4 * since
            lift = 0.25 * since
            leg = (0.5, -0.3)
            arm = (-2.4, -2.0)
        } else if sliding {
            pitch = 1.22
            lift = 0.3
            leg = (0.25, -0.15)
            arm = (0.5, 0.3)
        } else if !grounded {
            pitch = -0.08
            leg = (1.1, -0.55)
            arm = (-2.5, -2.2)
        } else if moving {
            lift = abs(sin(step)) * 0.09
        } else {
            pitch = 0
        }
        body.eulerAngles = v3(pitch, 0, 0)
        body.position = v3(0, lift, sliding ? 0.5 : 0)
        legs[0].eulerAngles = v3(leg.0, 0, 0)
        legs[1].eulerAngles = v3(leg.1, 0, 0)
        arms[0].eulerAngles = v3(arm.0, 0, 0.12)
        arms[1].eulerAngles = v3(arm.1, 0, -0.12)
        scarf.eulerAngles = v3(sin(time * 13) * 0.25 - 0.1, sin(time * 9) * 0.35, 0)
        dust.birthRate = moving && grounded ? (sliding ? 90 : 26) : 0
    }
}

/// The view the world is shown in. Touches pass through to the game above it.
struct RunnerStage: UIViewRepresentable {
    let world: RunnerWorld

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView(frame: .zero)
        view.scene = world.scene
        view.pointOfView = world.camera
        view.delegate = world
        view.antialiasingMode = .multisampling2X
        view.preferredFramesPerSecond = 60
        view.rendersContinuously = true
        view.isPlaying = true
        view.isUserInteractionEnabled = false
        view.backgroundColor = .black
        return view
    }

    func updateUIView(_ view: SCNView, context: Context) {}
}
