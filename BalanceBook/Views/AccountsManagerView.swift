import SwiftUI

/// 账户管理页：增删改名
struct AccountsManagerView: View {
    @EnvironmentObject var store: Store
    @State private var showAdd = false

    private let palette = ["#E4572E", "#2E9E5B", "#1677FF", "#8A6D3B", "#9C27B0", "#0097A7", "#D81B60", "#5D4037"]

    var body: some View {
        NavigationStack {
            List {
                ForEach(store.accounts.sorted(by: { $0.sortIndex < $1.sortIndex })) { account in
                    AccountEditRow(account: account)
                }
                .onMove(perform: move)
                .onDelete(perform: delete)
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

struct AccountEditRow: View {
    @EnvironmentObject var store: Store
    let account: Account
    @State private var editing = false
    @State private var draftName = ""

    var body: some View {
        HStack {
            Circle()
                .fill(Color(hex: account.colorHex))
                .frame(width: 28, height: 28)
                .overlay(Text(String(account.name.prefix(1))).font(.caption).foregroundColor(.white))
            if editing {
                TextField("账户名", text: $draftName)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit { commit() }
            } else {
                Text(account.name)
            }
        }
        .onTapGesture {
            if !editing {
                draftName = account.name
                editing = true
            }
        }
        .onChange(of: account) { _ in
            editing = false
        }
    }

    private func commit() {
        let trimmed = draftName.trimmingCharacters(in: .whitespaces)
        if !trimmed.isEmpty {
            store.renameAccount(account, to: trimmed)
        }
        editing = false
    }
}

struct AddAccountView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    let palette: [String]

    @State private var name = ""
    @State private var colorHex = "#1677FF"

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
                        store.addAccount(name: trimmed, colorHex: colorHex)
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}