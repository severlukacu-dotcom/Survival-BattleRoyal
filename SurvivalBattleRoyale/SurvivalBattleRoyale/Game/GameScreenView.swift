import SwiftUI
import SceneKit

struct GameScreenView: View {
    @EnvironmentObject var profile: PlayerProfile
    @Environment(\.dismiss) private var dismiss
    @StateObject private var model = GameViewModel()
    var body: some View {
        GeometryReader { geo in
            ZStack {
                SceneKitContainer(scene: model.scene, rendererDelegate: model.rendererDelegate, onMove: { model.move = $0 }, onLook: { model.look = $0 }).ignoresSafeArea()
                VStack(spacing: 0) {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 5) {
                            Text("SURVIVAL ISLAND").font(.system(size: 10, weight: .black, design: .monospaced)).tracking(2)
                            Text("ALIVE  \(model.aliveCount)  •  KILLS  \(model.kills)").font(.system(size: 12, weight: .bold, design: .monospaced))
                            Text("ZONE \(model.zoneText)").font(.system(size: 10, weight: .bold, design: .monospaced)).foregroundStyle(.orange)
                        }
                        Spacer()
                        Button { dismiss() } label: { Image(systemName: "pause.fill").padding(12).background(.black.opacity(0.5)).clipShape(Circle()) }
                    }.padding(.horizontal, 18).padding(.top, 10)
                    Spacer()
                    HStack(alignment: .bottom) {
                        JoystickView { model.move = $0 }.frame(width: 142, height: 142)
                        Spacer()
                        VStack(alignment: .trailing, spacing: 10) {
                            Text("\(model.ammo) / \(model.reserveAmmo)").font(.system(size: 14, weight: .black, design: .monospaced)).padding(8).background(.black.opacity(0.55)).clipShape(RoundedRectangle(cornerRadius: 9))
                            HStack(spacing: 9) {
                                actionButton("RELOAD", icon: "arrow.clockwise") { model.reload() }
                                actionButton("PICK UP", icon: "hand.raised") { model.pickup() }
                            }
                            HStack(spacing: 9) {
                                actionButton("JUMP", icon: "arrow.up") { model.jump() }
                                actionButton("FIRE", icon: "scope", prominent: true) { model.fire() }
                            }
                        }
                    }.padding(.horizontal, 18).padding(.bottom, max(geo.safeAreaInsets.bottom, 12) + 10)
                }
                VStack {
                    Spacer()
                    HStack(spacing: 5) { Image(systemName: "heart.fill").foregroundStyle(.red); ProgressView(value: model.health, total: 100).tint(.green).frame(width: 120); Text("\(Int(model.health))").font(.system(size: 10, weight: .bold, design: .monospaced)) }
                        .padding(9).background(.black.opacity(0.6)).clipShape(Capsule()).padding(.bottom, 170)
                }.frame(maxWidth: .infinity, alignment: .leading).padding(.leading, 18)
                if model.finished {
                    Color.black.opacity(0.78).ignoresSafeArea()
                    VStack(spacing: 16) {
                        Text(model.won ? "VICTORY" : "DEFEAT").font(.system(size: 38, weight: .black, design: .rounded)).foregroundStyle(model.won ? .orange : .red)
                        Text(model.won ? "Bạn là người sống sót cuối cùng." : "Bạn đã bị loại khỏi trận đấu.").font(.subheadline)
                        Text("KILLS  \(model.kills)").font(.system(size: 16, weight: .bold, design: .monospaced))
                        Button("TRỞ VỀ SẢNH") { profile.totalKills += model.kills; profile.matchesPlayed += 1; if model.won { profile.wins += 1 }; dismiss() }.padding().frame(maxWidth: .infinity).background(.orange).clipShape(RoundedRectangle(cornerRadius: 14)).foregroundStyle(.white)
                    }.padding(28).background(Color(white: 0.1)).clipShape(RoundedRectangle(cornerRadius: 24)).padding(28)
                }
            }.foregroundStyle(.white).statusBarHidden()
        }.onAppear { model.start() }.onDisappear { model.stop() }
    }
    private func actionButton(_ title: String, icon: String, prominent: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) { VStack(spacing: 4) { Image(systemName: icon).font(.system(size: prominent ? 23 : 16, weight: .bold)); Text(title).font(.system(size: 8, weight: .black, design: .monospaced)) }.frame(width: prominent ? 68 : 58, height: prominent ? 68 : 52).background(prominent ? Color.orange.opacity(0.9) : Color.black.opacity(0.65)).clipShape(RoundedRectangle(cornerRadius: 16)).overlay(RoundedRectangle(cornerRadius: 16).stroke(.white.opacity(0.18), lineWidth: 1)) }
    }
}

struct SceneKitContainer: UIViewRepresentable {
    let scene: SCNScene
    let rendererDelegate: SCNSceneRendererDelegate
    let onMove: (CGPoint) -> Void
    let onLook: (CGPoint) -> Void
    func makeUIView(context: Context) -> SCNView {
        let view = SCNView(); view.scene = scene; view.backgroundColor = UIColor(red: 0.48, green: 0.67, blue: 0.75, alpha: 1); view.antialiasingMode = .multisampling4X; view.preferredFramesPerSecond = 60; view.isPlaying = true; view.delegate = rendererDelegate
        let pan = UIPanGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.pan(_:))); pan.maximumNumberOfTouches = 1; view.addGestureRecognizer(pan); context.coordinator.view = view
        return view
    }
    func updateUIView(_ uiView: SCNView, context: Context) { uiView.scene = scene }
    func makeCoordinator() -> Coordinator { Coordinator(onMove: onMove, onLook: onLook) }
    final class Coordinator: NSObject, SCNSceneRendererDelegate {
        weak var view: SCNView?; let onMove: (CGPoint) -> Void; let onLook: (CGPoint) -> Void
        init(onMove: @escaping (CGPoint) -> Void, onLook: @escaping (CGPoint) -> Void) { self.onMove = onMove; self.onLook = onLook }
        @objc func pan(_ g: UIPanGestureRecognizer) { let p = g.translation(in: view); onLook(CGPoint(x: p.x, y: p.y)); g.setTranslation(.zero, in: view) }
    }
}

struct JoystickView: View {
    var onChange: (CGPoint) -> Void
    @State private var offset = CGSize.zero
    var body: some View {
        GeometryReader { geo in
            let c = CGPoint(x: geo.size.width/2, y: geo.size.height/2)
            ZStack { Circle().fill(.black.opacity(0.28)).overlay(Circle().stroke(.white.opacity(0.25), lineWidth: 2)); Circle().fill(.white.opacity(0.22)).frame(width: 58, height: 58).overlay(Circle().stroke(.white.opacity(0.55), lineWidth: 1)).offset(offset) }
                .gesture(DragGesture(minimumDistance: 0).onChanged { v in let dx = v.location.x-c.x, dy = v.location.y-c.y, len = max(1, hypot(dx,dy)), scale = min(38/len,1); offset = CGSize(width: dx*scale, height: dy*scale); onChange(CGPoint(x: offset.width/38, y: -offset.height/38)) }.onEnded { _ in withAnimation(.spring(response: 0.2)) { offset = .zero }; onChange(.zero) })
        }
    }
}
