//
//  SolarSystemUIView.swift
//  SolarMonitor
//
//  Created by Eric Vickery on 4/2/20.
//  Copyright © 2020 Eric Vickery. All rights reserved.
//

import SwiftUI

struct SolarSystemUIView: View {
    @ObservedObject var device: BaseDevice

    // The details pages and the House section show more columns as the screen gets wider
    private let minColumnWidth: CGFloat = 300

    var body: some View {
        VStack(spacing: 0) {
            sections

            // Outside the pages and the scrolling, so it is always at the bottom of the screen
            ValueRow(title: "Last Published Time", value: ValueFormat.text(device.lastPublishedTime))
                .padding(.vertical, 4)
        }
    }

    private var sections: some View {
        GeometryReader { geometry in
            let visibleColumns = max(1, Int(geometry.size.width / minColumnWidth))

            ScrollView {
                VStack(spacing: 8) {
                    PagedColumns(pages: solarPages(visibleColumns: visibleColumns), pinsFirstColumn: visibleColumns > 1)
                        .id("solar \(visibleColumns)")     // Starts over when a resize changes the page layout
                    PagedColumns(pages: housePages(visibleColumns: visibleColumns))
                        .id("house \(visibleColumns)")
                }
                .environment(\.rowFont, rowFont(height: geometry.size.height))
                .frame(maxWidth: .infinity, minHeight: geometry.size.height)
            }
        }
    }

    // Shrinks the rows on a short screen so that both sections fit without scrolling
    private func rowFont(height: CGFloat) -> Font {
        let rows: CGFloat = 28          // Rows in the Solar and House columns together
        let otherHeight: CGFloat = 130  // Titles, page dots and gaps
        let size = ((height - otherHeight) / rows - 1) / 1.2
        let standardSize = UIFont.preferredFont(forTextStyle: .headline).pointSize

        return size < standardSize ? .system(size: max(size, 11), weight: .semibold) : .headline
    }

    // The first page is the Solar column alone. Everything else about solar is a swipe away.
    // On a wide screen the Solar column stays on the left, so the other pages leave room for it
    private func solarPages(visibleColumns: Int) -> [[AnyView]] {
        let details = MQTTDevice.detailColumns.map { sections in
            AnyView(DetailsUIView(device: device, sections: sections))
        }

        if visibleColumns == 1
        {
            return [[AnyView(solarColumn)]] + pages(of: details, visibleColumns: visibleColumns)
        }

        let room = AnyView(Color.clear.frame(height: 0))
        return [[AnyView(solarColumn)]] + pages(of: details, visibleColumns: visibleColumns - 1).map { [room] + $0 }
    }

    // The first page is the House column alone, with the other circuits a swipe away
    private func housePages(visibleColumns: Int) -> [[AnyView]] {
        let circuits = MQTTDevice.houseDetailColumns.map { sections in
            AnyView(DetailsUIView(device: device, sections: sections))
        }
        let openEVSE = MQTTDevice.openEVSEColumns.map { sections in
            AnyView(DetailsUIView(device: device, sections: sections))
        }

        // OpenEVSE starts on a page of its own
        return [[AnyView(houseColumn)]]
            + pages(of: circuits, visibleColumns: visibleColumns)
            + pages(of: openEVSE, visibleColumns: visibleColumns)
    }

    // Splits columns into pages, filling out the last page so that its columns line up with the others
    private func pages(of columns: [AnyView], visibleColumns: Int) -> [[AnyView]] {
        let perPage = min(visibleColumns, columns.count)

        return stride(from: 0, to: columns.count, by: perPage).map { first in
            let page = Array(columns[first..<min(first + perPage, columns.count)])
            return page + Array(repeating: AnyView(Color.clear.frame(height: 0)), count: perPage - page.count)
        }
    }

