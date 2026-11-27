// ChandraApp.swift — visionOS 2+, SwiftUI + RealityKit
// Visual prototype of the Chandra technical spec (draft 0.7). No operations are implemented:
// controls on the drafting tables are laid out for feedback only.
// Coordinates: origin = user's feet, user faces NORTH (-Z). East = +X, South = +Z.

import SwiftUI
import RealityKit

// MARK: - App (opens straight into the room)

@main
struct ChandraApp: App {
    @State private var style: ImmersionStyle = .full
    var body: some SwiftUI.Scene {
        WindowGroup(id: "launcher") { Text("Chandra") }.defaultLaunchBehavior(.suppressed)
        ImmersiveSpace(id: "room") { RoomView() }
            .immersionStyle(selection: $style, in: .full)
            .defaultLaunchBehavior(.presented)
    }
}

// MARK: - Application settings (spec 5.1): every number here is a tunable default

enum Settings {
    static let slotsVisible = 7                    // edge slots + interior slots
    static let chainLength = 7                     // cells shown in a chain
    static let prominentArmAngle: Float = 60 * .pi / 180
    static let armLength: Float = 0.8
    static let rimRadius: Float = 0.55
    static let slotStep: Float = 0.34              // radians between slots
    static let drumHeight: Float = 0.34
    static let hubY: Float = -0.3
    static let hangDrop: Float = 0.31              // drum hangs below the arm end (gravity)
    static let cubeSide: Float = 0.1
    static let cellSpacing: Float = 0.16
    static let frontDepthLimit: Float = 0.15       // Corkboard front context limit
    static let tableDistance: Float = 1.3
    static let ptsPerMeter: Float = 1360           // attachment size calibration; tune on device
    static let identityPalette: [UIColor] = [      // avoids green, blue, yellow, red
        UIColor(red: 1.0, green: 0.55, blue: 0.1, alpha: 1), UIColor(red: 0.85, green: 0.25, blue: 0.75, alpha: 1),
        UIColor(red: 0.55, green: 0.4, blue: 0.95, alpha: 1), UIColor(red: 0.6, green: 0.4, blue: 0.2, alpha: 1),
        UIColor(red: 1.0, green: 0.6, blue: 0.7, alpha: 1), UIColor(red: 0.9, green: 0.9, blue: 0.9, alpha: 1)]
}

let greenUI = UIColor(red: 0.15, green: 0.65, blue: 0.3, alpha: 1)
let blueUI = UIColor(red: 0.2, green: 0.4, blue: 0.95, alpha: 1)
let redUI = UIColor(red: 0.9, green: 0.15, blue: 0.15, alpha: 1)
let yellowUI = UIColor(red: 1.0, green: 0.85, blue: 0.1, alpha: 1)

// MARK: - Sample data

struct Rank { var cells: [Int]; var cyclic = false }                 // full sequence, position 1 = head
struct ChainSpec { var rank: Rank; var start = 1 }                   // visible segment of a rank
struct BranchSpec { var dim: String; var left: Int; var right: Int; var chains: [ChainSpec] }
struct ChandelierSpec { var branches: [BranchSpec]; var prominent: Int }

extension ChainSpec {
    var rankLength: Int { rank.cells.count }
    var lastPos: Int { min(start + Settings.chainLength - 1, rankLength) }
    var visible: [(pos: Int, id: Int)] { (start...lastPos).map { ($0, rank.cells[$0 - 1]) } }
    var wholeRank: Bool { start == 1 && rankLength <= Settings.chainLength }
    var continues: Bool { lastPos < rankLength }                     // octahedron
    var wraps: Bool { rank.cyclic && !continues }                    // tetrahedron
    var number: String? { wholeRank ? nil : "\(start)/\(rankLength)" }
}

struct World {
    var green: ChandelierSpec, blue: ChandelierSpec
    var greenCursor = 125, blueCursor = 423
    var clones: Set<Int> = [153, 426, 248]                           // cells after the head of a d.clone rank
    var marks: Set<Int> = [130, 467]

    var allChains: [ChainSpec] { (green.branches + blue.branches).flatMap(\.chains) }

    /// Cells that appear in two or more visible chains get a pyramid; the palette index is their identity color.
    var identity: [Int: Int] {
        var count: [Int: Int] = [:], order: [Int] = []
        for c in allChains { for v in c.visible { count[v.id, default: 0] += 1; if count[v.id] == 2 { order.append(v.id) } } }
        return Dictionary(uniqueKeysWithValues: order.enumerated().map { ($0.element, $0.offset) })
    }
    func stateColors(_ id: Int) -> [UIColor] {
        var c: [UIColor] = []
        if id == greenCursor { c.append(greenUI) }
        if id == blueCursor { c.append(blueUI) }
        if clones.contains(id) { c.append(yellowUI) }
        if marks.contains(id) { c.append(redUI) }
        return c
    }
    func desc(_ id: Int) -> String {
        let named: [Int: String] = [125: "Spatial memory aids recall", 423: "Intro to zzstructure (video)", 301: "Same idea in several ranks",
                                    153: "Original note", 205: "Shared definition", 130: "Marked for review"]
        return named[id] ?? "Idea \(id)"
    }
    func selected(_ spec: ChandelierSpec, cursor: Int) -> (BranchSpec, ChainSpec)? {
        let b = spec.branches[spec.prominent]
        return b.chains.first { $0.visible.contains { $0.id == cursor } }.map { (b, $0) }
    }
}

func R(_ base: Int, _ len: Int, cyclic: Bool = false, share: [Int: Int] = [:]) -> Rank {
    Rank(cells: (1...len).map { share[$0] ?? base + $0 }, cyclic: cyclic)
}

