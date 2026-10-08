import SwiftUI

/// 总览页：顶部日期切换 + 总余额大数字 + 账户卡片列表 + 录入入口
struct HomeView: View {
    @EnvironmentObject var store: Store
    @State private var selectedDate: Date = Date()
    @State private var showEntrySheet = false
    @State private var showAccountsSheet = false
    @State private var showHistorySheet = false

    private var todayEntry: BalanceEntry {
        store.entry(on: selectedDate)
    }

    private var totalCents: Int64 {
        store.total(centsByAccount: todayEntry.balances)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    datePicker
                    totalCard
                    accountList
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("余额记账")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showHistorySheet = true
                    } label: {
                        Image(systemName: "clock.arrow.circlepath")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showAccountsSheet = true
                    } label: {
                        Image(systemName: "wallet.pass")
                    }
                }
            }
            .sheet(isPresented: $showEntrySheet) {
                EntrySheet(date: selectedDate)
                    .environmentObject(store)
            }
            .sheet(isPresented: $showAccountsSheet) {
                AccountsManagerView()
                    .environmentObject(store)
            }
            .sheet(isPresented: $showHistorySheet) {
                HistoryView(onPick: { date in
                    selectedDate = date
                })
                .environmentObject(store)
            }
        }
    }

    // MARK: - 子视图

    private var datePicker: some View {
        HStack(spacing: 12) {
            Button {
                selectedDate = Calendar.current.date(byAdding: .day, value: -1, to: selectedDate) ?? selectedDate
            } label: {
                Image(systemName: "chevron.left")
                    .font(.headline)
                    .foregroundColor(.accentColor)
                    .frame(width: 36, height: 36)
                    .background(Color(.secondarySystemBackground))
                    .clipShape(Circle())
            }
            Spacer()
            VStack(spacing: 2) {
                DatePicker("", selection: $selectedDate, displayedComponents: .date)
                    .labelsHidden()
                Text(relativeLabel(for: selectedDate))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            Spacer()
            Button {
                selectedDate = Calendar.current.date(byAdding: .day, value: 1, to: selectedDate) ?? selectedDate
            } label: {
                Image(systemName: "chevron.right")
                    .font(.headline)
                    .foregroundColor(.accentColor)
                    .frame(width: 36, height: 36)
                    .background(Color(.secondarySystemBackground))
                    .clipShape(Circle())
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var totalCard: some View {
        VStack(spacing: 8) {
            Text("总余额")
                .font(.subheadline)
                .foregroundColor(.secondary)
            Text("¥ \(Money.yuan(totalCents))")
                .font(.system(size: 40, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundColor(.primary)
            Text("已录入 \(todayEntry.balances.count)/\(store.accounts.count) 个账户")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
        .background(
            LinearGradient(
                colors: [Color.accentColor.opacity(0.15), Color.accentColor.opacity(0.05)],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var accountList: some View {
        VStack(spacing: 12) {
            ForEach(store.accounts.sorted(by: { $0.sortIndex < $1.sortIndex })) { account in
                AccountRow(account: account, cents: todayEntry.balances[account.id])
            }
        }
    }

    private func relativeLabel(for date: Date) -> String {
        let cal = Calendar.current
        if cal.isDateInToday(date) { return "今天" }
        if cal.isDateInYesterday(date) { return "昨天" }
        if cal.isDateInTomorrow(date) { return "明天" }
        return ""
    }
}

/// 单个账户卡片
struct AccountRow: View {
    let account: Account
    let cents: Int64?

    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(Color(hex: account.colorHex).opacity(0.18))
                .frame(width: 42, height: 42)
                .overlay(
                    Text(String(account.name.prefix(1)))
                        .font(.headline)
                        .foregroundColor(Color(hex: account.colorHex))
                )
            VStack(alignment: .leading, spacing: 3) {
                Text(account.name)
                    .font(.body.weight(.medium))
                Text(cents == nil ? "未录入" : "已录入")
                    .font(.caption)
                    .foregroundColor(cents == nil ? .secondary : .green)
            }
            Spacer()
            Text(cents == nil ? "—" : "¥ \(Money.yuan(cents!))")
                .font(.system(.headline, design: .rounded))
                .monospacedDigit()
                .foregroundColor(.primary)
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}