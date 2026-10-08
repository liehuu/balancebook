import SwiftUI

/// 总览页：顶部日期切换 + 总余额大数字 + 账户卡片列表 + 录入/总览/导出入口
struct HomeView: View {
    @EnvironmentObject var store: Store
    @State private var selectedDate: Date = Date()
    @State private var showEntrySheet = false
    @State private var showAccountsSheet = false
    @State private var showHistorySheet = false
    @State private var showOverviewSheet = false
    @State private var showExport = false
    @State private var exportURL: URL?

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
                    overviewCard
                    accountList
                    entryButton
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("余额记账")
            .toolbar {
                ToolbarItemGroup(placement: .topBarLeading) {
                    Button {
                        showHistorySheet = true
                    } label: {
                        Image(systemName: "clock.arrow.circlepath")
                    }
                    Button {
                        showOverviewSheet = true
                    } label: {
                        Image(systemName: "chart.line.uptrend.xyaxis")
                    }
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        exportData()
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                    }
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
            .sheet(isPresented: $showOverviewSheet) {
                OverviewView()
                    .environmentObject(store)
            }
            .sheet(isPresented: $showExport) {
                if let url = exportURL {
                    ShareSheet(items: [url])
                }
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

    private var overviewCard: some View {
        Button {
            showOverviewSheet = true
        } label: {
            HStack {
                Image(systemName: "chart.bar.xaxis")
                    .foregroundColor(.accentColor)
                Text("每日余额总览")
                    .font(.body.weight(.medium))
                    .foregroundColor(.primary)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.footnote)
                    .foregroundColor(.secondary)
            }
            .padding(14)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var accountList: some View {
        VStack(spacing: 12) {
            ForEach(store.accounts.sorted(by: { $0.sortIndex < $1.sortIndex })) { account in
                Button {
                    showEntrySheet = true
                } label: {
                    AccountRow(account: account, cents: todayEntry.balances[account.id])
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var entryButton: some View {
        Button {
            showEntrySheet = true
        } label: {
            Label("录入 / 编辑当日余额", systemImage: "plus.circle.fill")
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
        }
        .buttonStyle(.borderedProminent)
    }

    // MARK: - 导出

    private func exportData() {
        let text = store.exportText()
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("balancebook-export.txt")
        do {
            try text.write(to: url, atomically: true, encoding: .utf8)
            exportURL = url
            showExport = true
        } catch {
            // 导出失败时静默忽略，避免崩溃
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
                HStack(spacing: 6) {
                    Text(account.name)
                        .font(.body.weight(.medium))
                    if account.excludedFromTotal {
                        Text("不计汇总")
                            .font(.caption2)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.orange.opacity(0.15))
                            .foregroundColor(.orange)
                            .clipShape(Capsule())
                    }
                }
                Text(cents == nil ? "点击录入" : "已录入")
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