func sampleWorld() -> World {
    let green = ChandelierSpec(branches: [
        BranchSpec(dim: "d.1", left: 12, right: 3, chains: [
            ChainSpec(rank: R(100, 4)), ChainSpec(rank: R(110, 7, share: [3: 301])),
            ChainSpec(rank: R(120, 15, share: [6: 205, 8: 301]), start: 4),
            ChainSpec(rank: R(140, 1)), ChainSpec(rank: R(150, 6, cyclic: true))]),
        BranchSpec(dim: "d.2", left: 0, right: 8, chains: [
            ChainSpec(rank: R(200, 2)), ChainSpec(rank: R(210, 9, cyclic: true), start: 3),
            ChainSpec(rank: R(220, 20, cyclic: true)), ChainSpec(rank: R(230, 3, share: [2: 205, 3: 125])),
            ChainSpec(rank: R(240, 12), start: 6)]),
        BranchSpec(dim: "d.3", left: 5, right: 0, chains: [
            ChainSpec(rank: R(300, 6)), ChainSpec(rank: R(310, 1)), ChainSpec(rank: R(320, 25), start: 10),
            ChainSpec(rank: R(330, 4, cyclic: true)), ChainSpec(rank: R(340, 8))])], prominent: 0)
    let blue = ChandelierSpec(branches: [
        BranchSpec(dim: "d.1", left: 0, right: 25, chains: [
            ChainSpec(rank: R(400, 9), start: 2), ChainSpec(rank: R(410, 2, share: [1: 301])),
            ChainSpec(rank: R(420, 7)), ChainSpec(rank: R(430, 5, share: [2: 125])),
            ChainSpec(rank: R(440, 31), start: 25)]),
        BranchSpec(dim: "d.2", left: 3, right: 3, chains: [
            ChainSpec(rank: R(500, 5)), ChainSpec(rank: R(510, 14, cyclic: true), start: 8),
            ChainSpec(rank: R(520, 2, share: [1: 153])), ChainSpec(rank: R(530, 7)), ChainSpec(rank: R(540, 1))]),
        BranchSpec(dim: "d.3", left: 40, right: 0, chains: [
            ChainSpec(rank: R(600, 3)), ChainSpec(rank: R(610, 9, share: [4: 423])),
            ChainSpec(rank: R(620, 7, cyclic: true)), ChainSpec(rank: R(630, 1)), ChainSpec(rank: R(640, 18))])], prominent: 2)
    return World(green: green, blue: blue)
}

// MARK: - Mesh, material and text helpers

func rot(_ a: Float, _ ax: SIMD3<Float>) -> simd_quatf { simd_quatf(angle: a, axis: ax) }
func yawToward(_ from: SIMD3<Float>, _ to: SIMD3<Float>) -> simd_quatf { rot(atan2(to.x - from.x, to.z - from.z), [0, 1, 0]) }

func mat(_ c: UIColor, glow: Float = 0, rough: Float = 0.5) -> PhysicallyBasedMaterial {
    var m = PhysicallyBasedMaterial()
    m.baseColor = .init(tint: c)
    m.roughness = .init(floatLiteral: rough)
    if glow > 0 { m.emissiveColor = .init(color: c); m.emissiveIntensity = glow }
    return m
}

func box(_ size: SIMD3<Float>, _ c: UIColor, at p: SIMD3<Float> = .zero, r: Float = 0) -> ModelEntity {
    let e = ModelEntity(mesh: .generateBox(size: size, cornerRadius: r), materials: [mat(c, rough: 0.8)])
    e.position = p; return e
}

func label(_ s: String, size: Float = 0.07, color: UIColor = .white) -> Entity {
    let m = MeshResource.generateText(s, extrusionDepth: 0.004, font: .systemFont(ofSize: CGFloat(size)),
                                      containerFrame: .zero, alignment: .center, lineBreakMode: .byClipping)
    let t = ModelEntity(mesh: m, materials: [UnlitMaterial(color: color)])
    t.position = [-m.bounds.center.x, -m.bounds.center.y, 0]
    let c = Entity(); c.addChild(t); return c
}

func flatMesh(_ v: [SIMD3<Float>], _ faces: [[Int]]) -> MeshResource {
    let center = v.reduce(.zero, +) / Float(v.count)
    var pos: [SIMD3<Float>] = [], nrm: [SIMD3<Float>] = [], idx: [UInt32] = []
    for f in faces {
        for k in 1..<(f.count - 1) {
            let a = v[f[0]]; var b = v[f[k]]; var c = v[f[k + 1]]
            var n = simd_cross(b - a, c - a)
            if simd_dot(n, (a + b + c) / 3 - center) < 0 { swap(&b, &c); n = -n }
            n = simd_normalize(n)
            let base = UInt32(pos.count)
            idx += [base, base + 1, base + 2]; pos += [a, b, c]; nrm += [n, n, n]
        }
    }
    var md = MeshDescriptor(name: "shape")
    md.positions = MeshBuffer(pos); md.normals = MeshBuffer(nrm); md.primitives = .triangles(idx)
    return try! MeshResource.generate(from: [md])
}

enum Shapes {
    static func tetra() -> MeshResource {
        let v = ([[1, 1, 1], [1, -1, -1], [-1, 1, -1], [-1, -1, 1]] as [SIMD3<Float>]).map { simd_normalize($0) * 0.5 }
        return flatMesh(v, [[0, 1, 2], [0, 1, 3], [0, 2, 3], [1, 2, 3]])
    }
    static func octa() -> MeshResource {
        let v: [SIMD3<Float>] = [[0.5, 0, 0], [-0.5, 0, 0], [0, 0.5, 0], [0, -0.5, 0], [0, 0, 0.5], [0, 0, -0.5]]
        return flatMesh(v, [[0, 2, 4], [0, 2, 5], [0, 3, 4], [0, 3, 5], [1, 2, 4], [1, 2, 5], [1, 3, 4], [1, 3, 5]])
    }
    static func pyramid() -> MeshResource {   // unit square base at y = 0, low apex
        let v: [SIMD3<Float>] = [[-0.5, 0, -0.5], [0.5, 0, -0.5], [0.5, 0, 0.5], [-0.5, 0, 0.5], [0, 0.4, 0]]
        return flatMesh(v, [[0, 1, 2, 3], [0, 1, 4], [1, 2, 4], [2, 3, 4], [3, 0, 4]])
    }
}

