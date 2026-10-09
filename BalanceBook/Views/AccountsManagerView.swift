import SwiftUI

/// 账户管理页：增删改名、改色、拖动排序、设置是否参与汇总
struct AccountsManagerView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @State private var showAdd = false
    @State private var editingAccount: Account?
    @AppStorage("showOnlyAccountsWithBalance") private var onlyWithBalance = false
    @AppStorage("enableFaceIDLock") private var enableFaceIDLock = false

    private let palette = ["#E4572E", "#2E9E5B", "#1677FF", "#8A6D3B", "#9C27B0", "#0097A7", "#D81B60", "#5D4037"]

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Toggle(isOn: $onlyWithBalance) {
                        Text("首页仅显示有余额的账户")
                    }
                } footer: {
                    Text("开启后，首页只显示当天有余额（非 0）的账户，无余额账户隐藏")
                }

                Section {
                    Toggle(isOn: $enableFaceIDLock) {
                        Label("Face ID 锁屏", systemImage: "faceid")
                    }
                } footer: {
                    Text("开启后，打开 App 或从后台返回时，需要用 Face ID / Touch ID 验证才能查看余额。关闭则直接进入。")
                }
                .onChange(of: enableFaceIDLock) { newValue in
                    // 打开开关时立即收起本页并上锁；关闭开关则直接解锁进入。
                    if newValue {
                        dismiss()
                    }
                }

                Section {
                    ForEach(store.accounts.sorted(by: { $0.sortIndex < $1.sortIndex })) { account in
                        AccountRowView(account: account, palette: palette)
                            .onTapGesture {
                                editingAccount = account
                            }
                    }
                    .onMove(perform: move)
                    .onDelete(perform: delete)
                }
            }
            .navigationTitle("账户管理")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    EditButton()
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        showAdd = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showAdd) {
                AddAccountView(palette: palette)
                    .environmentObject(store)
            }
            .sheet(item: $editingAccount) { account in
                EditAccountView(account: account, palette: palette)
                    .environmentObject(store)
            }
        }
    }

    private func move(from source: IndexSet, to destination: Int) {
        store.moveAccount(fromOffsets: source, toOffset: destination)
    }

    private func delete(at offsets: IndexSet) {
        let sorted = store.accounts.sorted(by: { $0.sortIndex < $1.sortIndex })
        for idx in offsets {
            store.deleteAccount(sorted[idx])
        }
    }
}

/// 账户列表行（只读展示，点击进入编辑页）
struct AccountRowView: View {
    let account: Account
    let palette: [String]

    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(Color(hex: account.colorHex))
                .frame(width: 28, height: 28)
                .overlay(Text(String(account.name.prefix(1))).font(.caption).foregroundColor(.white))
            Text(account.name)
            if account.excludedFromTotal {
                Text("不计\n汇总")
                    .font(.system(size: 7, weight: .medium))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                    .lineSpacing(0)
                    .padding(.horizontal, 2)
                    .padding(.vertical, 1)
                    .background(Color.orange)
                    .clipShape(RoundedRectangle(cornerRadius: 2, style: .continuous))
                    .accessibilityLabel("不计汇总")
            }
        }
    }
}

/// 编辑账户：改名、改色、是否参与汇总（带确定/取消按钮）
struct EditAccountView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    let account: Account
    let palette: [String]

    @State private var name: String
    @State private var colorHex: String
    @State private var excluded: Bool

    init(account: Account, palette: [String]) {
        self.account = account
        self.palette = palette
        _name = State(initialValue: account.name)
        _colorHex = State(initialValue: account.colorHex)
        _excluded = State(initialValue: account.excludedFromTotal)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("账户名称") {
                    TextField("账户名", text: $name)
                }
                Section("颜色") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 12) {
                        ForEach(palette, id: \.self) { hex in
                            Circle()
                                .fill(Color(hex: hex))
                                .frame(width: 40, height: 40)
                                .overlay(
                                    Circle().strokeBorder(Color.primary, lineWidth: colorHex == hex ? 3 : 0)
                                )
                                .onTapGesture { colorHex = hex }
                        }
                    }
                    .padding(.vertical, 6)
                }
                Section {
                    Toggle("不计汇总", isOn: $excluded)
                } footer: {
                    Text("余额照常记录，但不计入合计金额")
                }
            }
            .navigationTitle("编辑账户")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("确定") {
                        let trimmed = name.trimmingCharacters(in: .whitespaces)
                        guard !trimmed.isEmpty else { return }
                        store.updateAccount(account, name: trimmed, colorHex: colorHex)
                        if excluded != store.isExcluded(account.id) {
                            store.toggleExcluded(account)
                        }
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}

struct AddAccountView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    let palette: [String]

    @State private var name = ""
    @State private var colorHex = "#1677FF"
    @State private var excluded = false

    var body: some View {
        NavigationStack {
            Form {
                Section("账户名称") {
                    TextField("如：建设银行、余额宝…", text: $name)
                }
                Section("颜色") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 12) {
                        ForEach(palette, id: \.self) { hex in
                            Circle()
                                .fill(Color(hex: hex))
                                .frame(width: 40, height: 40)
                                .overlay(
                                    Circle().strokeBorder(Color.primary, lineWidth: colorHex == hex ? 3 : 0)
                                )
                                .onTapGesture { colorHex = hex }
                        }
                    }
                    .padding(.vertical, 6)
                }
                Section {
                    Toggle("不计汇总", isOn: $excluded)
                } footer: {
                    Text("余额照常记录，但不计入合计金额")
                }
            }
            .navigationTitle("新增账户")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("添加") {
                        let trimmed = name.trimmingCharacters(in: .whitespaces)
                        store.addAccount(name: trimmed, colorHex: colorHex, excludedFromTotal: excluded)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}