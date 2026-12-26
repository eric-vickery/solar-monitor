# SolarMonitor

An iOS app that shows real-time stats for an off-grid solar system and the house it powers. Data arrives over MQTT (TLS), so the app does not talk to the inverter or energy monitor directly. Something else must publish the values to a broker.

The UI is built with SwiftUI and uses [CocoaMQTT](https://github.com/emqx/CocoaMQTT) for the broker connection. It requires iOS 17.6 or later.

## What it shows

**Solar system** (published from a Schneider Conext Combox)
- Available solar power, current solar harvest, and load
- Battery voltage, state of charge, current, power, and temperature (°C / °F)
- Charger state and when the last absorption stage ended
- Time of the last published update
- Further solar pages with the remaining Combox values and the solar analyzer's state, a swipe away from the Solar section. Wider screens show more of those columns per page. House stays below and pages on its own, with the remaining circuits and the house voltage a swipe away. Further House pages show the OpenEVSE charger. The last published time stays at the bottom of the screen.

**House** (published from a Brultech GEM energy monitor)
- Per-circuit power draw, such as EV charger, well pump, shop 120 V/240 V circuits, air compressor, welder, dust collector, kitchen, offices, living room, and stove/dishwasher
- Solar room and utility room temperatures

## How it connects

- Connects to the broker on port `8883` with TLS, using a client ID unique to each device (`SolarMonitor-` plus 8 random characters).
- Tries the **local** broker first. If it can't connect, the app falls back to the **cloud** broker.
- Auto-reconnects with a 60 second keep-alive.

### Topics

The app subscribes to these topic prefixes. The full list is in [MQTTDevice.swift](SolarMonitor/MQTTDevice.swift).

| Prefix | Content |
| --- | --- |
| `combox/` | Solar and battery values, such as `combox/totalPowerPV` and `combox/batterySOC` |
| `solarAnalyzer/` | Available solar power and the analyzer's state, such as `solarAnalyzer/state` |
| OpenEVSE base topic | Charger state, current, energy, and temperature |
| `dashbox/` | House circuit power and temperatures, such as `dashbox/wellPump` |

Each payload is a plain string. The app formats numbers, flags, states, and times, and shows a dash for missing values.

## Configuration

Nothing is hardcoded. Open the **Settings** app on the device, find **SolarMonitor**, and set:

- **Local Broker**: hostname of the broker on your network
- **Cloud Broker**: hostname of the remote broker
- **Username** and **Password**: MQTT credentials
- **OpenEVSE Base Topic**: the base topic your charger publishes under, shown on its MQTT settings page. The firmware default is `openevse-xxxx`.

## Building

1. Open `SolarMonitor.xcodeproj` in Xcode.
2. Let Swift Package Manager resolve CocoaMQTT.
3. Build and run on a device or simulator.

To sign the app, create `Local.xcconfig` next to `Shared.xcconfig` with your Apple team ID:

```
DEVELOPMENT_TEAM = YOURTEAMID
```

Git ignores that file. Choosing a team in Xcode's Signing & Capabilities tab writes it into the project file instead, so don't commit that change.

## Customizing

The topic names, circuit labels, and layout match one particular installation. To adapt the app to yours, edit the topic constants in `MQTTDevice.swift`, the matching properties in `BaseDevice.swift`, and the labels in `UI Widgets/SolarSystemUIView.swift`.

## Status

Work in progress.

## License

Released under the [MIT License](LICENSE).