/// A cube divided into equal slabs, one per active color (cursors, clone, mark). Neutral gray when none.
func cellBody(_ states: [UIColor], side: Float) -> Entity {
    let e = Entity()
    let cols = states.isEmpty ? [UIColor(white: 0.88, alpha: 1)] : states
    let w = side / Float(cols.count)
    for (i, c) in cols.enumerated() {
        let slab = ModelEntity(mesh: .generateBox(size: [w, side, side]),
                               materials: [mat(c, glow: states.isEmpty ? 0 : 0.4, rough: 0.3)])
        slab.position.x = -side / 2 + w * (Float(i) + 0.5)
        e.addChild(slab)
    }
    return e
}

/// Frame with a dashed border: the non-color cue for clones (spec 14.1).
func dashedFrame(_ s: SIMD3<Float>, color: UIColor, t: Float = 0.006) -> Entity {
    let e = Entity(), m = mat(color, glow: 0.8), h = s / 2
    for axis in 0..<3 {
        let o1 = (axis + 1) % 3, o2 = (axis + 2) % 3
        for sa: Float in [-1, 1] { for sb: Float in [-1, 1] { for k in 0..<3 {
            var size = SIMD3<Float>(repeating: t); size[axis] = s[axis] / 5
            var p = SIMD3<Float>(0, 0, 0); p[axis] = (Float(k) - 1) * s[axis] * 0.35; p[o1] = sa * h[o1]; p[o2] = sb * h[o2]
            let d = ModelEntity(mesh: .generateBox(size: size), materials: [m]); d.position = p; e.addChild(d)
        } } }
    }
    return e
}

func pyramidCap(_ idx: Int, side: Float) -> ModelEntity {
    let p = ModelEntity(mesh: Shapes.pyramid(), materials: [mat(Settings.identityPalette[idx % Settings.identityPalette.count], glow: 0.4, rough: 0.3)])
    p.scale = SIMD3(repeating: side); p.position.y = side / 2
    return p
}

func cellEntity(_ id: Int, _ w: World, side: Float = Settings.cubeSide) -> Entity {
    let e = Entity()
    e.addChild(cellBody(w.stateColors(id), side: side))
    if w.clones.contains(id) { e.addChild(dashedFrame(SIMD3(repeating: side * 1.3), color: yellowUI)) }
    if let k = w.identity[id] { e.addChild(pyramidCap(k, side: side)) }
    return e
}

func marker(_ mesh: MeshResource) -> ModelEntity {
    let m = ModelEntity(mesh: mesh, materials: [mat(UIColor(white: 0.75, alpha: 1), rough: 0.3)])
    m.scale = SIMD3(repeating: 0.09); return m
}

func place(_ e: ViewAttachmentEntity, pts: Float, meters: Float) {
    e.scale = SIMD3(repeating: meters / (pts / Settings.ptsPerMeter))
}

// MARK: - Chandeliers (spec 6)

func buildChandelier(_ spec: ChandelierSpec, _ w: World, color: UIColor, name: String, pos: SIMD3<Float>) -> Entity {
    let root = Entity(); root.name = name; root.position = pos
    let m = mat(color, rough: 0.35)
    func cyl(_ h: Float, _ r: Float, _ y: Float, to parent: Entity) {
        let e = ModelEntity(mesh: .generateCylinder(height: h, radius: r), materials: [m]); e.position.y = y; parent.addChild(e)
    }
    cyl(0.03, 0.14, -0.015, to: root)                                   // ceiling plate
    cyl(abs(Settings.hubY) - 0.03, 0.018, Settings.hubY / 2 - 0.015, to: root)   // downrod
    let hub = ModelEntity(mesh: .generateSphere(radius: 0.07), materials: [m]); hub.position.y = Settings.hubY; root.addChild(hub)

    // Prominent branch points at the user; the other two sit 120° either side, left-to-right by index.
    let toUser = simd_normalize(SIMD3<Float>(-pos.x, 0, -pos.z))
    let right = SIMD3<Float>(toUser.z, 0, -toUser.x)
    let dA = rot(2 * .pi / 3, [0, 1, 0]).act(toUser), dB = rot(-2 * .pi / 3, [0, 1, 0]).act(toUser)
    let (leftDir, rightDir) = simd_dot(dA, right) < simd_dot(dB, right) ? (dA, dB) : (dB, dA)
    let others = (0..<3).filter { $0 != spec.prominent }
    var dirs = [SIMD3<Float>](repeating: toUser, count: 3)
    dirs[others[0]] = leftDir; dirs[others[1]] = rightDir

    let L = Settings.armLength, a = Settings.prominentArmAngle
    let hubPos = SIMD3<Float>(0, Settings.hubY, 0)
    for (i, b) in spec.branches.enumerated() {
        let prominent = i == spec.prominent
        // Prominent arm tilts down by the arm angle; the drum hangs level from its end (gravity).
        let armVec: SIMD3<Float> = prominent ? dirs[i] * (L * cos(a)) + SIMD3(0, -L * sin(a), 0) : dirs[i] * L
        let end = hubPos + armVec
        let arm = ModelEntity(mesh: .generateCylinder(height: L, radius: 0.02), materials: [m])
        arm.orientation = simd_quatf(from: [0, 1, 0], to: simd_normalize(armVec)); arm.position = hubPos + armVec / 2
        root.addChild(arm)
        let hanger = ModelEntity(mesh: .generateCylinder(height: Settings.hangDrop - Settings.drumHeight / 2, radius: 0.012), materials: [m])
        hanger.position = end + SIMD3(0, -(Settings.hangDrop - Settings.drumHeight / 2) / 2, 0); root.addChild(hanger)
        let pivot = ModelEntity(mesh: .generateSphere(radius: 0.03), materials: [m]); pivot.position = end; root.addChild(pivot)

        let br = Entity(); br.name = "branch.\(name).\(i)"
        br.position = end + SIMD3(0, -Settings.hangDrop, 0)
        br.orientation = yawToward(pos + br.position, .zero)            // rim and text face the user
        root.addChild(br)
        buildDrum(b, letter: ["X", "Y", "Z"][i], w, color: color, material: m, into: br)
    }
    return root
}

