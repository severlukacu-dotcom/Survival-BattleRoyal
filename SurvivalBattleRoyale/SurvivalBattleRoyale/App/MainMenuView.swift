import SwiftUI

struct MainMenuView: View {
    @EnvironmentObject var profile: PlayerProfile
    @State private var showGame = false
    @State private var showSettings = false
    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.035, green: 0.07, blue: 0.10), .black, Color(red: 0.12, green: 0.08, blue: 0.07)], startPoint: .topLeading, endPoint: .bottomTrailing).ignoresSafeArea()
            VStack(alignment: .leading, spacing: 24) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("SURVIVAL").font(.system(size: 15, weight: .black, design: .rounded)).tracking(5).foregroundStyle(.orange)
                        Text("BATTLE ROYALE").font(.system(size: 29, weight: .black, design: .rounded)).tracking(1)
                        Text("VIP  •  OFFLINE OPERATIONS").font(.system(size: 10, weight: .bold, design: .monospaced)).tracking(2).foregroundStyle(.white.opacity(0.5))
                    }
                    Spacer()
                    Image(systemName: "shield.lefthalf.filled").font(.system(size: 34)).foregroundStyle(.orange)
                }
                Spacer()
                ZStack(alignment: .bottomLeading) {
                    RoundedRectangle(cornerRadius: 28).fill(LinearGradient(colors: [Color(red: 0.19, green: 0.29, blue: 0.29), Color(red: 0.08, green: 0.12, blue: 0.14)], startPoint: .topLeading, endPoint: .bottomTrailing))
                    Image(systemName: "mountain.2.fill").resizable().scaledToFit().foregroundStyle(.white.opacity(0.07)).padding(22)
                    VStack(alignment: .leading, spacing: 8) {
                        Text("LAST SURVIVOR").font(.system(size: 11, weight: .black, design: .monospaced)).tracking(3).foregroundStyle(.orange)
                        Text("Một mình giữa\nchiến trường.").font(.system(size: 30, weight: .heavy, design: .rounded))
                        Text("Đối đầu AI • Thu thập trang bị • Sống sót đến cuối cùng").font(.system(size: 12)).foregroundStyle(.white.opacity(0.65))
                    }.padding(24)
                }.frame(height: 250)
                HStack(spacing: 10) {
                    statCard("TRẬN ĐẤU", value: "\(profile.matchesPlayed)")
                    statCard("CHIẾN THẮNG", value: "\(profile.wins)")
                    statCard("HẠ GỤC", value: "\(profile.totalKills)")
                }
                Button { showGame = true } label: {
                    HStack { Image(systemName: "play.fill"); Text("BẮT ĐẦU SINH TỒN"); Spacer(); Image(systemName: "arrow.right") }
                        .font(.system(size: 15, weight: .black, design: .rounded)).tracking(1)
                        .padding(20).background(LinearGradient(colors: [.orange, Color(red: 0.82, green: 0.25, blue: 0.08)], startPoint: .leading, endPoint: .trailing)).clipShape(RoundedRectangle(cornerRadius: 17)).foregroundStyle(.white)
                }
                Button { showSettings = true } label: { Label("CÀI ĐẶT & HƯỚNG DẪN", systemImage: "slider.horizontal.3").font(.system(size: 12, weight: .bold)).foregroundStyle(.white.opacity(0.65)) }
                Text("PHASE 1.0  •  SOLO TRAINING ISLAND").font(.system(size: 9, weight: .bold, design: .monospaced)).tracking(2).foregroundStyle(.white.opacity(0.3)).frame(maxWidth: .infinity)
            }.padding(22)
        }
        .fullScreenCover(isPresented: $showGame) { GameScreenView().environmentObject(profile) }
        .sheet(isPresented: $showSettings) { SettingsView() }
    }
    private func statCard(_ title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 7) { Text(title).font(.system(size: 8, weight: .bold, design: .monospaced)).foregroundStyle(.white.opacity(0.45)); Text(value).font(.system(size: 21, weight: .black, design: .rounded)) }.frame(maxWidth: .infinity, alignment: .leading).padding(13).background(.white.opacity(0.06)).clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationView { ZStack { Color(red: 0.04, green: 0.07, blue: 0.09).ignoresSafeArea(); VStack(alignment: .leading, spacing: 18) {
            Text("ĐIỀU KHIỂN").font(.headline).foregroundStyle(.orange)
            Label("Joystick trái: di chuyển nhân vật", systemImage: "gamecontroller")
            Label("Vuốt nửa phải màn hình: xoay camera", systemImage: "hand.draw")
            Label("FIRE: bắn mục tiêu trong tâm ngắm", systemImage: "scope")
            Label("RELOAD: nạp lại băng đạn", systemImage: "arrow.clockwise")
            Label("PICK UP: nhặt vật phẩm gần nhất", systemImage: "shippingbox")
            Text("Mục tiêu: sống sót, tiêu diệt bot và ở trong vùng an toàn. Bản đồ và tài nguyên được tạo bằng hình học 3D tại runtime; không cần tải asset ngoài.").font(.footnote).foregroundStyle(.white.opacity(0.65))
            Spacer()
        }.padding() }.navigationTitle("Hướng dẫn").toolbar { ToolbarItem(placement: .confirmationAction) { Button("Đóng") { dismiss() } } } }
        .preferredColorScheme(.dark)
    }
}
