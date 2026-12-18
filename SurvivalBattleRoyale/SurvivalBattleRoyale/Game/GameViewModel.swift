import SwiftUI
import SceneKit
import Combine

final class GameViewModel: ObservableObject {
    let scene = SCNScene()
    @Published var health: Double = 100
    @Published var ammo = 30
    @Published var reserveAmmo = 120
    @Published var kills = 0
    @Published var aliveCount = 9
    @Published var zoneText = "100%"
    @Published var finished = false
    @Published var won = false
    var move: CGPoint = .zero { didSet { controller.move = move } }
    var look: CGPoint = .zero { didSet { controller.look(dx: look.x, dy: look.y) } }
    private lazy var controller = BattleController(scene: scene, onState: { [weak self] state in
        DispatchQueue.main.async {
            guard let self else { return }
            self.health = state.health; self.ammo = state.ammo; self.reserveAmmo = state.reserve; self.kills = state.kills; self.aliveCount = state.alive; self.zoneText = "\(Int(state.zone * 100))%"; self.finished = state.finished; self.won = state.won
        }
    })
    var rendererDelegate: SCNSceneRendererDelegate { controller }
    func start() { controller.start() }
    func stop() { controller.stop() }
    func fire() { controller.fire() }
    func reload() { controller.reload() }
    func pickup() { controller.pickup() }
    func jump() { controller.jump() }
}

struct BattleState { var health = 100.0; var ammo = 30; var reserve = 120; var kills = 0; var alive = 9; var zone = 1.0; var finished = false; var won = false }