func buildDrum(_ b: BranchSpec, letter: String, _ w: World, color: UIColor, material m: PhysicallyBasedMaterial, into br: Entity) {
    let R = Settings.rimRadius, H = Settings.drumHeight
    br.addChild(ModelEntity(mesh: .generateCylinder(height: H, radius: R), materials: [m]))
    let glow = ModelEntity(mesh: .generateCylinder(height: 0.01, radius: R - 0.05), materials: [mat(.white, glow: 2)])
    glow.position.y = -H / 2 - 0.005; br.addChild(glow)
    let l = label(letter, size: 0.17); l.position = [0, 0.07, R + 0.006]; br.addChild(l)           // axis letter
    let dim = label(b.dim, size: 0.09, color: UIColor(white: 0.95, alpha: 1)); dim.position = [0, H / 2 + 0.14, 0]; br.addChild(dim)

    let nums = [b.left] + b.chains.map { _ in 0 } + [b.right]
    for i in 0..<Settings.slotsVisible {
        let phi = Float(i - Settings.slotsVisible / 2) * Settings.slotStep
        let edge = i == 0 || i == Settings.slotsVisible - 1
        var text: String? = edge ? "+\(nums[i])" : b.chains[i - 1].number      // omitted when the chain is the whole rank
        if edge && nums[i] == 0 { text = "0" }
        guard let t = text else { continue }
        let lab = label(t, size: edge ? 0.08 : 0.065, color: edge ? UIColor(white: 0.85, alpha: 1) : .white)
        lab.position = [(R + 0.006) * sin(phi), -0.07, (R + 0.006) * cos(phi)]; lab.orientation = rot(phi, [0, 1, 0])
        br.addChild(lab)
    }
    for (ci, c) in b.chains.enumerated() {
        let phi = Float(ci + 1 - Settings.slotsVisible / 2) * Settings.slotStep
        let top = Entity(); top.position = [R * sin(phi), -H / 2, R * cos(phi)]
        func link(_ y0: Float, _ y1: Float) {
            let l = ModelEntity(mesh: .generateCylinder(height: y0 - y1, radius: 0.003), materials: [mat(.lightGray)])
            l.position.y = (y0 + y1) / 2; top.addChild(l)
        }
        var prevY: Float = 0
        for (k, v) in c.visible.enumerated() {
            let y = -0.09 - Settings.cellSpacing * Float(k)
            link(prevY, y); prevY = y
            let e = cellEntity(v.id, w); e.position.y = y; top.addChild(e)
        }
        if c.continues || c.wraps {                                                // octahedron or tetrahedron
            let y = prevY - 0.14; link(prevY, y)
            let mk = marker(c.continues ? Shapes.octa() : Shapes.tetra()); mk.position.y = y; top.addChild(mk)
        }
        br.addChild(top)
    }
}

// MARK: - Drafting tables (spec 9): slanted slab with a SwiftUI surface laid on top

func buildTable(at p: SIMD3<Float>, yaw: Float, surface: ViewAttachmentEntity?) -> Entity {
    let t = Entity(); t.position = p; t.orientation = rot(yaw, [0, 1, 0])
    for x: Float in [-0.7, 0.7] {
        let leg = ModelEntity(mesh: .generateCylinder(height: 0.9, radius: 0.03), materials: [mat(.darkGray)])
        leg.position = [x, 0.45, 0]; t.addChild(leg)
    }
    let top = box([1.7, 0.04, 1.1], UIColor(red: 0.45, green: 0.3, blue: 0.18, alpha: 1), at: [0, 1.0, 0])
    top.orientation = rot(.pi / 4, [1, 0, 0])
    if let s = surface {
        place(s, pts: 1700, meters: 1.7)
        s.position = [0, 0.025, 0]; s.orientation = rot(-.pi / 2, [1, 0, 0]); top.addChild(s)
    }
    t.addChild(top); return t
}

// MARK: - Corkboard (spec 11.1)

enum CardState { case neutral, clone, mark, green, blue }

