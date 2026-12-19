import SwiftUI

/// 玉米主题配色：深绿 + 玉米黄
enum Theme {
    static let deepGreen = Color(red: 0.11, green: 0.37, blue: 0.13)
    static let leafGreen = Color(red: 0.22, green: 0.56, blue: 0.24)
    static let cornYellow = Color(red: 0.98, green: 0.76, blue: 0.14)
    static let cornOrange = Color(red: 0.95, green: 0.55, blue: 0.10)
    static let creamBackground = Color(red: 0.99, green: 0.97, blue: 0.91)
    static let cardBackground = Color.white
    static let danger = Color(red: 0.85, green: 0.25, blue: 0.20)

    static let headerGradient = LinearGradient(
        colors: [deepGreen, leafGreen],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let cornGradient = LinearGradient(
        colors: [cornYellow, cornOrange],
        startPoint: .top,
        endPoint: .bottom
    )
}

// MARK: - 格式化工具

enum Fmt {
    /// ¥1,234.50
    static func money(_ value: Double) -> String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.minimumFractionDigits = 2
        f.maximumFractionDigits = 2
        let s = f.string(from: NSNumber(value: value)) ?? String(format: "%.2f", value)
        return "¥\(s)"
    }

    /// 斤数：整数不带小数，否则保留 1 位
    static func jin(_ value: Double) -> String {
        if value == value.rounded() {
            return "\(Int(value)) 斤"
        }
        return String(format: "%.1f 斤", value)
    }

    static func date(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "M月d日 HH:mm"
        return f.string(from: date)
    }

    static func day(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "yyyy年M月d日"
        return f.string(from: date)
    }
}

extension String {
    /// 把输入框文本解析成数字（支持空字符串返回 nil）
    var asDouble: Double? {
        let cleaned = trimmingCharacters(in: .whitespaces)
        if cleaned.isEmpty { return nil }
        return Double(cleaned)
    }
}
