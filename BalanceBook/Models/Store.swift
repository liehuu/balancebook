import Foundation
import SwiftUI

/// 全局数据仓库：负责账户与余额记录的增删改查与 JSON 持久化。
final class Store: ObservableObject {
    @Published private(set) var accounts: [Account] = []
    @Published private(set) var entries: [BalanceEntry] = []

    private let accountsURL: URL
    private let entriesURL: URL

    init() {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        accountsURL = dir.appendingPathComponent("accounts.json")
        entriesURL = dir.appendingPathComponent("entries.json")
        load()
        if accounts.isEmpty {
            seedDefaults()
        }
    }

    // MARK: - 持久化

    private func load() {
        if let data = try? Data(contentsOf: accountsURL),
           let decoded = try? JSONDecoder().decode([Account].self, from: data) {
            accounts = decoded
        }
        if let data = try? Data(contentsOf: entriesURL),
           let decoded = try? JSONDecoder().decode([BalanceEntry].self, from: data) {
            entries = decoded
        }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(accounts) {
            try? data.write(to: accountsURL, options: .atomic)
        }
        if let data = try? JSONEncoder().encode(entries) {
            try? data.write(to: entriesURL, options: .atomic)
        }
    }

    private func seedDefaults() {
        accounts = [
            Account(name: "工商银行", colorHex: "#E4572E"),
            Account(name: "微信零钱", colorHex: "#2E9E5B"),
            Account(name: "支付宝", colorHex: "#1677FF"),
            Account(name: "现金", colorHex: "#8A6D3B"),
        ]
        save()
    }

    // MARK: - 账户

    func addAccount(name: String, colorHex: String, excludedFromTotal: Bool = false) {
        let acc = Account(name: name, colorHex: colorHex, sortIndex: accounts.count, excludedFromTotal: excludedFromTotal)
        accounts.append(acc)
        save()
    }

    func renameAccount(_ account: Account, to name: String) {
        guard let idx = accounts.firstIndex(where: { $0.id == account.id }) else { return }
        accounts[idx].name = name
        save()
    }

    /// 更新账户的名称与颜色
    func updateAccount(_ account: Account, name: String, colorHex: String) {
        guard let idx = accounts.firstIndex(where: { $0.id == account.id }) else { return }
        accounts[idx].name = name
        accounts[idx].colorHex = colorHex
        save()
    }

    /// 切换「是否参与汇总」
    func toggleExcluded(_ account: Account) {
        guard let idx = accounts.firstIndex(where: { $0.id == account.id }) else { return }
        accounts[idx].excludedFromTotal.toggle()
        save()
    }

    /// 某账户是否不参与汇总
    func isExcluded(_ accountID: UUID) -> Bool {
        accounts.first(where: { $0.id == accountID })?.excludedFromTotal ?? false
    }

    func deleteAccount(_ account: Account) {
        accounts.removeAll { $0.id == account.id }
        // 同步从所有记录里剔除该账户余额
        for i in entries.indices {
            entries[i].balances.removeValue(forKey: account.id)
        }
        save()
    }

    func account(_ id: UUID) -> Account? {
        accounts.first { $0.id == id }
    }

    /// 拖动重排账户顺序（source -> destination 语义与 SwiftUI .onMove 一致）
    func moveAccount(fromOffsets source: IndexSet, toOffset destination: Int) {
        var sorted = accounts.sorted(by: { $0.sortIndex < $1.sortIndex })
        sorted.move(fromOffsets: source, toOffset: destination)
        for (i, acc) in sorted.enumerated() {
            if let idx = accounts.firstIndex(where: { $0.id == acc.id }) {
                accounts[idx].sortIndex = i
            }
        }
        save()
    }

    // MARK: - 余额记录

    /// 获取某天的记录，不存在则新建（但不落盘，调用方修改后需 save）。
    func entry(on date: Date) -> BalanceEntry {
        let key = BalanceEntry.key(for: date)
        if let found = entries.first(where: { $0.dateKey == key }) {
            return found
        }
        return BalanceEntry(date: date, balances: [:])
    }

    /// 判断某天是否已有真实保存的记录
    func hasEntry(on date: Date) -> Bool {
        let key = BalanceEntry.key(for: date)
        return entries.contains { $0.dateKey == key }
    }

