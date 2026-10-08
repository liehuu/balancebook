import SwiftUI

/// 历史记录页：按日期倒序列出所有已录入快照，点选可跳转查看
struct HistoryView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    var onPick: (Date) -> Void

    var body: some View {
        NavigationStack {
            List {
                ForEach(store.recordedDates(), id: \.self) { date in
                    let entry = store.entry(on: date)
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(fullDate(date))
                                .font(.body.weight(.medium))
                            Text("\(entry.balances.count) 个账户")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        Text("¥ \(Money.yuan(store.total(centsByAccount: entry.balances)))")
                            .font(.system(.headline, design: .rounded))
                            .monospacedDigit()
                    }
                    .contentShape(Rectangle())
                    .onTapGesture {
                        onPick(date)
                        dismiss()
                    }
                }
                .onDelete(perform: delete)
            }
            .navigationTitle("历史记录")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }

    private func delete(at offsets: IndexSet) {
        let dates = store.recordedDates()
        for idx in offsets {
            store.deleteEntry(on: dates[idx])
        }
    }

    private func fullDate(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy年M月d日 EEEE"
        f.locale = Locale(identifier: "zh_CN")
        return f.string(from: date)
    }
}