    private var solarColumn: some View {
        VStack(spacing: 1) {
            Text(device.getName())
                .font(.largeTitle)
                .bold()
            ValueRow(title: "Available Solar", value: ValueFormat.number(device.availableSolarPower, unit: "W"))
            ValueRow(title: "Solar Harvest", value: ValueFormat.number(device.currentSolarPower, unit: "W"))
            ValueRow(title: "Load", value: ValueFormat.number(device.currentLoadPower, unit: "W"))
            ValueRow(title: "Battery Voltage", value: ValueFormat.number(device.batteryVoltage, unit: "V"))
            ValueRow(title: "Battery SOC", value: ValueFormat.number(device.batterySOC, unit: "%"))
            ValueRow(title: "Battery Amps", value: ValueFormat.number(device.batteryAmps, unit: "A"))
            ValueRow(title: "Battery Power", value: ValueFormat.number(device.batteryPower, unit: "W"))
            ValueRow(title: "Battery Temperature", value: ValueFormat.temperature(celsius: device.batteryTempC, fahrenheit: device.batteryTempF))
            ValueRow(title: "Charger State", value: ValueFormat.text(device.chargerState))
            ValueRow(title: "Last Absorption Exit", value: ValueFormat.timestamp(device.lastAbsorptionExitTime))
        }
    }

    private var houseColumn: some View {
        VStack(spacing: 1) {
            Text("House")
                .font(.largeTitle)
                .bold()
            ValueRow(title: "EV Charger", value: ValueFormat.number(device.evCharger, unit: "W"))
            ValueRow(title: "Well Pump", value: ValueFormat.number(device.wellPump, unit: "W"))
            ValueRow(title: "Shop 120", value: ValueFormat.number(device.southAndWest120, unit: "W"))
            ValueRow(title: "Shop 240", value: ValueFormat.number(device.southAndWest240, unit: "W"))
            ValueRow(title: "Wet Wall", value: ValueFormat.number(device.wetWall, unit: "W"))
            ValueRow(title: "Air Compressor", value: ValueFormat.number(device.airCompressor, unit: "W"))
            ValueRow(title: "Welder", value: ValueFormat.number(device.welder, unit: "W"))
            ValueRow(title: "Dust Collector", value: ValueFormat.number(device.dustCollector, unit: "W"))
            ValueRow(title: "Kitchen West Plugs", value: ValueFormat.number(device.kitchenWestWallPlugs, unit: "W"))
            ValueRow(title: "Kitchen South Plugs", value: ValueFormat.number(device.kitchenSouthWallPlugs, unit: "W"))
            ValueRow(title: "Stove/Dishwasher", value: ValueFormat.number(device.stoveDishwasher, unit: "W"))
            ValueRow(title: "LR Pellet & TV", value: ValueFormat.number(device.livingRoomPelletAndTV, unit: "W"))
            ValueRow(title: "Kate's Office", value: ValueFormat.number(device.kateOffice, unit: "W"))
            ValueRow(title: "Eric's Office", value: ValueFormat.number(device.ericOffice, unit: "W"))
            ValueRow(title: "Master Bedroom", value: ValueFormat.number(device.masterBedroom, unit: "W"))
            ValueRow(title: "Master Bath & Pellet", value: ValueFormat.number(device.masterBathAndPellet, unit: "W"))
            ValueRow(title: "Solar Room Temp", value: ValueFormat.temperature(celsius: device.solarRoomTempC, fahrenheit: device.solarRoomTempF))
            ValueRow(title: "Utility Room Temp", value: ValueFormat.temperature(celsius: device.utilityRoomTempC, fahrenheit: device.utilityRoomTempF))
        }
    }
}

// Pages of side by side columns, with page dots when there is more than one page
struct PagedColumns: View {
    let pages: [[AnyView]]
    // Keeps the first page's column on the left while the other pages swipe past beside it.
    // Those pages must start with an empty column to make room for it
    var pinsFirstColumn = false

    @State private var currentPage: Int? = 0
    @State private var scrolled: CGFloat = 0    // How far the pages have been swiped, in points

    private let columnSpacing: CGFloat = 12
    private let pagePadding: CGFloat = 6
    private let scrollSpace = "pages"

