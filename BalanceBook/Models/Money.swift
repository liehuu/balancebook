import Foundation

/// 金额工具：统一用「分」(Int64) 存储，展示时格式化为元。
enum Money {
    /// 分 -> 元字符串，如 123456 -> "1,234.56"
    static func yuan(_ cents: Int64) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = 2
        formatter.maximumFractionDigits = 2
        formatter.groupingSeparator = ","
        let value = Double(cents) / 100.0
        return formatter.string(from: NSNumber(value: value)) ?? "0.00"
    }

    /// 元(字符串) -> 分，容错处理非法输入与空串；支持负数（信用卡欠款）
    static func parseYuan(_ text: String) -> Int64 {
        let cleaned = text
            .replacingOccurrences(of: ",", with: "")
            .replacingOccurrences(of: "¥", with: "")
            .replacingOccurrences(of: "￥", with: "")
            .trimmingCharacters(in: .whitespaces)
        guard !cleaned.isEmpty, let value = Double(cleaned) else { return 0 }
        return Int64((value * 100).rounded())
    }
}