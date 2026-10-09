import SwiftUI
import LocalAuthentication

/// Face ID / Touch ID 锁屏覆盖层。
/// 覆盖在 HomeView 之上，生物识别验证通过后回调 onUnlock 解除锁定。
/// 同时监听 scenePhase：从后台回到前台时会再次验证。
struct FaceIDLockView: View {
    var onUnlock: () -> Void

    @Environment(\.scenePhase) private var scenePhase
    @State private var biometryIcon = "faceid"   // 展示用的 SF Symbol
    @State private var biometryName = "Face ID"
    @State private var errorMessage: String?
    @State private var isAuthenticating = false  // 防止并发重复认证

    var body: some View {
        ZStack {
            Color(.systemBackground)
                .ignoresSafeArea()
            VStack(spacing: 16) {
                Image(systemName: biometryIcon)
                    .font(.system(size: 56, weight: .light))
                    .foregroundColor(.accentColor)
                Text("需要 \(biometryName) 验证")
                    .font(.headline)
                Text("验证通过后才能查看余额数据")
                    .font(.footnote)
                    .foregroundColor(.secondary)
                if let errorMessage {
                    Text(errorMessage)
                        .font(.footnote)
                        .foregroundColor(.red)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                }
                Button {
                    authenticate()
                } label: {
                    Label("使用 \(biometryName) 解锁", systemImage: biometryIcon)
                        .font(.headline)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                }
                .buttonStyle(.borderedProminent)
                .padding(.top, 4)
            }
            .padding(32)
        }
        .onAppear {
            configureBiometry()
            maybeAuthenticate()
        }
        .onChange(of: scenePhase) { phase in
            // 回到前台时若仍锁定，则重新验证（切后台期间会重新上锁）
            if phase == .active {
                maybeAuthenticate()
            }
        }
    }

    /// 读取设备支持的生物识别类型，决定图标与文案
    private func configureBiometry() {
        let context = LAContext()
        var error: NSError?
        context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)
        switch context.biometryType {
        case .faceID:
            biometryIcon = "faceid"
            biometryName = "Face ID"
        case .touchID:
            biometryIcon = "touchid"
            biometryName = "Touch ID"
        default:
            biometryIcon = "lock"
            biometryName = "设备密码"
        }
    }

    private func maybeAuthenticate() {
        guard !isAuthenticating else { return }
        authenticate()
    }

    private func authenticate() {
        guard !isAuthenticating else { return }
        isAuthenticating = true
        let context = LAContext()
        var error: NSError?

        // 优先生物识别（Face ID / Touch ID），成功后重置标志
        if context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) {
            context.evaluatePolicy(
                .deviceOwnerAuthenticationWithBiometrics,
                localizedReason: "验证身份以查看余额数据"
            ) { success, authError in
                DispatchQueue.main.async {
                    isAuthenticating = false
                    if success {
                        errorMessage = nil
                        onUnlock()
                    } else if let authError = authError as? LAError,
                              authError.code != .userCancel,
                              authError.code != .appCancel {
                        errorMessage = authError.localizedDescription
                    }
                }
            }
            return
        }

        // 生物识别不可用（未录入 Face ID / 被禁用），降级为设备密码
        let passcodeContext = LAContext()
        var passcodeError: NSError?
        if passcodeContext.canEvaluatePolicy(.deviceOwnerAuthentication, error: &passcodeError) {
            passcodeContext.evaluatePolicy(
                .deviceOwnerAuthentication,
                localizedReason: "验证身份以查看余额数据"
            ) { success, _ in
                DispatchQueue.main.async {
                    isAuthenticating = false
                    if success {
                        errorMessage = nil
                        onUnlock()
                    }
                }
            }
            return
        }

        // 连设备密码都没有，直接放行，避免把用户锁死在门外
        isAuthenticating = false
        onUnlock()
    }
}