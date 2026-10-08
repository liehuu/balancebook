import SwiftUI

/// 导入确认弹窗：显示将导入的账户与记录数，确认后覆盖当前数据
struct ImportConfirmSheet: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    let accounts: [Account]
    let entries: [BalanceEntry]

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Image(systemName: "arrow.down.doc")
                    .font(.system(size: 48))
                    .foregroundColor(.accentColor)
                Text("确认导入？")
                    .font(.title3.bold())
                VStack(spacing: 8) {
                    row("账户数", "\(accounts.count)")
                    row("记录天数", "\(entries.count)")
                }
                .padding(16)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                Text("导入将以备份内容整体覆盖当前数据，无法撤销。")
                    .font(.footnote)
                    .foregroundColor(.red)
                    .multilineTextAlignment(.center)
                Spacer()
            }
            .padding(20)
            .navigationTitle("导入备份")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("确认导入") {
                        store.restore(accounts: accounts, entries: entries)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }

    private func row(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label)
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
                .fontWeight(.medium)
        }
    }
}