func buildCorkboard(_ w: World) -> Entity {
    let board = box([1.8, 1.2, 0.03], UIColor(red: 0.72, green: 0.52, blue: 0.3, alpha: 1))
    board.addChild(box([1.86, 1.26, 0.02], UIColor(red: 0.35, green: 0.22, blue: 0.12, alpha: 1), at: [0, 0, -0.012]))
    // x, y, depth from the surface (clamped to the front depth limit), tilt, text, state
    let cards: [(Float, Float, Float, Float, String, CardState)] = [
        (-0.60, 0.30, 0.02, 0.06, "Spatial memory aids recall", .green), (-0.30, 0.34, 0.03, -0.08, "Shared definition", .neutral),
        (0.05, 0.30, 0.02, 0.04, "Orphan idea", .neutral), (0.45, 0.28, 0.02, -0.05, "Intro to zzstructure (video)", .blue),
        (-0.55, -0.05, 0.02, -0.04, "Original note", .neutral), (-0.50, -0.02, 0.07, 0.09, "Clone of original", .clone),
        (0.10, -0.10, 0.02, 0.03, "Question to revisit", .neutral), (0.14, -0.07, 0.06, -0.07, "Marked for review", .mark),
        (0.18, -0.12, 0.11, 0.10, "Idea 17", .neutral), (0.60, -0.15, 0.30, -0.06, "Beyond the limit (clamped)", .neutral),
        (-0.15, -0.42, 0.02, 0.02, "Orphan idea", .neutral), (0.55, -0.45, 0.04, -0.03, "Idea 42", .clone)]
    for (x, y, d, tilt, text, st) in cards {
        let c = Entity(); c.position = [x, y, 0.016 + min(d, Settings.frontDepthLimit)]; c.orientation = rot(tilt, [0, 0, 1])
        c.addChild(box([0.16, 0.11, 0.004], .white))
        let strip: UIColor? = [CardState.green: greenUI, .blue: blueUI, .mark: redUI][st]
        if let s = strip { c.addChild(box([0.16, 0.014, 0.006], s, at: [0, 0.048, 0.001])) }
        if st == .clone { c.addChild(dashedFrame([0.17, 0.12, 0.008], color: yellowUI)) }
        let m = MeshResource.generateText(text, extrusionDepth: 0.001, font: .systemFont(ofSize: 0.016),
                                          containerFrame: CGRect(x: -0.07, y: -0.04, width: 0.14, height: 0.08),
                                          alignment: .center, lineBreakMode: .byWordWrapping)
        let t = ModelEntity(mesh: m, materials: [UnlitMaterial(color: .black)]); t.position.z = 0.003; c.addChild(t)
        board.addChild(c)
    }
    return board
}

// MARK: - View Navigator graphs (spec 10)

func buildGraph(view: String, cursor: UIColor, dims: [String]) -> Entity {
    let g = Entity(), pivot = Entity(), content = Entity()
    pivot.orientation = rot(-0.55, [0, 1, 0]) * rot(0.2, [1, 0, 0])
    var pts = Set<[Int]>()
    for y in -3...3 { pts.insert([0, y, 0]) }                                             // chosen rank
    let rows: [Int: [Int]] = [0: [-3, -2, -1, 1, 2, 3], -1: [-2, -1, 1], 2: [1, 2], -3: [-1, 1], 3: [-1, -2]]
    for (y, xs) in rows { for x in xs { pts.insert([x, y, 0]) } }                         // related ranks
    for z in 1...3 { pts.insert([0, 0, z]) }; for z in 1...2 { pts.insert([2, 0, z]) }; pts.insert([0, 2, 1])   // protrudes in Z
    let sp: Float = 0.1
    for p in pts {
        var q = p; if view == "H" { q = [p[1], p[0], p[2]] }                              // H view swaps the two plane axes
        let col: UIColor? = p == [0, 0, 0] ? cursor : p == [0, 2, 0] ? yellowUI : p == [1, 0, 0] ? redUI : nil
        let cube = cellBody(col.map { [$0] } ?? [], side: 0.075)
        cube.position = SIMD3(Float(q[0]), Float(q[1]), Float(q[2])) * sp
        content.addChild(cube)
    }
    let axes: [(String, SIMD3<Float>)] = [("X " + dims[0], [1, 0, 0]), ("Y " + dims[1], [0, 1, 0]), ("Z " + dims[2], [0, 0, 1])]
    for (name, d) in axes {
        let ax = ModelEntity(mesh: .generateCylinder(height: 0.8, radius: 0.002), materials: [mat(.lightGray, glow: 0.5)])
        ax.orientation = simd_quatf(from: [0, 1, 0], to: d)
        content.addChild(ax)
        let t = label(name, size: 0.045); t.position = d * 0.46; content.addChild(t)
    }
    pivot.addChild(content); g.addChild(pivot)
    let title = label("\(view) view", size: 0.07); title.position = [0, 0.5, 0]; g.addChild(title)
    return g
}

// MARK: - Legend (shape and color meanings)

func buildLegend(_ w: World) -> Entity {
    let e = Entity()
    func item(_ i: Int, _ text: String, _ make: (Entity) -> Void) {
        let s = Entity(); s.position = [(Float(i) - 4.5) * 0.34, 0, 0]; make(s)
        let l = label(text, size: 0.04); l.position = [0, -0.11, 0]; s.addChild(l); e.addChild(s)
    }
    let side: Float = 0.1
    item(0, "Cell") { $0.addChild(cellBody([], side: side)) }
    item(1, "Green cursor") { $0.addChild(cellBody([greenUI], side: side)) }
    item(2, "Blue cursor") { $0.addChild(cellBody([blueUI], side: side)) }
    item(3, "Both cursors") { $0.addChild(cellBody([greenUI, blueUI], side: side)) }
    item(4, "Clone") { $0.addChild(cellBody([yellowUI], side: side)); $0.addChild(dashedFrame(SIMD3(repeating: side * 1.3), color: yellowUI)) }
    item(5, "Clone, both cursors") { $0.addChild(cellBody([greenUI, blueUI, yellowUI], side: side)); $0.addChild(dashedFrame(SIMD3(repeating: side * 1.3), color: yellowUI)) }
    item(6, "Marked") { $0.addChild(cellBody([redUI], side: side)) }
    item(7, "Same cell elsewhere") { $0.addChild(cellBody([], side: side)); $0.addChild(pyramidCap(0, side: side)) }
    item(8, "Rank continues") { $0.addChild(marker(Shapes.octa())) }
    item(9, "Cycle wraps") { $0.addChild(marker(Shapes.tetra())) }
    return e
}

// MARK: - Room

