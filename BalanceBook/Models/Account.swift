import Foundation

/// 一个银行/资金账户（如「工商银行」「微信零钱」「现金」等）
struct Account: Identifiable, Codable, Hashable {
    var id: UUID
    var name: String
    /// 卡片主色（十六进制，如 "#4A90D9"）
    var colorHex: String
    /// 排序权重，小的在前
    var sortIndex: Int

    init(id: UUID = UUID(), name: String, colorHex: String = "#4A90D9", sortIndex: Int = 0) {
        self.id = id
        self.name = name
        self.colorHex = colorHex
        self.sortIndex = sortIndex
    }
}