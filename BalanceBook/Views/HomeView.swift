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
                VStack(spacing: 8) {
                    datePicker
                    totalCard
                    overviewCard
                    accountList
                    entryButton
                }
                .padding(.horizontal, 12)
                .padding(.bottom, 12)
            }
            .background(Color(.systemGroupedBackground))
            .navigationBarTitleDisplayMode(.inline)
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
        HStack(spacing: 10) {
            Button {
                selectedDate = Calendar.current.date(byAdding: .day, value: -1, to: selectedDate) ?? selectedDate
            } label: {
                Image(systemName: "chevron.left")
                    .font(.subheadline)
                    .foregroundColor(.accentColor)
                    .frame(width: 30, height: 30)
                    .background(Color(.secondarySystemBackground))
                    .clipShape(Circle())
            }
            Spacer()
            DatePicker("", selection: $selectedDate, displayedComponents: .date)
                .labelsHidden()
                .scaleEffect(0.9)
            Spacer()
            Button {
                selectedDate = Calendar.current.date(byAdding: .day, value: 1, to: selectedDate) ?? selectedDate
            } label: {
                Image(systemName: "chevron.right")
                    .font(.subheadline)
                    .foregroundColor(.accentColor)
                    .frame(width: 30, height: 30)
                    .background(Color(.secondarySystemBackground))
                    .clipShape(Circle())
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private var totalCard: some View {
        VStack(spacing: 0) {
            Text("¥ \(Money.yuan(totalCents))")
                .font(.system(size: 34, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundColor(.primary)
            Text("总余额")
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(
            LinearGradient(
                colors: [Color.accentColor.opacity(0.15), Color.accentColor.opacity(0.05)],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var overviewCard: some View {
        Button {
            showOverviewSheet = true
        } label: {
            HStack {
                Image(systemName: "chart.bar.xaxis")
                    .font(.footnote)
                    .foregroundColor(.accentColor)
                Text("每日余额总览")
                    .font(.footnote.weight(.medium))
                    .foregroundColor(.primary)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            .padding(.vertical, 10)
            .padding(.horizontal, 12)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var accountList: some View {
        VStack(spacing: 6) {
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
}

/// 单个账户卡片（紧凑单行）
struct AccountRow: View {
    let account: Account
    let cents: Int64?

    var body: some View {
        HStack(spacing: 10) {
            Circle()
                .fill(Color(hex: account.colorHex).opacity(0.18))
                .frame(width: 30, height: 30)
                .overlay(
                    Text(String(account.name.prefix(1)))
                        .font(.footnote.weight(.medium))
                        .foregroundColor(Color(hex: account.colorHex))
                )
            Text(account.name)
                .font(.body)
                .lineLimit(1)
            if account.excludedFromTotal {
                Text("不计汇总")
                    .font(.caption2)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 1)
                    .background(Color.orange.opacity(0.15))
                    .foregroundColor(.orange)
                    .clipShape(Capsule())
            }
            Spacer()
            Text(cents == nil ? "—" : "¥ \(Money.yuan(cents!))")
                .font(.system(.subheadline, design: .rounded))
                .monospacedDigit()
                .foregroundColor(.primary)
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 12)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}