func buildRoom(_ w: World, _ att: RealityViewAttachments) -> Entity {
    let root = Entity()
    let H: Float = 4
    root.addChild(box([8, 0.05, 8], UIColor(red: 0.35, green: 0.25, blue: 0.18, alpha: 1), at: [0, -0.025, 0]))
    root.addChild(box([8, 0.05, 8], UIColor(white: 0.9, alpha: 1), at: [0, 2.825, 0]))
    let wall = UIColor(red: 0.82, green: 0.8, blue: 0.75, alpha: 1)
    root.addChild(box([8, 2.8, 0.05], wall, at: [0, 1.4, -H])); root.addChild(box([8, 2.8, 0.05], wall, at: [0, 1.4, H]))
    root.addChild(box([0.05, 2.8, 8], wall, at: [-H, 1.4, 0])); root.addChild(box([0.05, 2.8, 8], wall, at: [H, 1.4, 0]))
    for p: SIMD3<Float> in [[0, 2.5, -1], [0, 2.5, 2], [-2.4, 2.2, -2.4], [2.4, 2.2, -2.4], [-2, 2.2, 2], [2, 2.2, 2]] {
        let l = Entity(); l.position = p
        l.components.set(PointLightComponent(color: .white, intensity: 25000, attenuationRadius: 12)); root.addChild(l)
    }
    func title(_ s: String, _ p: SIMD3<Float>, yaw: Float) {
        let t = label(s, size: 0.14, color: UIColor(white: 0.25, alpha: 1)); t.position = p; t.orientation = rot(yaw, [0, 1, 0]); root.addChild(t)
    }
    title("Chandeliers", [0, 2.68, -3.94], yaw: 0);
    title("Corkboard", [-3.94, 2.68, 0], yaw: .pi / 2)  //changed Z from 1.5 to 0
    title("Media Stage", [3.94, 2.68, 0], yaw: -.pi / 2);
    title("View Navigator", [0, 2.68, 3.94], yaw: .pi)

    // Chandeliers function: green NW, blue NE, list screen and legend on the north wall
    root.addChild(buildChandelier(w.green, w, color: greenUI, name: "green", pos: [-2.4, 2.8, -2.4]))
    root.addChild(buildChandelier(w.blue, w, color: blueUI, name: "blue", pos: [2.4, 2.8, -2.4]))
    if let e = att.entity(for: "list") { place(e, pts: 1280, meters: 1.9); e.position = [0, 1.75, -3.94]; root.addChild(e) }
    let legend = buildLegend(w); legend.position = [0, 2.38, -3.94]; root.addChild(legend)

    // Corkboard function (west wall, (Z=1.5 to move it toward the south end))
    let board = buildCorkboard(w); board.position = [-3.95, 1.5, 0]; board.orientation = rot(.pi / 2, [0, 1, 0]); root.addChild(board)

    // Media Stage function (east wall)
    let screen = box([2.0, 1.15, 0.05], .black, at: [3.95, 1.5, 0]); screen.orientation = rot(-.pi / 2, [0, 1, 0])
    if let e = att.entity(for: "stage") { place(e, pts: 1280, meters: 2.0); e.position = [0, 0, 0.03]; screen.addChild(e) }
    root.addChild(screen)

    // View Navigator function (south wall): graph A follows green (left), graph B follows blue (right) when facing south
    for (x, view, c, name) in [(Float(0.9), "I", greenUI, "graphA"), (-0.9, "H", blueUI, "graphB")] {
        let g = buildGraph(view: view, cursor: c, dims: ["d.1", "d.2", "d.3"])
        g.name = name; g.position = [x, 1.4, 3.0]; g.orientation = rot(.pi, [0, 1, 0]); root.addChild(g)
    }

    // One drafting table per wall, named for its function - 2nd row is corkboard table - it had Z=1.5
    let d = Settings.tableDistance
    root.addChild(buildTable(at: [0, 0, -d], yaw: 0, surface: att.entity(for: "tableN")))
    root.addChild(buildTable(at: [-d, 0, 0], yaw: .pi / 2, surface: att.entity(for: "tableW")))
    root.addChild(buildTable(at: [d, 0, 0], yaw: -.pi / 2, surface: att.entity(for: "tableE")))
    root.addChild(buildTable(at: [0, 0, d], yaw: .pi, surface: att.entity(for: "tableS")))
    return root
}

struct RoomView: View {
    let world = sampleWorld()
    var body: some View {
        RealityView { content, att in
            content.add(buildRoom(world, att))
        } attachments: {
            Attachment(id: "list") { ListScreen(world: world) }
            Attachment(id: "stage") { StageScreen() }
            Attachment(id: "tableN") { ChandelierTable(world: world) }
            Attachment(id: "tableW") { CorkboardTable() }
            Attachment(id: "tableE") { StageTable() }
            Attachment(id: "tableS") { NavigatorTable() }
        }
    }
}

// MARK: - SwiftUI: shared pieces

let greenC = Color(uiColor: greenUI), blueC = Color(uiColor: blueUI)

func ctl(_ title: String, _ icon: String, tint: Color? = nil) -> some View {
    Button {} label: { Label(title, systemImage: icon).font(.system(size: 24)).padding(.horizontal, 12).padding(.vertical, 8) }
        .buttonStyle(.bordered).tint(tint)
}
func iconCtl(_ icon: String, tint: Color? = nil) -> some View {
    Button {} label: { Image(systemName: icon).font(.system(size: 26)).frame(width: 44, height: 36) }.buttonStyle(.bordered).tint(tint)
}
func group(_ title: String, @ViewBuilder _ content: () -> some View) -> some View {
    VStack(alignment: .leading, spacing: 6) { Text(title).font(.system(size: 20)).foregroundStyle(.secondary); content() }
}

