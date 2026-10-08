import Foundation

/// 一个银行/资金账户（如「工商银行」「微信零钱」「现金」等）
struct Account: Identifiable, Codable, Hashable {
    var id: UUID
    var name: String
    /// 卡片主色（十六进制，如 "#4A90D9"）
    var colorHex: String
    /// 排序权重，小的在前
    var sortIndex: Int
    /// 是否不参与汇总（如备用账户、代管账户）
    var excludedFromTotal: Bool

    init(id: UUID = UUID(), name: String, colorHex: String = "#4A90D9", sortIndex: Int = 0, excludedFromTotal: Bool = false) {
        self.id = id
        self.name = name
        self.colorHex = colorHex
        self.sortIndex = sortIndex
        self.excludedFromTotal = excludedFromTotal
    }

    enum CodingKeys: String, CodingKey {
        case id, name, colorHex, sortIndex, excludedFromTotal
    }

    /// 兼容旧版 JSON（缺少 excludedFromTotal 字段的旧数据默认 false）
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        colorHex = try c.decode(String.self, forKey: .colorHex)
        sortIndex = try c.decode(Int.self, forKey: .sortIndex)
        excludedFromTotal = try c.decodeIfPresent(Bool.self, forKey: .excludedFromTotal) ?? false
    }
}