    /// 设置某天某账户的余额（分为单位）。金额为 0 时移除该账户记录，避免产生 0 值冗余。
    func setBalance(accountID: UUID, cents: Int64, on date: Date) {
        let key = BalanceEntry.key(for: date)
        if let idx = entries.firstIndex(where: { $0.dateKey == key }) {
            if cents == 0 {
                entries[idx].balances.removeValue(forKey: accountID)
            } else {
                entries[idx].balances[accountID] = cents
            }
            // 若设置后该天已无任何余额且无备注，则移除整条空记录
            if entries[idx].balances.isEmpty && entries[idx].note.isEmpty {
                entries.remove(at: idx)
            }
        } else if cents != 0 {
            var e = BalanceEntry(date: date)
            e.balances[accountID] = cents
            entries.append(e)
        }
        save()
    }

    /// 删除某天的整条记录
    func deleteEntry(on date: Date) {
        let key = BalanceEntry.key(for: date)
        entries.removeAll { $0.dateKey == key }
        save()
    }

    /// 设置某天的备注说明（若备注为空且该天无任何余额，则删除整条空记录）
    func setNote(_ note: String, on date: Date) {
        let key = BalanceEntry.key(for: date)
        let trimmed = note.trimmingCharacters(in: .whitespacesAndNewlines)
        if let idx = entries.firstIndex(where: { $0.dateKey == key }) {
            entries[idx].note = trimmed
            // 备注和余额都为空时，移除这条无意义的空记录
            if trimmed.isEmpty && entries[idx].balances.isEmpty {
                entries.remove(at: idx)
            }
        } else if !trimmed.isEmpty {
            var e = BalanceEntry(date: date)
            e.note = trimmed
            entries.append(e)
        }
        save()
    }

    /// 升序的所有有记录日期
    func recordedDatesAscending() -> [Date] {
        recordedDates().sorted(by: { $0 < $1 })
    }

    /// 在给定日期之前，最近的一个「有数据」的日期（不含当天），无则 nil
    func previousRecordedDate(before date: Date) -> Date? {
        recordedDatesAscending()
            .filter { $0 < date }
            .last
    }

    /// 在给定日期之后，最近的一个「有数据」的日期（不含当天），无则 nil
    func nextRecordedDate(after date: Date) -> Date? {
        recordedDatesAscending()
            .filter { $0 > date }
            .first
    }

    /// 复制某天的全部余额明细到另一天。
    /// 合并语义：源日期有的账户以源值为准覆盖；目标日期原本有但源没有的账户保留。
    func copyEntry(from source: Date, to target: Date) {
        let src = entry(on: source)
        guard !src.balances.isEmpty else { return }
        let tKey = BalanceEntry.key(for: target)
        if let idx = entries.firstIndex(where: { $0.dateKey == tKey }) {
            for (k, v) in src.balances {
                entries[idx].balances[k] = v
            }
        } else {
            var e = BalanceEntry(date: target)
            e.balances = src.balances
            entries.append(e)
        }
        save()
    }

    /// 某天参与汇总的余额总和（分），排除「不参与汇总」的账户
    func total(centsByAccount: [UUID: Int64]) -> Int64 {
        var sum: Int64 = 0
        for (id, cents) in centsByAccount {
            if !isExcluded(id) {
                sum += cents
            }
        }
        return sum
    }

    /// 某天某账户的余额（分），未填则返回 nil
    func balance(accountID: UUID, centsByAccount: [UUID: Int64]) -> Int64? {
        centsByAccount[accountID]
    }

    /// 所有有记录的日期（降序），用于历史列表
    func recordedDates() -> [Date] {
        entries
            .compactMap { BalanceEntry.date(from: $0.dateKey) }
            .sorted(by: { $0 > $1 })
    }

    /// 某账户最近一次记录的余额（分），无记录返回 nil
    func latestBalance(for accountID: UUID) -> Int64? {
        let keys = entries
            .filter { $0.balances[accountID] != nil }
            .map { $0.dateKey }
        guard let maxKey = keys.max() else { return nil }
        return entries.first(where: { $0.dateKey == maxKey })?.balances[accountID]
    }

    /// 全量合计：每个参与汇总的账户取最新余额求和
    func grandTotal() -> Int64 {
        accounts.reduce(0) { sum, acc in
            if acc.excludedFromTotal { return sum }
            return sum + (latestBalance(for: acc.id) ?? 0)
        }
    }