struct TrayView: View {
    let cards: [(String, String)]
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("Tray", systemImage: "tray.fill").font(.system(size: 34, weight: .semibold))
            ForEach(Array(cards.enumerated()), id: \.offset) { _, c in
                VStack(alignment: .leading, spacing: 2) {
                    Text(c.0).font(.system(size: 26)); Text(c.1).font(.system(size: 20)).foregroundStyle(.secondary)
                }
                .padding(14).frame(maxWidth: .infinity, alignment: .leading)
                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 14))
            }
            Spacer()
            ctl("Send to another table", "paperplane")
        }
        .padding(20).frame(width: 360).frame(maxHeight: .infinity, alignment: .top)
        .background(Color.black.opacity(0.25), in: RoundedRectangle(cornerRadius: 20))
    }
}

/// Common frame of every drafting table: title, New Cell and Configure on top, function controls, tray at the right.
struct TableSurface<Content: View>: View {
    let title: String
    let tray: [(String, String)]
    @ViewBuilder let content: Content
    var body: some View {
        HStack(alignment: .top, spacing: 24) {
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 14) {
                    Text(title).font(.system(size: 44, weight: .bold)); Spacer()
                    ctl("New Cell", "plus.square"); ctl("Configure", "slider.horizontal.3")
                }
                content
            }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            TrayView(cards: tray)
        }
        .padding(28).frame(width: 1700, height: 1100).background(.regularMaterial, in: RoundedRectangle(cornerRadius: 28))
    }
}

struct RadialMock: View {
    let caption: String
    var body: some View {
        VStack(spacing: 4) {
            ZStack {
                Circle().strokeBorder(.secondary, lineWidth: 3).frame(width: 250, height: 250)
                Circle().fill(.thinMaterial).frame(width: 80, height: 80)
                ForEach(0..<6, id: \.self) { i in
                    let deg = Double(i < 3 ? [150, 180, 210][i] : [30, 0, -30][i - 3])
                    Text(["X", "Y", "Z", "X", "Y", "Z"][i]).font(.system(size: 26, weight: .bold)).frame(width: 52, height: 52)
                        .background((i < 3 ? greenC : blueC).opacity(0.75), in: Circle())
                        .offset(x: CGFloat(cos(deg * .pi / 180)) * 100, y: CGFloat(-sin(deg * .pi / 180)) * 100)
                }
            }.frame(width: 290, height: 270)
            Text(caption).font(.system(size: 20)).foregroundStyle(.secondary)
        }
    }
}

struct DocCard: View {
    let heading: String, tint: Color, title: String, fields: [(String, String)]
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(heading).font(.system(size: 20)).foregroundStyle(tint)
            Text(title).font(.system(size: 30, weight: .bold))
            Divider()
            ForEach(Array(fields.enumerated()), id: \.offset) { _, f in
                HStack(alignment: .top) { Text(f.0).foregroundStyle(.secondary).frame(width: 130, alignment: .leading); Text(f.1) }
                    .font(.system(size: 21))
            }
            Spacer()
        }
        .padding(18).frame(maxWidth: .infinity, minHeight: 330, alignment: .topLeading)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(tint, lineWidth: 4))
    }
}

struct ControlSet: View {
    let name: String, tint: Color
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(name).font(.system(size: 28, weight: .semibold)).foregroundStyle(tint)
            group("Rotate chandelier") { HStack { iconCtl("arrow.counterclockwise", tint: tint); iconCtl("arrow.clockwise", tint: tint) } }
            group("Rotate ranks") { HStack { iconCtl("chevron.left", tint: tint); iconCtl("chevron.right", tint: tint) } }
            group("Step cursor") {
                Grid(horizontalSpacing: 6, verticalSpacing: 6) {
                    GridRow { ctl("X−", "arrow.left", tint: tint); ctl("X+", "arrow.right", tint: tint) }
                    GridRow { ctl("Y−", "arrow.up", tint: tint); ctl("Y+", "arrow.down", tint: tint) }
                    GridRow { ctl("Z−", "arrow.up.backward", tint: tint); ctl("Z+", "arrow.down.forward", tint: tint) }
                }
            }
            group("Chain") { HStack { iconCtl("chevron.up.2", tint: tint); iconCtl("chevron.down.2", tint: tint); iconCtl("magnifyingglass", tint: tint) } }
            group("Cell") { HStack { iconCtl("flag", tint: tint); iconCtl("scissors", tint: tint); iconCtl("circle.hexagongrid", tint: tint); iconCtl("list.bullet", tint: tint) } }
        }
        .padding(16).frame(width: 300, alignment: .topLeading)
        .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 18))
    }
}

// MARK: - SwiftUI: wall screens