final class BattleController: NSObject, SCNSceneRendererDelegate {
    let scene: SCNScene
    var move: CGPoint = .zero
    private let player = SCNNode()
    private let camera = SCNNode()
    private var bots: [SCNNode] = []
    private var pickups: [SCNNode] = []
    private var state = BattleState()
    private var elapsed: TimeInterval = 0
    private var lastUpdate: TimeInterval = 0
    private var yaw: Float = 0
    private var pitch: Float = -0.16
    private var zoneRadius: Float = 43
    private let zoneRing = SCNNode()
    private let onState: (BattleState) -> Void
    private var running = false
    init(scene: SCNScene, onState: @escaping (BattleState) -> Void) { self.scene = scene; self.onState = onState; super.init(); buildWorld() }
    private func material(_ color: UIColor, roughness: CGFloat = 0.9) -> SCNMaterial { let m = SCNMaterial(); m.diffuse.contents = color; m.roughness.contents = roughness; return m }
    private func buildWorld() {
        scene.background.contents = UIColor(red: 0.48, green: 0.69, blue: 0.77, alpha: 1)
        scene.lightingEnvironment.intensity = 1.0
        let ambient = SCNNode(); let al = SCNLight(); al.type = .ambient; al.intensity = 500; ambient.light = al; scene.rootNode.addChildNode(ambient)
        let sun = SCNNode(); sun.light = SCNLight(); sun.light?.type = .directional; sun.light?.intensity = 900; sun.eulerAngles = SCNVector3(-Float.pi/3, Float.pi/4, 0); scene.rootNode.addChildNode(sun)
        let ground = SCNNode(geometry: SCNPlane(width: 110, height: 110)); ground.eulerAngles.x = -.pi/2; ground.geometry?.firstMaterial = material(UIColor(red: 0.22, green: 0.34, blue: 0.22, alpha: 1)); ground.position.y = -0.12; scene.rootNode.addChildNode(ground)
        let grid = SCNNode(geometry: SCNPlane(width: 110, height: 110)); grid.eulerAngles.x = -.pi/2; grid.position.y = -0.105; let gm = SCNMaterial(); gm.diffuse.contents = UIColor(white: 1, alpha: 0.035); gm.isDoubleSided = true; grid.geometry?.firstMaterial = gm; scene.rootNode.addChildNode(grid)
        for i in 0..<34 {
            let angle = Float(i) * 2.399; let radius: Float = 9 + Float((i * 17) % 34)
            let x = cos(angle) * radius, z = sin(angle) * radius
            if i % 3 == 0 { addBuilding(at: SCNVector3(x, 0, z), size: CGFloat(2 + (i % 3))) }
            else { addTree(at: SCNVector3(x, 0, z), scale: CGFloat(0.7 + Double(i % 4) * 0.15)) }
        }
        let floorRing = SCNTorus(ringRadius: CGFloat(zoneRadius), pipeRadius: 0.12); floorRing.firstMaterial = material(.systemTeal); zoneRing.geometry = floorRing; zoneRing.position.y = 0.08; scene.rootNode.addChildNode(zoneRing)
        let playerBody = SCNCapsule(capRadius: 0.34, height: 1.55); playerBody.firstMaterial = material(UIColor(red: 0.12, green: 0.23, blue: 0.29, alpha: 1)); player.geometry = playerBody; player.position = SCNVector3(0, 0.78, 0); scene.rootNode.addChildNode(player)
        let head = SCNNode(geometry: SCNSphere(radius: 0.23)); head.geometry?.firstMaterial = material(UIColor(red: 0.78, green: 0.59, blue: 0.43, alpha: 1)); head.position.y = 0.98; player.addChildNode(head)
        let gun = SCNNode(geometry: SCNBox(width: 0.12, height: 0.12, length: 0.75, chamferRadius: 0.03)); gun.geometry?.firstMaterial = material(.darkGray); gun.position = SCNVector3(0.32, 0.32, -0.38); player.addChildNode(gun)
        camera.camera = SCNCamera(); camera.camera?.fieldOfView = 68; camera.camera?.zFar = 180; camera.position = SCNVector3(0, 3.2, 6.5); scene.rootNode.addChildNode(camera); updateCamera()
        for i in 0..<8 {
            let a = Float(i) * .pi/4 + 0.35; let r: Float = 16 + Float(i % 3) * 4
            let bot = makeBot(); bot.position = SCNVector3(cos(a)*r, 0.78, sin(a)*r); scene.rootNode.addChildNode(bot); bots.append(bot)
        }
        for i in 0..<15 {
            let a = Float(i) * 2.1; let r: Float = 5 + Float((i*7)%32)
            let node = SCNNode(geometry: SCNSphere(radius: 0.22)); node.geometry?.firstMaterial = material(i % 3 == 0 ? .systemOrange : .systemYellow); node.position = SCNVector3(cos(a)*r, 0.35, sin(a)*r); node.name = "pickup"; scene.rootNode.addChildNode(node); pickups.append(node)
        }
    }
    private func addTree(at p: SCNVector3, scale: CGFloat) {
        let trunk = SCNNode(geometry: SCNCylinder(radius: 0.16*scale, height: 1.4*scale)); trunk.geometry?.firstMaterial = material(.brown); trunk.position = SCNVector3(p.x, 0.7*Float(scale), p.z); scene.rootNode.addChildNode(trunk)
        let crown = SCNNode(geometry: SCNSphere(radius: 0.85*scale)); crown.geometry?.firstMaterial = material(UIColor(red: 0.12, green: 0.29, blue: 0.17, alpha: 1)); crown.position = SCNVector3(p.x, 1.65*Float(scale), p.z); scene.rootNode.addChildNode(crown)
    }
    private func addBuilding(at p: SCNVector3, size: CGFloat) {
        let box = SCNNode(geometry: SCNBox(width: size, height: size*0.75, length: size*0.8, chamferRadius: 0.08)); box.geometry?.firstMaterial = material(UIColor(red: 0.39, green: 0.37, blue: 0.31, alpha: 1)); box.position = SCNVector3(p.x, Float(size*0.375), p.z); scene.rootNode.addChildNode(box)
        let roof = SCNNode(geometry: SCNBox(width: size*1.08, height: 0.18, length: size*0.9, chamferRadius: 0)); roof.geometry?.firstMaterial = material(.darkGray); roof.position = SCNVector3(p.x, Float(size*0.82), p.z); scene.rootNode.addChildNode(roof)
    }
    private func makeBot() -> SCNNode {
        let n = SCNNode(geometry: SCNCapsule(capRadius: 0.32, height: 1.5)); n.geometry?.firstMaterial = material(UIColor(red: 0.48, green: 0.16, blue: 0.12, alpha: 1)); n.name = "bot"
        let h = SCNNode(geometry: SCNSphere(radius: 0.22)); h.geometry?.firstMaterial = material(.systemOrange); h.position.y = 0.95; n.addChildNode(h); return n
    }
    func start() { running = true; state = BattleState(); elapsed = 0; lastUpdate = 0; onState(state) }
    func stop() { running = false }
    func look(dx: CGFloat, dy: CGFloat) { yaw -= Float(dx) * 0.004; pitch = max(-0.65, min(0.15, pitch + Float(dy)*0.0025)); updateCamera() }
    private func updateCamera() {
        let distance: Float = 6.0
        let offset = SCNVector3(sin(yaw)*distance, 2.8 + pitch*2, cos(yaw)*distance)
        camera.position = SCNVector3(player.position.x + offset.x, player.position.y + offset.y, player.position.z + offset.z)
        camera.look(at: SCNVector3(player.position.x, player.position.y+0.65, player.position.z))
    }
    func jump() { guard running, !state.finished else { return }; let up = SCNAction.sequence([.moveBy(x: 0, y: 1.2, z: 0, duration: 0.22), .moveBy(x: 0, y: -1.2, z: 0, duration: 0.28)]); player.runAction(up) }
    func reload() { guard state.ammo < 30, state.reserve > 0 else { return }; let needed = 30-state.ammo; let amount = min(needed,state.reserve); state.ammo += amount; state.reserve -= amount; onState(state) }
    func pickup() {
        guard running, !state.finished, let item = pickups.min(by: { distance($0.position, player.position) < distance($1.position, player.position) }), distance(item.position, player.position) < 4 else { return }
        if state.reserve < 240 { state.reserve += 30 } else { state.health = min(100,state.health+20) }
        item.removeFromParentNode(); pickups.removeAll { $0 === item }; onState(state)
    }
    func fire() {
        guard running, !state.finished, state.ammo > 0 else { if state.ammo == 0 { reload() }; return }
        state.ammo -= 1
        let forward = SCNVector3(-sin(yaw), 0, -cos(yaw))
        let target = bots.enumerated().filter { !$0.element.name!.hasPrefix("dead") }.min { distance($0.element.position, SCNVector3(player.position.x+forward.x*10,0.7,player.position.z+forward.z*10)) < distance($1.element.position, SCNVector3(player.position.x+forward.x*10,0.7,player.position.z+forward.z*10)) }
        if let bot = target?.element, distance(bot.position, player.position) < 27 {
            let delta = SCNVector3(bot.position.x-player.position.x,0,bot.position.z-player.position.z)
            let dot = (delta.x*forward.x + delta.z*forward.z) / max(0.01, sqrt(delta.x*delta.x+delta.z*delta.z))
            if dot > 0.82 { bot.name = "dead"; bot.runAction(.sequence([.rotateBy(x: 0, y: 0, z: .pi/2, duration: 0.15), .fadeOut(duration: 0.25), .removeFromParentNode()])); state.kills += 1; state.alive = max(1,state.alive-1); if state.alive == 1 { finish(win: true) } }
        }
        let flash = SCNNode(geometry: SCNSphere(radius: 0.12)); flash.geometry?.firstMaterial = material(.systemYellow); flash.position = SCNVector3(player.position.x+forward.x*0.8,player.position.y+0.35,player.position.z+forward.z*0.8); scene.rootNode.addChildNode(flash); flash.runAction(.sequence([.wait(duration: 0.06),.removeFromParentNode()]))
        onState(state)
    }
    private func finish(win: Bool) { guard !state.finished else { return }; state.finished = true; state.won = win; onState(state) }
    func renderer(_ renderer: SCNSceneRenderer, updateAtTime time: TimeInterval) {
        guard running, !state.finished else { return }
        let dt = min(0.05, lastUpdate == 0 ? 0 : time-lastUpdate); lastUpdate = time; elapsed += dt
        let forward = SCNVector3(-sin(yaw),0,-cos(yaw)); let right = SCNVector3(cos(yaw),0,-sin(yaw))
        let vx = Float(move.x)*right.x + Float(move.y)*forward.x; let vz = Float(move.x)*right.z + Float(move.y)*forward.z
        let len = max(1,sqrt(vx*vx+vz*vz)); player.position.x += vx/len*Float(dt)*5.2; player.position.z += vz/len*Float(dt)*5.2
        player.position.x = max(-49,min(49,player.position.x)); player.position.z = max(-49,min(49,player.position.z)); player.eulerAngles.y = yaw; updateCamera()
        for bot in bots where bot.parent != nil && bot.name == "bot" {
            let dx = player.position.x-bot.position.x, dz = player.position.z-bot.position.z; let d = max(0.01,sqrt(dx*dx+dz*dz))
            if d > 3.2 { bot.position.x += dx/d*Float(dt)*1.45; bot.position.z += dz/d*Float(dt)*1.45 }
            bot.eulerAngles.y = atan2(-dx,-dz)
            if d < 13 && Int(elapsed*2 + Double(bots.firstIndex(of: bot) ?? 0)) % 5 == 0 { state.health = max(0,state.health-0.08) }
        }
        if elapsed > 20 { let shrink = Float(dt)*0.18; zoneRadius = max(9,zoneRadius-shrink); zoneRing.geometry = SCNTorus(ringRadius: CGFloat(zoneRadius), pipeRadius: 0.12); let d = sqrt(player.position.x*player.position.x+player.position.z*player.position.z); state.zone = Double(zoneRadius/43); if d > zoneRadius { state.health = max(0,state.health-Double(dt)*2.0) } }
        if state.health <= 0 { finish(win: false) }
        if Int(elapsed*2) % 3 == 0 { onState(state) }
    }
    private func distance(_ a: SCNVector3, _ b: SCNVector3) -> Float { let x=a.x-b.x, y=a.y-b.y, z=a.z-b.z; return sqrt(x*x+y*y+z*z) }
}
