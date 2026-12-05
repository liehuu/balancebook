import SwiftUI

/// App 入口
@main
struct BalanceBookApp: App {
    @StateObject private var store = Store()
    @AppStorage("enableFaceIDLock") private var enableFaceIDLock = false

    /// 是否处于锁定状态。
    @State private var isLocked: Bool

    init() {
        // 依据开关决定启动时是否需要锁定
        _isLocked = State(initialValue: UserDefaults.standard.bool(forKey: "enableFaceIDLock"))
    }

    var body: some Scene {
        WindowGroup {
            ZStack {
                HomeView()
                    .environmentObject(store)
                if enableFaceIDLock && isLocked {
                    FaceIDLockView {
                        isLocked = false
                    }
                }
            }
            .onChange(of: enableFaceIDLock) { newValue in
                // 打开开关立即上锁；关闭开关立即解锁
                isLocked = newValue
            }
            .environment(\.locale, Locale(identifier: "zh_CN"))
        }
    }
}