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

    func addAccount(name: String, colorHex: String) {
        let acc = Account(name: name, colorHex: colorHex, sortIndex: accounts.count)
        accounts.append(acc)
        save()
    }

    func renameAccount(_ account: Account, to name: String) {
        guard let idx = accounts.firstIndex(where: { $0.id == account.id }) else { return }
        accounts[idx].name = name
        save()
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

    /// 设置某天某账户的余额（分为单位）
    func setBalance(accountID: UUID, cents: Int64, on date: Date) {
        let key = BalanceEntry.key(for: date)
        if let idx = entries.firstIndex(where: { $0.dateKey == key }) {
            entries[idx].balances[accountID] = cents
        } else {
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

    /// 某天已填写的余额总和（分）
    func total(centsByAccount: [UUID: Int64]) -> Int64 {
        centsByAccount.values.reduce(0, +)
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