    /// 最近一个记账日当天的总余额（分）。无记录返回 0。
    /// 与 grandTotal（各账户最新值求和，可能是净资产/负数）不同，
    /// 这里取「金额最近的某一天」那一整天的余额汇总，贴合「最新总余额」字面含义。
    func latestDayTotal() -> Int64 {
        guard let latestDate = recordedDatesAscending().last else { return 0 }
        let key = BalanceEntry.key(for: latestDate)
        guard let idx = entries.firstIndex(where: { $0.dateKey == key }) else { return 0 }
        return total(centsByAccount: entries[idx].balances)
    }

    /// 最近一个记账日（无记录返回 nil），供总览页展示「截至哪天」
    func latestRecordedDate() -> Date? {
        recordedDatesAscending().last
    }

    /// 生成可导出的纯文本账本（按日期升序，含各账户与每日合计、各账户最新余额与全量合计）
    func exportText() -> String {
        var lines: [String] = []
        let sep = String(repeating: "=", count: 42)

        let timeFmt = DateFormatter()
        timeFmt.dateFormat = "yyyy-MM-dd HH:mm:ss"
        timeFmt.locale = Locale(identifier: "zh_CN")

        lines.append("余额记账 · 数据导出")
        lines.append("导出时间：\(timeFmt.string(from: Date()))")
        lines.append("账户数：\(accounts.count)")
        lines.append(sep)

        let sortedAccounts = accounts.sorted { $0.sortIndex < $1.sortIndex }
        let dates = recordedDates().sorted(by: { $0 < $1 })

        if dates.isEmpty {
            lines.append("（暂无任何记账记录）")
        }

        for date in dates {
            let e = entry(on: date)
            lines.append("")
            lines.append("【\(BalanceEntry.key(for: date))】")
            for acc in sortedAccounts {
                if let cents = e.balances[acc.id] {
                    let flag = acc.excludedFromTotal ? "（不计入汇总）" : ""
                    lines.append("  \(acc.name)：\(Money.yuan(cents)) 元\(flag)")
                }
            }
            lines.append("  当日合计：\(Money.yuan(total(centsByAccount: e.balances))) 元")
            let note = e.note.trimmingCharacters(in: .whitespacesAndNewlines)
            if !note.isEmpty {
                lines.append("  备注：\(note)")
            }
        }

        lines.append("")
        lines.append(sep)
        lines.append("各账户最新余额：")
        for acc in sortedAccounts {
            if let latest = latestBalance(for: acc.id) {
                let flag = acc.excludedFromTotal ? "（不计入汇总）" : ""
                lines.append("  \(acc.name)：\(Money.yuan(latest)) 元\(flag)")
            }
        }
        lines.append("")
        lines.append("全量合计：\(Money.yuan(grandTotal())) 元")
        lines.append(sep)

        return lines.joined(separator: "\n")
    }

    // MARK: - 备份与恢复（JSON）

    /// 导出完整备份（含账户元数据与全部余额记录）
    func backupData() -> Data? {
        let backup = Backup(accounts: accounts, entries: entries)
        return try? JSONEncoder().encode(backup)
    }

    /// 解析备份：返回解析出的账户与记录（不落盘，用于导入前预览）
    func previewBackup(from data: Data) -> (accounts: [Account], entries: [BalanceEntry])? {
        guard let backup = try? JSONDecoder().decode(Backup.self, from: data) else { return nil }
        return (backup.accounts, backup.entries)
    }

    /// 用给定数据整体覆盖当前数据
    func restore(accounts: [Account], entries: [BalanceEntry]) {
        self.accounts = accounts
        self.entries = entries
        save()
    }
}

// MARK: - 备份容器
struct Backup: Codable {
    var accounts: [Account]
    var entries: [BalanceEntry]
}

// MARK: - 颜色工具
extension Color {
    init(hex: String) {
        let s = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var value: UInt64 = 0
        Scanner(string: s).scanHexInt64(&value)
        let r, g, b: Double
        if s.count == 6 {
            r = Double((value >> 16) & 0xFF) / 255
            g = Double((value >> 8) & 0xFF) / 255
            b = Double(value & 0xFF) / 255
        } else {
            r = 1; g = 1; b = 1
        }
        self.init(red: r, green: g, blue: b)
    }
}