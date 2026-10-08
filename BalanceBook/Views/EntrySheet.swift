import SwiftUI

/// 录入页：针对某一天，逐账户填写余额，实时显示合计
struct EntrySheet: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss

    let date: Date

    @State private var textByAccount: [UUID: String] = [:]
    @State private var initialized = false

    private var sortedAccounts: [Account] {
        store.accounts.sorted(by: { $0.sortIndex < $1.sortIndex })
    }

    /// 当前合计（分）
    private var totalCents: Int64 {
        sortedAccounts.reduce(0) { sum, acc in
            sum + Money.parseYuan(textByAccount[acc.id] ?? "")
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(sortedAccounts) { account in
                        HStack(spacing: 12) {
                            Circle()
                                .fill(Color(hex: account.colorHex))
                                .frame(width: 12, height: 12)
                            Text(account.name)
                            Spacer()
                            TextField("0.00", text: binding(for: account.id))
                                .keyboardType(.decimalPad)
                                .multilineTextAlignment(.trailing)
                                .font(.system(.body, design: .rounded))
                                .monospacedDigit()
                                .frame(maxWidth: 140)
                            Text("元")
                                .foregroundColor(.secondary)
                        }
                    }
                } header: {
                    Text("各账户余额")
                }

                Section {
                    HStack {
                        Text("合计")
                            .font(.headline)
                        Spacer()
                        Text("¥ \(Money.yuan(totalCents))")
                            .font(.system(.title3, weight: .bold, design: .rounded))
                            .monospacedDigit()
                    }
                }
            }
            .navigationTitle(dateTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        save()
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
            .onAppear(perform: populate)
        }
    }

    private var dateTitle: String {
        let f = DateFormatter()
        f.dateFormat = "M月d日"
        f.locale = Locale(identifier: "zh_CN")
        return f.string(from: date)
    }

    private func binding(for id: UUID) -> Binding<String> {
        Binding(
            get: { textByAccount[id] ?? "" },
            set: { textByAccount[id] = $0 }
        )
    }

    private func populate() {
        guard !initialized else { return }
        initialized = true
        let entry = store.entry(on: date)
        for acc in sortedAccounts {
            if let cents = entry.balances[acc.id] {
                textByAccount[acc.id] = cents == 0 ? "" : String(format: "%.2f", Double(cents) / 100.0)
            }
        }
    }

    private func save() {
        for acc in sortedAccounts {
            let cents = Money.parseYuan(textByAccount[acc.id] ?? "")
            store.setBalance(accountID: acc.id, cents: cents, on: date)
        }
    }
}