    var body: some View {
        VStack(spacing: 0) {
            ScrollView(.horizontal) {
                HStack(alignment: .top, spacing: 0) {
                    ForEach(pages.indices, id: \.self) { page in
                        HStack(alignment: .top, spacing: columnSpacing) {
                            ForEach(pages[page].indices, id: \.self) { column in
                                pages[page][column]
                                    .frame(maxWidth: .infinity)
                                    // The pinned column is drawn over the pages, this copy only holds its space
                                    .opacity(pinsFirstColumn && page == 0 ? 0 : 1)
                                    .accessibilityHidden(pinsFirstColumn && page == 0)
                            }
                        }
                        .padding(.horizontal, pagePadding)
                        .containerRelativeFrame(.horizontal)
                        .background {
                            if page == 0
                            {
                                scrollReader
                            }
                        }
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.paging)
            .scrollPosition(id: $currentPage)
            .scrollIndicators(.never)   // .hidden still shows a scroll bar on the Mac
            .coordinateSpace(.named(scrollSpace))
            .overlay(alignment: .topLeading) {
                if pinsFirstColumn
                {
                    pinnedColumn
                }
            }

            if pages.count > 1
            {
                pageDots
            }
        }
    }

    // Follows the first page to find how far the pages have been swiped
    private var scrollReader: some View {
        GeometryReader { geometry in
            Color.clear
                .onChange(of: geometry.frame(in: .named(scrollSpace)).minX, initial: true) { _, x in
                    scrolled = -x
                }
        }
    }

    // Fills the first page, then narrows to the left column as the next page comes in
    private var pinnedColumn: some View {
        GeometryReader { geometry in
            let columns = CGFloat(pages.count > 1 ? pages[1].count : 1)
            let fullWidth = geometry.size.width - 2 * pagePadding
            let columnWidth = (fullWidth - (columns - 1) * columnSpacing) / columns
            let progress = min(max(scrolled / geometry.size.width, 0), 1)

            pages[0][0]
                .frame(width: fullWidth - progress * (fullWidth - columnWidth))
                .padding(.horizontal, pagePadding)
                .frame(maxHeight: .infinity, alignment: .top)
                .background(Color(.systemBackground))   // Later pages slide underneath
        }
        .allowsHitTesting(false)    // Swipes go through to the pages
    }

    private var pageDots: some View {
        HStack(spacing: 0) {
            ForEach(pages.indices, id: \.self) { page in
                Button {
                    withAnimation { currentPage = page }
                } label: {
                    Circle()
                        .fill(page == (currentPage ?? 0) ? Color.primary : Color.secondary.opacity(0.4))
                        .frame(width: 8, height: 8)
                        .padding(6)     // Easier to tap or click
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Page \(page + 1) of \(pages.count)")
            }
        }
    }
}

// The font for titles and values, set by the screen's height
private struct RowFontKey: EnvironmentKey
{
    static let defaultValue = Font.headline
}

extension EnvironmentValues
{
    var rowFont: Font
    {
        get { self[RowFontKey.self] }
        set { self[RowFontKey.self] = newValue }
    }
}

struct DetailsUIView: View {
    @ObservedObject var device: BaseDevice
    let sections: [DetailSection]

    @Environment(\.rowFont) private var rowFont

    var body: some View {
        VStack(spacing: 1) {
            ForEach(sections, id: \.title) { section in
                Text(section.title)
                    .font(.title2)
                    .bold()
                    .padding(.top, section.title == sections.first?.title ? 0 : 4)
                ForEach(section.fields, id: \.topic) { field in
                    row(field)
                }
            }
        }
    }

    @ViewBuilder private func row(_ field: DetailField) -> some View {
        if field.kind == .text
        {
            VStack {
                Text(field.title)
                Text(format(field))
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
                    .minimumScaleFactor(0.7)
            }
            .font(rowFont)
        }
        else
        {
            ValueRow(title: field.title, value: format(field))
        }
    }

    private func format(_ field: DetailField) -> String {
        let value = device.details[field.topic] ?? ""

        switch field.kind
        {
            case .plain:
                // OpenEVSE publishes false for a sensor it cannot read
                if value == "false" { return ValueFormat.missing }
                guard let number = Double(value) else { return ValueFormat.text(value) }
                return ValueFormat.number(String(number * field.scale), unit: field.unit)

            case .yesNo:
                guard let flag = Double(value) else { return ValueFormat.missing }
                return flag == 0 ? "No" : "Yes"

            case .state, .text:
                return ValueFormat.text(value)

            case .timestamp:
                return ValueFormat.timestamp(value)

            case .duration:
                return ValueFormat.duration(value)

            case .evseState:
                return ValueFormat.evseState(value)

            case .divertMode:
                guard let mode = Int(value) else { return ValueFormat.missing }
                return mode == 2 ? "Eco" : "Normal"
        }
    }
}

// A title and its value, meeting in the middle of the column
struct ValueRow: View {
    let title: String
    let value: String

    @Environment(\.rowFont) private var rowFont

    var body: some View {
        HStack(spacing: 12) {
            Text(title)
                .frame(minWidth: 0, maxWidth: .infinity, alignment: .trailing)
            Text(value)
                .monospacedDigit()
                .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
        }
        .font(rowFont)
        .lineLimit(1)
        .minimumScaleFactor(0.7)
    }
}

enum ValueFormat
{
    static let missing = "—"

    static func number(_ value: String, unit: String) -> String
    {
        guard let number = Double(value) else { return text(value) }

        switch unit
        {
            case "W", "VA", "dBm":
                return rounded(number, places: 0) + " " + unit

            case "V", "A", "Hz":
                return rounded(number, places: 2) + " " + unit

            case "kWh":
                return rounded(number, places: 1) + " " + unit

            case "%":
                return rounded(number, places: 0) + unit

            case "C", "F":
                // A missing sensor reads as absolute zero
                if number <= (unit == "C" ? -273 : -459) { return missing }
                return rounded(number, places: 1) + " °" + unit

            default:
                return rounded(number, places: 0)
        }
    }

    static func timestamp(_ value: String) -> String
    {
        guard let seconds = Double(value) else { return missing }
        if seconds <= 0 { return "Never" }
        return Date(timeIntervalSince1970: seconds)
            .formatted(.dateTime.month(.abbreviated).day().hour().minute())
    }

    static func duration(_ value: String) -> String
    {
        guard let seconds = Double(value).map({ Int($0) }) else { return missing }
        let days = seconds / 86400
        let hours = seconds % 86400 / 3600
        let minutes = seconds % 3600 / 60

        if days > 0 { return "\(days) d \(hours) h" }
        return hours > 0 ? "\(hours) h \(minutes) m" : "\(minutes) m"
    }

    static func evseState(_ value: String) -> String
    {
        guard let state = Int(value) else { return text(value) }
        let names = [0: "Starting", 1: "Not Connected", 2: "Connected", 3: "Charging",
                     4: "Vent Required", 5: "Diode Check Failed", 6: "GFCI Fault", 7: "No Ground",
                     8: "Stuck Relay", 9: "GFCI Test Failed", 10: "Over Temperature", 11: "Over Current",
                     254: "Sleeping", 255: "Disabled"]
        return names[state] ?? "Unknown (\(state))"
    }

    static func temperature(celsius: String, fahrenheit: String) -> String
    {
        let c = number(celsius, unit: "C")
        let f = number(fahrenheit, unit: "F")
        return c == missing && f == missing ? missing : c + " / " + f
    }

    // Turns names such as GATED_VOLTAGE into Gated Voltage wherever they appear
    static func text(_ value: String) -> String
    {
        if value.isEmpty { return missing }
        if value == "none" { return "None" }

        return value.replacing(#/[A-Z]+(_[A-Z]+)+|[A-Z]{4,}/#) { match in
            match.output.0.split(separator: "_")
                .map { ["EV", "SOC"].contains(String($0)) ? String($0) : $0.capitalized }
                .joined(separator: " ")
        }
    }

    private static func rounded(_ number: Double, places: Int) -> String
    {
        // Avoids showing -0
        let number = abs(number) < 0.5 * pow(10, Double(-places)) ? 0 : number
        return number.formatted(.number.precision(.fractionLength(places)))
    }
}

//struct SolarSystemUIView_Previews: PreviewProvider {
//    static var baseDevice = BaseDevice.loadFromFile(deviceName: "Combox", testMode: true)
//    static var previews: some View {
//        SolarSystemUIView(device: baseDevice!)
//    }
//}