struct ListScreen: View {
    let world: World
    func column(_ spec: ChandelierSpec, cursor: Int, tint: Color, name: String) -> some View {
        let sel = world.selected(spec, cursor: cursor)
        return VStack(alignment: .leading, spacing: 8) {
            Text(name).font(.system(size: 34, weight: .bold)).foregroundStyle(tint)
            if let (b, c) = sel {
                Text("\(["X", "Y", "Z"][spec.prominent]) · \(b.dim) · rank length \(c.rankLength)").font(.system(size: 24)).foregroundStyle(.secondary)
                ForEach(c.visible, id: \.pos) { v in
                    HStack(spacing: 12) {
                        Text("\(v.pos)").font(.system(size: 28, design: .monospaced)).frame(width: 54, alignment: .trailing)
                        Text(world.desc(v.id)).font(.system(size: 28))
                        Spacer()
                    }
                    .padding(.vertical, 4).padding(.horizontal, 8)
                    .background(v.id == cursor ? tint.opacity(0.35) : Color.clear, in: RoundedRectangle(cornerRadius: 8))
                }
            }
            Spacer()
        }
        .padding(22).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
    var body: some View {
        HStack(spacing: 0) {
            column(world.green, cursor: world.greenCursor, tint: greenC, name: "Green · selected chain")
            Divider()
            column(world.blue, cursor: world.blueCursor, tint: blueC, name: "Blue · selected chain")
        }
        .frame(width: 1280, height: 720).background(.black.opacity(0.75), in: RoundedRectangle(cornerRadius: 24))
        .foregroundStyle(.white)
    }
}

struct StageScreen: View {
    var body: some View {
        ZStack {
            Color.black
            VStack(spacing: 22) {
                HStack { Text("Blue cursor cell 423").foregroundStyle(blueC); Spacer(); Text("video/mp4 · provider youtube").foregroundStyle(.secondary) }
                    .font(.system(size: 26))
                ZStack {
                    RoundedRectangle(cornerRadius: 16).fill(Color.white.opacity(0.08))
                    Image(systemName: "play.circle.fill").font(.system(size: 150))
                }.frame(height: 420)
                Text("Intro to zzstructure").font(.system(size: 42, weight: .semibold))
                ProgressView(value: 0.34).frame(width: 900)
                Text("Renders text, images, audio, video and 3D models by Mime Type").font(.system(size: 22)).foregroundStyle(.secondary)
            }.padding(40).foregroundStyle(.white)
        }.frame(width: 1280, height: 720)
    }
}

// MARK: - SwiftUI: the four drafting tables

struct ChandelierTable: View {
    let world: World
    var body: some View {
        TableSurface(title: "Chandeliers table", tray: [("Orphan idea", "text/plain"), ("Intro video", "video/mp4"), ("Model sketch", "model/gltf-binary")]) {
            VStack(spacing: 16) {
                HStack(alignment: .top, spacing: 16) {
                    ControlSet(name: "Green cursor", tint: greenC)
                    VStack(spacing: 14) {
                        HStack(alignment: .top, spacing: 14) {
                            DocCard(heading: "GREEN CURSOR CELL", tint: greenC, title: world.desc(world.greenCursor),
                                    fields: [("Mime Type", "text/plain (default)"), ("URL", "—"), ("Tags", "#memory")])
                            DocCard(heading: "BLUE CURSOR CELL", tint: blueC, title: world.desc(world.blueCursor),
                                    fields: [("Mime Type", "video/mp4"), ("URL", "youtube.com/watch?v=abc123XYZ"), ("Provider", "youtube")])
                        }
                        HStack(spacing: 8) {
                            ctl("Connect", "link"); ctl("Insert into rank", "arrow.down.to.line"); ctl("Split rank", "scissors")
                            ctl("Merge ranks", "arrow.triangle.merge"); ctl("Hang string", "paperclip")
                        }
                        HStack(spacing: 8) { ctl("Load", "square.and.arrow.down"); ctl("Save", "square.and.arrow.up") }
                    }
                    ControlSet(name: "Blue cursor", tint: blueC)
                }
                HStack { RadialMock(caption: "Green radial menu (left hand)"); Spacer(); RadialMock(caption: "Blue radial menu (right hand)") }
            }
        }
    }
}

struct CorkboardTable: View {
    var body: some View {
        TableSurface(title: "Corkboard table", tray: [("Orphan idea", "text/plain"), ("Idea 17", "text/plain")]) {
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 10) {
                    ctl("Grab and move", "hand.draw"); ctl("Bring forward", "square.3.layers.3d.top.filter"); ctl("Send back", "square.3.layers.3d.bottom.filter")
                }
                HStack(spacing: 10) { ctl("Place from tray", "tray.and.arrow.up"); ctl("Remove from board", "xmark.bin") }
                Text("Cards can be placed anywhere, in front of or behind the board. Depth beyond the front limit is clamped.")
                    .font(.system(size: 24)).foregroundStyle(.secondary)
            }
        }
    }
}

struct StageTable: View {
    var body: some View {
        TableSurface(title: "Media Stage table", tray: [("Intro video", "video/mp4"), ("Model sketch", "model/gltf-binary")]) {
            VStack(alignment: .leading, spacing: 20) {
                HStack(spacing: 10) { iconCtl("backward.end"); iconCtl("play.fill"); iconCtl("forward.end"); ctl("Captions", "captions.bubble"); ctl("Full stage", "arrow.up.left.and.arrow.down.right") }
                group("Position") { ProgressView(value: 0.34).frame(width: 700) }
                group("Volume") { ProgressView(value: 0.6).frame(width: 400) }
                Text("The stage shows the blue cursor cell, chosen by its Mime Type.").font(.system(size: 24)).foregroundStyle(.secondary)
            }
        }
    }
}

struct NavigatorTable: View {
    func panel(_ name: String, tint: Color, selected: String) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(name).font(.system(size: 30, weight: .semibold)).foregroundStyle(tint)
            group("View") {
                HStack(spacing: 0) {
                    ForEach(["I", "H"], id: \.self) { v in
                        Text(v + " view").font(.system(size: 26)).padding(.horizontal, 26).padding(.vertical, 10)
                            .background(v == selected ? tint.opacity(0.6) : Color.clear)
                    }
                }.background(.thinMaterial, in: Capsule()).clipShape(Capsule())
            }
            group("Axis bindings (synced with the chandelier drums)") {
                ForEach(Array(zip(["X", "Y", "Z"], ["d.1", "d.2", "d.3"])), id: \.0) { a, d in
                    HStack { Text("Axis \(a)").frame(width: 120, alignment: .leading); Image(systemName: "arrow.left.arrow.right"); ctl(d, "chevron.up.chevron.down") }
                        .font(.system(size: 24))
                }
            }
        }
        .padding(18).frame(maxWidth: .infinity, alignment: .topLeading)
        .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 18))
    }
    var body: some View {
        TableSurface(title: "View Navigator table", tray: [("Orphan idea", "text/plain")]) {
            HStack(alignment: .top, spacing: 18) {
                panel("Graph A · green", tint: greenC, selected: "I")
                panel("Graph B · blue", tint: blueC, selected: "H")
            }
        }
    }
}
