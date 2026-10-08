import SwiftUI

/// 单日余额数据点（用于趋势图与明细列表）
struct DayPoint: Identifiable {
    let date: Date
    let cents: Int64
    var id: Date { date }
}

/// 总览页：展示每天的余额（最新汇总 + 趋势图 + 按日明细）
struct OverviewView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss

    /// 按日期升序的点列
    private var points: [DayPoint] {
        store.recordedDates()
            .sorted(by: { $0 < $1 })
            .map { DayPoint(date: $0, cents: store.total(centsByAccount: store.entry(on: $0).balances)) }
    }

    /// 按日期降序（明细列表用）
    private var descending: [DayPoint] {
        points.sorted(by: { $0.date > $1.date })
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    summaryCard
                    chartCard
                    detailList
                }
                .padding(16)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("每日余额总览")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }

    // MARK: - 子视图

    private var summaryCard: some View {
        VStack(spacing: 8) {
            Text("最新总余额")
                .font(.subheadline)
                .foregroundColor(.secondary)
            Text("¥ \(Money.yuan(store.grandTotal()))")
                .font(.system(size: 36, weight: .bold, design: .rounded))
                .monospacedDigit()
            Text("共 \(points.count) 天记录")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
        .background(
            LinearGradient(
                colors: [Color.accentColor.opacity(0.15), Color.accentColor.opacity(0.05)],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var chartCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("余额趋势")
                .font(.headline)
            if points.count >= 2 {
                TrendChart(points: points)
                    .frame(height: 180)
            } else {
                Text(points.count == 1 ? "仅有 1 天记录，暂无法绘制趋势" : "暂无记账记录")
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 100)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var detailList: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("按日明细")
                .font(.headline)
            ForEach(descending) { p in
                HStack {
                    Text(dayText(p.date))
                        .font(.body)
                    Spacer()
                    Text("¥ \(Money.yuan(p.cents))")
                        .font(.system(.headline, design: .rounded))
                        .monospacedDigit()
                }
                .padding(14)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func dayText(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy年M月d日 EEEE"
        f.locale = Locale(identifier: "zh_CN")
        return f.string(from: date)
    }
}

/// 纯 SwiftUI 折线趋势图（无第三方依赖）
struct TrendChart: View {
    let points: [DayPoint]

    var body: some View {
        let minV = Double(points.map(\.cents).min() ?? 0)
        let maxV = Double(points.map(\.cents).max() ?? 1)
        let range = max(maxV - minV, 1)

        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let n = points.count
            let pad: Double = 12

            func xPos(_ i: Int) -> Double {
                n == 1 ? w / 2 : (w - pad * 2) * Double(i) / Double(n - 1) + pad
            }
            func yPos(_ cents: Int64) -> Double {
                h - pad - (Double(cents) - minV) / range * (h - pad * 2)
            }

            ZStack {
                Path { path in
                    for i in 0..<n {
                        let pt = CGPoint(x: xPos(i), y: yPos(points[i].cents))
                        if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
                    }
                }
                .stroke(
                    Color.accentColor,
                    style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round)
                )

                ForEach(0..<n, id: \.self) { i in
                    Circle()
                        .fill(Color.accentColor)
                        .frame(width: 7, height: 7)
                        .position(x: xPos(i), y: yPos(points[i].cents))
                }
            }
        }
    }
}