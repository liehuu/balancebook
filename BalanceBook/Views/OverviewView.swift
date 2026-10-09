import SwiftUI

/// 单日余额数据点（用于趋势图与明细列表）
struct DayPoint: Identifiable, Hashable {
    let date: Date
    let cents: Int64
    var id: Date { date }
}

/// 总览页：展示每天的余额（最新汇总 + 趋势图 + 统计 + 按日明细）
struct OverviewView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    /// 点击明细某天后的回调（返回首页并跳转到那天）
    var onPick: ((Date) -> Void)? = nil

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
                    statsCard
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
            Text("¥ \(Money.yuan(store.latestDayTotal()))")
                .font(.system(size: 36, weight: .bold, design: .rounded))
                .monospacedDigit()
            HStack(spacing: 4) {
                if let d = store.latestRecordedDate() {
                    Text("截至 \(shortDate(d))")
                }
                Text("· 共 \(points.count) 天记录")
            }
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
            HStack {
                Text("余额趋势")
                    .font(.headline)
                Spacer()
                if !points.isEmpty {
                    Text("\(shortDate(points.first!.date)) ~ \(shortDate(points.last!.date))")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
            if points.count >= 2 {
                ChartWithAxis(points: points)
                    .frame(height: 200)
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

    private var statsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("统计")
                .font(.headline)
            if points.isEmpty {
                Text("暂无数据")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            } else {
                let maxP = points.max(by: { $0.cents < $1.cents })
                let minP = points.min(by: { $0.cents < $1.cents })
                let total = Double(points.reduce(0) { $0 + $1.cents })
                let avg = (total / Double(points.count)).rounded()
                let first = points.first!.cents
                let last = points.last!.cents
                let delta = last - first

                // 近一年：距最新日期不超过 365 天（自然年近似）的点
                let lastDate = points.last!.date
                let yearAgo = Calendar.current.date(byAdding: .day, value: -365, to: lastDate) ?? lastDate
                let recent = points.filter { $0.date >= yearAgo }
                let recentAvg: Int64 = recent.isEmpty
                    ? 0
                    : Int64((Double(recent.reduce(0) { $0 + $1.cents }) / Double(recent.count)).rounded())

                VStack(spacing: 0) {
                    statRow(label: "最高余额", value: Money.yuan(maxP?.cents ?? 0), valueColor: .primary, caption: maxP.map { shortDate($0.date) } ?? "")
                    Divider()
                    statRow(label: "最低余额", value: Money.yuan(minP?.cents ?? 0), valueColor: .primary, caption: minP.map { shortDate($0.date) } ?? "")
                    Divider()
                    statRow(label: "平均余额", value: Money.yuan(Int64(avg)), valueColor: .primary, caption: "\(points.count) 天均值")
                    Divider()
                    statRow(label: "近一年平均", value: Money.yuan(recentAvg), valueColor: .primary, caption: recent.isEmpty ? "近一年无记录" : "近一年 \(recent.count) 天均值")
                    Divider()
                    statRow(
                        label: "区间涨跌",
                        value: "\(delta >= 0 ? "+" : "")\(Money.yuan(delta))",
                        valueColor: delta == 0 ? .primary : (delta > 0 ? .red : .green),
                        caption: "自首日至最新"
                    )
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func statRow(label: String, value: String, valueColor: Color, caption: String) -> some View {
        HStack {
            Text(label)
                .font(.subheadline)
                .foregroundColor(.secondary)
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text("¥ \(value)")
                    .font(.system(.subheadline, design: .rounded).weight(.semibold))
                    .monospacedDigit()
                    .foregroundColor(valueColor)
                Text(caption)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 8)
    }

    private var detailList: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("按日明细")
                    .font(.headline)
                Spacer()
                Text("点击可跳转")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            ForEach(descending) { p in
                let note = store.entry(on: p.date).note.trimmingCharacters(in: .whitespacesAndNewlines)
                Button {
                    onPick?(p.date)
                    dismiss()
                } label: {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(dayText(p.date))
                                .font(.body)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundColor(Color.secondary.opacity(0.6))
                            Text("¥ \(Money.yuan(p.cents))")
                                .font(.system(.headline, design: .rounded))
                                .monospacedDigit()
                        }
                        if !note.isEmpty {
                            Text(note)
                                .font(.caption2)
                                .foregroundColor(.orange)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    .padding(14)
                    .background(Color(.secondarySystemGroupedBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func dayText(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy年M月d日"
        f.locale = Locale(identifier: "zh_CN")
        return f.string(from: date)
    }

    private func shortDate(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy/M/d"
        f.locale = Locale(identifier: "zh_CN")
        return f.string(from: date)
    }
}

/// 带坐标轴的折线趋势图：Y 轴金额刻度 + X 轴日期 + 最高/最低点高亮
struct ChartWithAxis: View {
    let points: [DayPoint]

    var body: some View {
        GeometryReader { geo in
            chartContent(in: geo.size)
        }
    }

    private struct ChartMetrics {
        let minCents: Int64
        let maxCents: Int64
        let range: Double
        let plotLeft: Double
        let plotTop: Double
        let plotWidth: Double
        let plotHeight: Double

        func xPos(_ i: Int, count: Int) -> Double {
            count <= 1 ? plotLeft + plotWidth / 2
                       : plotLeft + plotWidth * Double(i) / Double(count - 1)
        }

        func yPos(_ cents: Int64) -> Double {
            plotTop + plotHeight - (Double(cents) - Double(minCents)) / range * plotHeight
        }
    }

    private func chartContent(in size: CGSize) -> some View {
        let n = points.count
        let minV = points.map(\.cents).min() ?? 0
        let maxV = points.map(\.cents).max() ?? 1
        let rawRange = Double(maxV - minV)
        // 上下各留 8% 余量，避免折线贴边
        let padRatio = 0.08
        let padValue = rawRange == 0 ? 1.0 : rawRange * padRatio
        let lo = Double(minV) - padValue
        let hi = Double(maxV) + padValue
        let range = max(hi - lo, 1.0)

        let axisW: Double = 52      // 左侧 Y 轴刻度标签区宽
        let topPad: Double = 8
        let bottomPad: Double = 24  // 底部 X 轴日期区

        let m = ChartMetrics(
            minCents: Int64(lo.rounded()),
            maxCents: Int64(hi.rounded()),
            range: range,
            plotLeft: axisW,
            plotTop: topPad,
            plotWidth: size.width - axisW,
            plotHeight: size.height - topPad - bottomPad
        )

        // 三个 Y 轴刻度（0%/50%/100% 位置）
        let gridCount = 3
        let gridValues: [Double] = (0..<gridCount).map { i in
            lo + range * Double(i) / Double(gridCount - 1)
        }

        let maxPoint = points.max(by: { $0.cents < $1.cents })
        let minPoint = points.min(by: { $0.cents < $1.cents })

        return ZStack {
            // Y 轴网格线 + 刻度标签
            ForEach(Array(gridValues.enumerated()), id: \.offset) { _, v in
                let y = m.yPos(Int64(v.rounded()))
                Path { p in
                    p.move(to: CGPoint(x: m.plotLeft, y: y))
                    p.addLine(to: CGPoint(x: m.plotLeft + m.plotWidth, y: y))
                }
                .stroke(Color(.separator).opacity(0.6), style: StrokeStyle(lineWidth: 0.5, dash: [4, 3]))

                Text(Money.shortYuan(Int64(v.rounded())))
                    .font(.system(size: 9))
                    .monospacedDigit()
                    .foregroundColor(.secondary)
                    .frame(width: axisW - 6, alignment: .trailing)
                    .position(x: (axisW - 6) / 2, y: y)
            }

            // 折线
            Path { p in
                for i in 0..<n {
                    let pt = CGPoint(x: m.xPos(i, count: n), y: m.yPos(points[i].cents))
                    if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
                }
            }
            .stroke(
                Color.accentColor,
                style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round)
            )

            // 数据点 + 最高/最低高亮
            ForEach(Array(points.enumerated()), id: \.element.id) { i, pt in
                let isMax = pt.cents == maxPoint?.cents
                let isMin = pt.cents == minPoint?.cents
                Circle()
                    .fill(isMax ? Color.red : (isMin ? Color.green : Color.accentColor))
                    .frame(width: isMax || isMin ? 9 : 6, height: isMax || isMin ? 9 : 6)
                    .position(x: m.xPos(i, count: n), y: m.yPos(pt.cents))
            }

            // 最高点标注
            if let mp = maxPoint, let idx = points.firstIndex(where: { $0.date == mp.date }) {
                pointLabel(mp.cents, at: m.xPos(idx, count: n), y: m.yPos(mp.cents), color: .red)
            }
            // 最低点标注
            if let lp = minPoint, let idx = points.firstIndex(where: { $0.date == lp.date }) {
                pointLabel(lp.cents, at: m.xPos(idx, count: n), y: m.yPos(lp.cents), color: .green)
            }

            // X 轴日期（首/中/末）
            xAxis(date: points.first!.date, x: m.xPos(0, count: n), bottomPad: bottomPad, size: size)
            if n > 1 {
                xAxis(date: points[n / 2].date, x: m.xPos(n / 2, count: n), bottomPad: bottomPad, size: size)
            }
            if n > 1 {
                xAxis(date: points.last!.date, x: m.xPos(n - 1, count: n), bottomPad: bottomPad, size: size)
            }
        }
    }

    private func pointLabel(_ cents: Int64, at x: Double, y: Double, color: Color) -> some View {
        Text(Money.shortYuan(cents))
            .font(.system(size: 9, weight: .semibold))
            .monospacedDigit()
            .foregroundColor(color)
            .padding(.horizontal, 4)
            .padding(.vertical, 2)
            .background(color.opacity(0.12))
            .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
            .position(x: x, y: y - 16)
    }

    private func xAxis(date: Date, x: Double, bottomPad: Double, size: CGSize) -> some View {
        Text(shortDate(date))
            .font(.system(size: 9))
            .foregroundColor(.secondary)
            .position(x: x, y: size.height - bottomPad / 2)
    }

    private func shortDate(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy/M/d"
        f.locale = Locale(identifier: "zh_CN")
        return f.string(from: date)
    }
}