import Foundation

/// 某一天各账户的余额快照。一天一条，`balances` 存「账户ID -> 金额(分)」。
struct BalanceEntry: Identifiable, Codable, Hashable {
    var id: UUID
    /// 日期唯一键，格式 yyyy-MM-dd
    var dateKey: String
    /// 账户ID -> 金额，单位：分（避免浮点误差）
    var balances: [UUID: Int64]
    /// 当天备注说明（可选，如「发了年终奖」「理财到期」）
    var note: String

    init(id: UUID = UUID(), date: Date, balances: [UUID: Int64] = [:], note: String = "") {
        self.id = id
        self.dateKey = Self.key(for: date)
        self.balances = balances
        self.note = note
    }

    enum CodingKeys: String, CodingKey {
        case id, dateKey, balances, note
    }

    /// 兼容旧版 JSON（缺少 note 字段的旧数据默认空串）
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        dateKey = try c.decode(String.self, forKey: .dateKey)
        balances = try c.decode([UUID: Int64].self, forKey: .balances)
        note = try c.decodeIfPresent(String.self, forKey: .note) ?? ""
    }

    /// Date -> "yyyy-MM-dd"
    static func key(for date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = .current
        return f.string(from: date)
    }

    /// "yyyy-MM-dd" -> Date（当天 0 点）
    static func date(from key: String) -> Date? {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = .current
        return f.date(from: key)
    }
}