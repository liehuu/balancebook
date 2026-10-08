import SwiftUI

/// 历史记录页：按日期倒序列出已录入快照，点选跳转；左滑「复制到」、右滑删除
struct HistoryView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    var onPick: (Date) -> Void

    @State private var copySource: Date?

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
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button(role: .destructive) {
                            store.deleteEntry(on: date)
                        } label: {
                            Label("删除", systemImage: "trash")
                        }
                        Button {
                            copySource = date
                        } label: {
                            Label("复制到", systemImage: "doc.on.doc")
                        }
                        .tint(.blue)
                    }
                }
            }
            .navigationTitle("历史记录")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
            .sheet(isPresented: Binding(
                get: { copySource != nil },
                set: { if !$0 { copySource = nil } }
            )) {
                if let source = copySource {
                    CopyTargetSheet(source: source)
                        .environmentObject(store)
                }
            }
        }
    }

    private func fullDate(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy年M月d日 EEEE"
        f.locale = Locale(identifier: "zh_CN")
        return f.string(from: date)
    }
}

/// 选择复制目标日期的弹窗
struct CopyTargetSheet: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    let source: Date

    @State private var targetDate: Date

    init(source: Date) {
        self.source = source
        _targetDate = State(initialValue: source)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        Text("从")
                        Spacer()
                        Text(dayText(source))
                            .foregroundColor(.secondary)
                    }
                }
                Section("复制到") {
                    DatePicker("目标日期", selection: $targetDate, displayedComponents: .date)
                        .datePickerStyle(.graphical)
                }
            }
            .navigationTitle("复制明细")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("复制") {
                        store.copyEntry(from: source, to: targetDate)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }

    private func dayText(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy年M月d日"
        f.locale = Locale(identifier: "zh_CN")
        return f.string(from: date)
    }
}