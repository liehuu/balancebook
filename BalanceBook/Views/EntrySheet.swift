import SwiftUI

/// 录入页：针对某一天，逐账户填写余额，实时显示合计；支持负数（信用卡欠款）
struct EntrySheet: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss

    let date: Date

    @State private var textByAccount: [UUID: String] = [:]
    @State private var negativeByAccount: [UUID: Bool] = [:]
    @State private var note: String = ""
    @State private var initialized = false

    private var sortedAccounts: [Account] {
        store.accounts.sorted(by: { $0.sortIndex < $1.sortIndex })
    }

    /// 某账户当前金额（分），含正负号
    private func cents(for id: UUID) -> Int64 {
        var c = Money.parseYuan(textByAccount[id] ?? "")
        if negativeByAccount[id] == true { c = -c }
        return c
    }

    /// 当前合计（分），排除「不参与汇总」的账户
    private var totalCents: Int64 {
        sortedAccounts.reduce(0) { sum, acc in
            if acc.excludedFromTotal { return sum }
            return sum + cents(for: acc.id)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(sortedAccounts) { account in
                        HStack(spacing: 10) {
                            Circle()
                                .fill(Color(hex: account.colorHex))
                                .frame(width: 12, height: 12)
                            Text(account.name)
                                .lineLimit(1)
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
                            }
                            Spacer()
                            signButton(for: account.id)
                            TextField("0.00", text: binding(for: account.id))
                                .keyboardType(.decimalPad)
                                .multilineTextAlignment(.trailing)
                                .font(.system(.body, design: .rounded))
                                .monospacedDigit()
                                .frame(maxWidth: 120)
                            Text("元")
                                .foregroundColor(.secondary)
                        }
                    }
                } header: {
                    Text("各账户余额（欠款请点左侧 ± 切换为负）")
                }

                Section {
                    HStack {
                        Text("合计")
                            .font(.headline)
                        Spacer()
                        Text("¥ \(Money.yuan(totalCents))")
                            .font(.system(size: 20, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundColor(totalCents < 0 ? .red : .primary)
                    }
                }

                Section {
                    TextField("备注说明（可选），如：发了年终奖、理财到期…", text: $note, axis: .vertical)
                        .lineLimit(1...4)
                } header: {
                    Text("备注说明")
                } footer: {
                    Text("记录当天余额变动的原因，首页会显示")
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

    /// 正负切换按钮：负数用红色「−」，正数用灰色「+」
    private func signButton(for id: UUID) -> some View {
        Button {
            negativeByAccount[id] = !(negativeByAccount[id] ?? false)
        } label: {
            Text((negativeByAccount[id] ?? false) ? "−" : "+")
                .font(.system(.body, design: .rounded).bold())
                .frame(width: 30, height: 30)
                .foregroundColor((negativeByAccount[id] ?? false) ? .red : .secondary)
                .background(
                    Circle()
                        .fill((negativeByAccount[id] ?? false) ? Color.red.opacity(0.12) : Color(.secondarySystemBackground))
                )
        }
        .buttonStyle(.plain)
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
        note = entry.note
        for acc in sortedAccounts {
            if let cents = entry.balances[acc.id], cents != 0 {
                negativeByAccount[acc.id] = cents < 0
                textByAccount[acc.id] = String(format: "%.2f", abs(Double(cents)) / 100.0)
            }
        }
    }

    private func save() {
        for acc in sortedAccounts {
            let c = cents(for: acc.id)
            store.setBalance(accountID: acc.id, cents: c, on: date)
        }
        store.setNote(note, on: date)
    }
}