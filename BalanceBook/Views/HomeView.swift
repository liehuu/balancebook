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
    @State private var showExportMenu = false
    @State private var showImport = false
    @State private var importPreview: ImportPreview?
    @State private var importError = false
    @AppStorage("showOnlyAccountsWithBalance") private var onlyWithBalance = false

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
                    noteCard
                    accountList
                    entryButton
                }
                .padding(.horizontal, 12)
                .padding(.bottom, 12)
            }
            .background(Color(.systemGroupedBackground))
            .simultaneousGesture(
                DragGesture(minimumDistance: 30)
                    .onEnded { value in
                        let dx = value.translation.width
                        if dx < -60 {
                            // 左滑 → 下一天（历史上有数据的）
                            if let next = store.nextRecordedDate(after: selectedDate) {
                                selectedDate = next
                            }
                        } else if dx > 60 {
                            // 右滑 → 上一天
                            if let prev = store.previousRecordedDate(before: selectedDate) {
                                selectedDate = prev
                            }
                        }
                    }
            )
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
                        importData()
                    } label: {
                        Image(systemName: "square.and.arrow.down")
                    }
                    Button {
                        showExportMenu = true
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
                OverviewView(onPick: { date in
                    selectedDate = date
                })
                .environmentObject(store)
            }
            .sheet(isPresented: $showExport) {
                if let url = exportURL {
                    ShareSheet(items: [url])
                }
            }
            .sheet(isPresented: $showImport) {
                DocumentPicker(onPick: handleImportedFile)
            }
            .sheet(item: $importPreview) { preview in
                ImportConfirmSheet(accounts: preview.accounts, entries: preview.entries)
                    .environmentObject(store)
            }
            .alert("导入失败", isPresented: $importError) {
                Button("好", role: .cancel) {}
            } message: {
                Text("文件格式无法识别，请选择本应用导出的备份文件。")
            }
            .confirmationDialog("选择导出格式", isPresented: $showExportMenu, titleVisibility: .visible) {
                Button("导出报表（TXT，可阅读）") { exportTxt() }
                Button("导出备份（JSON，可导入恢复）") { exportData() }
                Button("取消", role: .cancel) {}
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
            DatePicker("", selection: $selectedDate, displayedComponents: .date)
                .labelsHidden()
                .scaleEffect(0.9)
                .frame(maxWidth: .infinity)
            if !Calendar.current.isDateInToday(selectedDate) {
                Button {
                    selectedDate = Date()
                } label: {
                    Text("今天")
                        .font(.footnote.weight(.semibold))
                        .foregroundColor(.white)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Color.accentColor)
                        .clipShape(Capsule())
                }
            }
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

    @ViewBuilder
    private var noteCard: some View {
        let note = todayEntry.note.trimmingCharacters(in: .whitespacesAndNewlines)
        if !note.isEmpty {
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "square.and.pencil")
                    .font(.footnote)
                    .foregroundColor(.orange)
                    .padding(.top, 1)
                Text(note)
                    .font(.footnote)
                    .foregroundColor(.primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(12)
            .background(Color.orange.opacity(0.10))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
    }

    private var accountList: some View {
        let sorted = store.accounts.sorted(by: { $0.sortIndex < $1.sortIndex })
        let shown = onlyWithBalance
            ? sorted.filter { let c = todayEntry.balances[$0.id]; return c != nil && c != 0 }
            : sorted
        return VStack(spacing: 6) {
            if shown.isEmpty {
                Text(onlyWithBalance ? "当天暂无余额记录" : "暂无账户")
                    .font(.footnote)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 20)
            } else {
                ForEach(shown) { account in
                    AccountRow(account: account, cents: todayEntry.balances[account.id])
                }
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

    // MARK: - 导出 / 导入

    private func exportTxt() {
        let text = store.exportText()
        let timeFmt = DateFormatter()
        timeFmt.dateFormat = "yyyyMMdd-HHmmss"
        let stamp = timeFmt.string(from: Date())
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("余额记账报表-\(stamp).txt")
        do {
            try text.write(to: url, atomically: true, encoding: .utf8)
            exportURL = url
            showExport = true
        } catch {
            // 忽略
        }
    }

    private func exportData() {
        guard let data = store.backupData() else { return }
        let timeFmt = DateFormatter()
        timeFmt.dateFormat = "yyyyMMdd-HHmmss"
        let stamp = timeFmt.string(from: Date())
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("余额记账备份-\(stamp).json")
        do {
            try data.write(to: url, options: .atomic)
            exportURL = url
            showExport = true
        } catch {
            // 忽略
        }
    }

    private func importData() {
        showImport = true
    }

    private func handleImportedFile(_ url: URL) {
        _ = url.startAccessingSecurityScopedResource()
        defer { url.stopAccessingSecurityScopedResource() }

        guard let data = try? Data(contentsOf: url),
              let preview = store.previewBackup(from: data) else {
            importError = true
            return
        }
        // 数据已完整封装进 item（.sheet(item:) 以闭包参数传入，不依赖外部 @State 提交时机）。
        let p = ImportPreview(accounts: preview.accounts, entries: preview.entries)
        // 先关闭文件选择器，等其过渡完成再呈现确认页，避免两个 sheet 同时竞争。
        showImport = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            importPreview = p
        }
    }
}

/// 导入预览数据载体：既承载「是否显示确认页」，也承载「要显示的内容」，
/// 用 `.sheet(item:)` 让数据作为闭包参数传入，从根本上避免 sheet 呈现与 @State 提交的时序竞争。
struct ImportPreview: Identifiable {
    let id = UUID()
    let accounts: [Account]
    let entries: [BalanceEntry]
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
                .truncationMode(.tail)
                .frame(maxWidth: .infinity, alignment: .leading)
            Spacer(minLength: 8)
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
            Text(cents == nil ? "—" : "¥ \(Money.yuan(cents!))")
                .font(.system(.subheadline, design: .rounded))
                .monospacedDigit()
                .foregroundColor(.primary)
                .lineLimit(1)
                .fixedSize()
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 12)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}