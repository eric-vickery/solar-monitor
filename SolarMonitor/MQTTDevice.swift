//
//  MqttDevice.swift
//  SolarMonitor
//
//  Created by Eric Vickery on 12/10/22.
//  Copyright © 2022 Eric Vickery. All rights reserved.
//

import Foundation
import CocoaMQTT

struct DetailField
{
    enum Kind
    {
        case plain      // Value followed by the unit
        case yesNo      // 0 or 1
        case state      // Upper case state name, such as RAMPING_UP
        case timestamp  // Seconds since 1970
        case text       // Long text shown under its title
        case duration   // Seconds
        case evseState  // OpenEVSE state number
        case divertMode // OpenEVSE solar divert mode
    }

    let title: String
    let topic: String
    var unit = ""
    var kind = Kind.plain
    var scale = 1.0     // Converts the published number to the unit shown
}

struct DetailSection
{
    let title: String
    let fields: [DetailField]
}

class MQTTDevice: BaseDevice
{
    // A broker allows one connection per client ID, so each device makes its own once and keeps it
    static let mqttClientID: String = {
        let key = "mqtt_client_id"
        if let clientID = UserDefaults.standard.string(forKey: key)
        {
            return clientID
        }
        // 21 characters, within the 23 that every MQTT 3.1.1 broker accepts
        let clientID = "SolarMonitor-" + UUID().uuidString.prefix(8)
        UserDefaults.standard.set(clientID, forKey: key)
        return clientID
    }()
    static let mqttPort: UInt16 = 8883
    // Combox(Solar) topics
    static let lastPublishedTime = "combox/lastPublishedTime"
    static let availableSolarPowerTopic = "solarAnalyzer/availableSolarPower"
    static let currentSolarPowerTopic = "combox/totalPowerPV"
    static let currentLoadTopic = "combox/loadPower"
    static let batteryVoltageTopic = "combox/batteryVoltage"
    static let batterySOCTopic = "combox/batterySOC"
    static let batteryAmpsTopic = "combox/batteryCurrent"
    static let batteryPowerTopic = "combox/batteryPower"
    static let batteryTempFTopic = "combox/batteryTemperatureF"
    static let batteryTempCTopic = "combox/batteryTemperatureC"
    static let chargerStateTopic = "combox/chargerStatus"
    static let lastAbsorptionExitTimeTopic = "combox/lastAbsorptionExitTime"

    //Brultech(House) topics
    static let mainTopic = "dashbox/main"
    static let wellPumpTopic = "dashbox/wellPump"
    static let evChargerTopic = "dashbox/evCharger"
    static let southWallPlugTopic = "dashbox/southWallPlug"
    static let airCompressorTopic = "dashbox/airCompressor"
    static let southWest240Topic = "dashbox/southWest240Plugs"
    static let welderTopic = "dashbox/welder"
    static let dustCollectorTopic = "dashbox/dustCollector"
    static let wetWallTopic = "dashbox/wetWallPlugs"
    static let southWest120Topic = "dashbox/southWest120Plugs"
    static let solarRoomTempFTopic = "dashbox/solarRoomTempF"
    static let solarRoomTempCTopic = "dashbox/solarRoomTempC"
    static let entryTopic = "dashbox/entry"
    static let diningRoomHeaterTopic = "dashbox/diningRoomHeater"
    static let hallLightsPlugsTopic = "dashbox/hallLightsPlugs"
    static let kitchenDiningLightsTopic = "dashbox/kitchenDiningLights"
    static let kitchenWestWallPlugsTopic = "dashbox/kitchenWestWallPlugs"
    static let kitchenSouthWallPlugsTopic = "dashbox/kitchenSouthWallPlugs"
    static let washingMachineTopic = "dashbox/washingMachine"
    static let dryerTopic = "dashbox/dryer"
    static let masterBathPelletTopic = "dashbox/masterBathAndPelletStove"
    static let masterBedroomTopic = "dashbox/masterBedroom"
    static let kateOfficeTopic = "dashbox/katesOffice"
    static let ericOfficeTopic = "dashbox/ericsOffice"
    static let livingroomPelletTVTopic = "dashbox/livingRoomPelletStoveAndTV"
    static let stoveDishwasherTopic = "dashbox/stoveAndDishwasher"
    static let refrigeratorTopic = "dashbox/refrigerator"
    static let livingroomLightTopic = "dashbox/livingroomLight"
    static let utilityRoomPlugsTopic = "dashbox/utilityRoomPlugs"
    static let utilityRoomTempFTopic = "dashbox/utilityRoomTempF"
    static let utilityRoomTempCTopic = "dashbox/utilityRoomTempC"
    static let houseVoltageTopic = "dashbox/houseVoltage"

    // One list per column beside the Solar section. A column must be no taller than
    // that section, so keep each to about 10 rows
    static let detailColumns = [
        [
            DetailSection(title: "Solar Analyzer", fields: [
                DetailField(title: "State", topic: "solarAnalyzer/state", kind: .state),
                DetailField(title: "Target Solar", topic: "solarAnalyzer/targetSolar", unit: "W"),
                DetailField(title: "Discharge Delay", topic: "solarAnalyzer/inDischargeDelay", kind: .yesNo),
                DetailField(title: "Discharge Backoff", topic: "solarAnalyzer/inDischargeBackoff", kind: .yesNo),
                DetailField(title: "Backoffs", topic: "solarAnalyzer/numberOfBackoffs"),
                DetailField(title: "Hit Full Charge", topic: "solarAnalyzer/houseBatteryHitFullCharge", kind: .yesNo),
                DetailField(title: "Given Up For Day", topic: "solarAnalyzer/givenUpForDay", kind: .yesNo)
            ])
        ],
        [
            DetailSection(title: "Analyzer Reasons", fields: [
                DetailField(title: "Detail", topic: "solarAnalyzer/stateDetail", kind: .text),
                DetailField(title: "Last Zero Reason", topic: "solarAnalyzer/lastZeroReason", kind: .text)
            ])
        ],
        [
            DetailSection(title: "PV & Charging", fields: [
                DetailField(title: "PV Harvest Power", topic: "combox/harvestPowerPV", unit: "W"),
                DetailField(title: "MPPT PV Power", topic: "combox/mpptPowerPV", unit: "W"),
                DetailField(title: "MPPT Battery Current", topic: "combox/mpptBatteryCurrent", unit: "A"),
                DetailField(title: "MPPT Battery Power", topic: "combox/mpptBatteryPower", unit: "W"),
                DetailField(title: "DC Charging Power", topic: "combox/chargingPowerDC", unit: "W"),
                DetailField(title: "DC Charging Current", topic: "combox/chargingCurrentDC", unit: "A"),
                DetailField(title: "DC Inverting Power", topic: "combox/invertingPowerDC", unit: "W")
            ])
        ],
        [
            DetailSection(title: "Load", fields: [
                DetailField(title: "Output Power", topic: "combox/loadOutputPower", unit: "W"),
                DetailField(title: "Apparent Power", topic: "combox/loadOutputPowerApp", unit: "VA"),
                DetailField(title: "Voltage", topic: "combox/loadVoltage", unit: "V"),
                DetailField(title: "Frequency", topic: "combox/loadFrequency", unit: "Hz"),
                DetailField(title: "Current", topic: "combox/loadCurrent", unit: "A"),
                DetailField(title: "Line 1 Current", topic: "combox/loadCurrentLine1", unit: "A"),
                DetailField(title: "Line 2 Current", topic: "combox/loadCurrentLine2", unit: "A"),
                DetailField(title: "XW Power", topic: "combox/loadPowerXW", unit: "W"),
                DetailField(title: "XW Voltage", topic: "combox/loadVoltageXW", unit: "V"),
                DetailField(title: "XW Frequency", topic: "combox/loadFrequencyXW", unit: "Hz")
            ])
        ],
        [
            DetailSection(title: "Generator", fields: [
                DetailField(title: "Running Since", topic: "combox/generatorRunningSince", kind: .timestamp),
                DetailField(title: "AC Power", topic: "combox/generatorPowerAC", unit: "W"),
                DetailField(title: "Line 1 Current", topic: "combox/generatorCurrentLine1", unit: "A"),
                DetailField(title: "Line 2 Current", topic: "combox/generatorCurrentLine2", unit: "A"),
                DetailField(title: "XW Power", topic: "combox/generatorPowerXW", unit: "W"),
                DetailField(title: "XW Voltage", topic: "combox/generatorVoltageXW", unit: "V"),
                DetailField(title: "XW Frequency", topic: "combox/generatorFrequencyXW", unit: "Hz")
            ])
        ],
        [
            DetailSection(title: "Lifetime Energy", fields: [
                DetailField(title: "PV Input", topic: "combox/inputEnergyLifetimePV", unit: "kWh"),
                DetailField(title: "To Battery", topic: "combox/outputEnergyLifetimeToBattery", unit: "kWh"),
                DetailField(title: "Battery Charging", topic: "combox/batteryChargingEnergyLifetime", unit: "kWh"),
                DetailField(title: "AC Load", topic: "combox/loadEnergyLifetimeAC", unit: "kWh"),
                DetailField(title: "Generator Input", topic: "combox/generatorInputEnergyLifetime", unit: "kWh")
            ]),
            DetailSection(title: "System", fields: [
                DetailField(title: "System Status", topic: "combox/systemStatus"),
                DetailField(title: "Maintenance Status", topic: "combox/maintenanceStatus")
            ])
        ]
    ]

    // One list per House page column
    static let houseDetailColumns = [
        [
            DetailSection(title: "House Extras", fields: [
                DetailField(title: "Entry", topic: "dashbox/entry", unit: "W"),
                DetailField(title: "Dining Room Heater", topic: "dashbox/diningRoomHeater", unit: "W"),
                DetailField(title: "Kitchen/Dining Lights", topic: "dashbox/kitchenAndDiningRoomLights", unit: "W"),
                DetailField(title: "Living Room Light", topic: "dashbox/livingRoomLight", unit: "W"),
                DetailField(title: "Hall Lights & Plugs", topic: "dashbox/hallLightsAndPlugs", unit: "W"),
                DetailField(title: "South Wall Plugs", topic: "dashbox/southWallPlugs", unit: "W"),
                DetailField(title: "Whole House", topic: "dashbox/main", unit: "W"),
                DetailField(title: "House Voltage", topic: "dashbox/houseVoltage", unit: "V"),
                DetailField(title: "Refrigerator", topic: "dashbox/refrigerator", unit: "W"),
                DetailField(title: "Washing Machine", topic: "dashbox/washingMachine", unit: "W"),
                DetailField(title: "Dryer", topic: "dashbox/dryer", unit: "W"),
                DetailField(title: "Utility Room Plugs", topic: "dashbox/utilityRoomPlugs", unit: "W")
            ])
        ]
    ]

    // Each charger publishes under its own base topic, which is set in Settings
    private static let openEVSEBaseTopic: String = {
        let topic = (UserDefaults.standard.string(forKey: "mqtt_openevse_topic") ?? "")
            .trimmingCharacters(in: CharacterSet(charactersIn: "/").union(.whitespaces))
        return topic.isEmpty ? "openevse" : topic
    }()

    // One list per OpenEVSE page column
    static let openEVSEColumns: [[DetailSection]] = {
        let base = openEVSEBaseTopic
        return [
            [
                DetailSection(title: "OpenEVSE", fields: [
                    DetailField(title: "State", topic: base + "/state", kind: .evseState),
                    DetailField(title: "Vehicle Connected", topic: base + "/vehicle", kind: .yesNo),
                    DetailField(title: "Current", topic: base + "/amp", unit: "A", scale: 0.001),
                    DetailField(title: "Voltage", topic: base + "/voltage", unit: "V"),
                    DetailField(title: "Power", topic: base + "/power", unit: "W"),
                    DetailField(title: "Pilot", topic: base + "/pilot", unit: "A"),
                    DetailField(title: "Max Current", topic: base + "/max_current", unit: "A"),
                    DetailField(title: "Frequency", topic: base + "/frequency", unit: "Hz", scale: 0.01)
                ])
            ],
            [
                DetailSection(title: "Charging Energy", fields: [
                    DetailField(title: "Session Time", topic: base + "/session_elapsed", kind: .duration),
                    DetailField(title: "Session", topic: base + "/session_energy", unit: "kWh", scale: 0.001),
                    DetailField(title: "Today", topic: base + "/total_day", unit: "kWh"),
                    DetailField(title: "This Week", topic: base + "/total_week", unit: "kWh"),
                    DetailField(title: "This Month", topic: base + "/total_month", unit: "kWh"),
                    DetailField(title: "This Year", topic: base + "/total_year", unit: "kWh"),
                    DetailField(title: "Total", topic: base + "/total_energy", unit: "kWh"),
                    DetailField(title: "Relay Switches", topic: base + "/total_switches")
                ])
            ],
            [
                DetailSection(title: "Charger Status", fields: [
                    DetailField(title: "Controller Online", topic: base + "/evse_connected", kind: .yesNo),
                    DetailField(title: "Temperature", topic: base + "/temp", unit: "C", scale: 0.1),
                    DetailField(title: "Max Temperature", topic: base + "/temp_max", unit: "C", scale: 0.1),
                    DetailField(title: "Divert Mode", topic: base + "/divertmode", kind: .divertMode),
                    DetailField(title: "Manual Override", topic: base + "/manual_override", kind: .yesNo),
                    DetailField(title: "WiFi Signal", topic: base + "/srssi", unit: "dBm"),
                    DetailField(title: "Uptime", topic: base + "/uptime", kind: .duration)
                ])
            ],
            [
                DetailSection(title: "Vehicle & Divert", fields: [
                    DetailField(title: "Vehicle Battery", topic: base + "/battery_level", unit: "%"),
                    DetailField(title: "Vehicle Range", topic: base + "/battery_range"),
                    DetailField(title: "Time To Full", topic: base + "/time_to_full_charge", kind: .duration),
                    DetailField(title: "Charge Limit", topic: base + "/vehicle_charge_limit", unit: "%"),
                    DetailField(title: "Charge Rate", topic: base + "/charge_rate", unit: "A"),
                    DetailField(title: "Available Current", topic: base + "/available_current", unit: "A")
                ])
            ]
        ]
    }()

    static let detailTopics = (detailColumns + houseDetailColumns + openEVSEColumns).joined().flatMap { $0.fields.map(\.topic) }

    var mqtt: CocoaMQTT?
    private var currentHost = ""
    private var connectedOnce = false

    override init()
    {
        super.init()
        let localHost = UserDefaults.standard.string(forKey: "mqtt_host_local") ?? ""
        setupMQTT(host: localHost)
    }

    private func setupMQTT(host: String)
    {
        currentHost = host
        self.mqtt = CocoaMQTT(clientID: MQTTDevice.mqttClientID, host: host, port: MQTTDevice.mqttPort)
        guard let mqtt = self.mqtt else { return }

        mqtt.keepAlive = 60
        mqtt.autoReconnect = true
        mqtt.enableSSL = true
        mqtt.sslSettings = [kCFStreamSSLPeerName as String: host as NSString]
        mqtt.username = UserDefaults.standard.string(forKey: "mqtt_username") ?? ""
        mqtt.password = UserDefaults.standard.string(forKey: "mqtt_password") ?? ""
        mqtt.didConnectAck = { _, reasonCode in
            print("CONNACK received, reason code: \(reasonCode.rawValue)")
        }
        mqtt.didDisconnect = { _, error in
            if let error = error {
                print("MQTT disconnected with error: \(error)")
            }
        }
        mqtt.didReceiveMessage = { mqtt, message, id in //, mqttDecodePublish in
            let value = message.string ?? ""
            DispatchQueue.main.async {
                switch message.topic
                {
                case MQTTDevice.lastPublishedTime:
                    self.lastPublishedTime = value
                    break

                case MQTTDevice.availableSolarPowerTopic:
                    self.availableSolarPower = value
                    break

                case MQTTDevice.currentSolarPowerTopic:
                    self.currentSolarPower = value
                    break

                case MQTTDevice.currentLoadTopic:
                    self.currentLoadPower = value
                    break

                case MQTTDevice.batteryVoltageTopic:
                    self.batteryVoltage = value
                    break

                case MQTTDevice.batterySOCTopic:
                    self.batterySOC = value
                    break

                case MQTTDevice.batteryAmpsTopic:
                    self.batteryAmps = value
                    break

                case MQTTDevice.batteryPowerTopic:
                    self.batteryPower = value
                    break

                case MQTTDevice.batteryTempFTopic:
                    self.batteryTempF = value
                    break

                case MQTTDevice.batteryTempCTopic:
                    self.batteryTempC = value
                    break

                case MQTTDevice.chargerStateTopic:
                    self.chargerState = value
                    break

                case MQTTDevice.lastAbsorptionExitTimeTopic:
                    self.lastAbsorptionExitTime = value
                    break

                case MQTTDevice.wellPumpTopic:
                    self.wellPump = value
                    break

                case MQTTDevice.evChargerTopic:
                    self.evCharger = value
                    break

                case MQTTDevice.airCompressorTopic:
                    self.airCompressor = value
                    break

                case MQTTDevice.southWest240Topic:
                    self.southAndWest240 = value
                    break

                case MQTTDevice.welderTopic:
                    self.welder = value
                    break

                case MQTTDevice.dustCollectorTopic:
                    self.dustCollector = value
                    break

                case MQTTDevice.wetWallTopic:
                    self.wetWall = value
                    break

                case MQTTDevice.southWest120Topic:
                    self.southAndWest120 = value
                    break

                case MQTTDevice.solarRoomTempFTopic:
                    self.solarRoomTempF = value
                    break

                case MQTTDevice.solarRoomTempCTopic:
                    self.solarRoomTempC = value
                    break

                case MQTTDevice.kitchenWestWallPlugsTopic:
                    self.kitchenWestWallPlugs = value
                    break

                case MQTTDevice.kitchenSouthWallPlugsTopic:
                    self.kitchenSouthWallPlugs = value
                    break

                case MQTTDevice.masterBathPelletTopic:
                    self.masterBathAndPellet = value
                    break

                case MQTTDevice.masterBedroomTopic:
                    self.masterBedroom = value
                    break

                case MQTTDevice.kateOfficeTopic:
                    self.kateOffice = value
                    break

                case MQTTDevice.ericOfficeTopic:
                    self.ericOffice = value
                    break

                case MQTTDevice.livingroomPelletTVTopic:
                    self.livingRoomPelletAndTV = value
                    break

                case MQTTDevice.stoveDishwasherTopic:
                    self.stoveDishwasher = value
                    break

                case MQTTDevice.utilityRoomTempFTopic:
                    self.utilityRoomTempF = value
                    break

                case MQTTDevice.utilityRoomTempCTopic:
                    self.utilityRoomTempC = value
                    break

                default:
                    if MQTTDevice.detailTopics.contains(message.topic)
                    {
                        self.details[message.topic] = value
                    }
                    break
                }
            }
        }
        mqtt.didChangeState = { mqtt, connectionState in
            if connectionState == .connected
            {
                print("Connected to \(self.currentHost)")
                self.connectedOnce = true
                self.connected = true
                // Solar Topics
                mqtt.subscribe(MQTTDevice.lastPublishedTime)
                mqtt.subscribe(MQTTDevice.availableSolarPowerTopic)
                mqtt.subscribe(MQTTDevice.currentSolarPowerTopic)
                mqtt.subscribe(MQTTDevice.currentLoadTopic)
                mqtt.subscribe(MQTTDevice.batteryVoltageTopic)
                mqtt.subscribe(MQTTDevice.batterySOCTopic)
                mqtt.subscribe(MQTTDevice.batteryAmpsTopic)
                mqtt.subscribe(MQTTDevice.batteryPowerTopic)
                mqtt.subscribe(MQTTDevice.batteryTempFTopic)
                mqtt.subscribe(MQTTDevice.batteryTempCTopic)
                mqtt.subscribe(MQTTDevice.chargerStateTopic)
                mqtt.subscribe(MQTTDevice.lastAbsorptionExitTimeTopic)
                for topic in MQTTDevice.detailTopics
                {
                    mqtt.subscribe(topic)
                }
                // House Topics
                mqtt.subscribe(MQTTDevice.wellPumpTopic)
                mqtt.subscribe(MQTTDevice.evChargerTopic)
                mqtt.subscribe(MQTTDevice.airCompressorTopic)
                mqtt.subscribe(MQTTDevice.southWest240Topic)
                mqtt.subscribe(MQTTDevice.welderTopic)
                mqtt.subscribe(MQTTDevice.dustCollectorTopic)
                mqtt.subscribe(MQTTDevice.wetWallTopic)
                mqtt.subscribe(MQTTDevice.southWest120Topic)
                mqtt.subscribe(MQTTDevice.solarRoomTempFTopic)
                mqtt.subscribe(MQTTDevice.solarRoomTempCTopic)
                mqtt.subscribe(MQTTDevice.kitchenWestWallPlugsTopic)
                mqtt.subscribe(MQTTDevice.kitchenSouthWallPlugsTopic)
                mqtt.subscribe(MQTTDevice.masterBathPelletTopic)
                mqtt.subscribe(MQTTDevice.masterBedroomTopic)
                mqtt.subscribe(MQTTDevice.kateOfficeTopic)
                mqtt.subscribe(MQTTDevice.ericOfficeTopic)
                mqtt.subscribe(MQTTDevice.livingroomPelletTVTopic)
                mqtt.subscribe(MQTTDevice.stoveDishwasherTopic)
                mqtt.subscribe(MQTTDevice.utilityRoomTempFTopic)
                mqtt.subscribe(MQTTDevice.utilityRoomTempCTopic)
            }
            if connectionState == .connecting
            {
                print("Connecting to \(self.currentHost)")
            }
            if connectionState == .disconnected
            {
                print("Disconnected from \(self.currentHost)")
                let localHost = UserDefaults.standard.string(forKey: "mqtt_host_local") ?? ""
                if !self.connectedOnce && self.currentHost == localHost
                {
                    print("Local broker unreachable, falling back to cloud broker")
                    let cloudHost = UserDefaults.standard.string(forKey: "mqtt_host_cloud") ?? ""
                    self.setupMQTT(host: cloudHost)
                    self.connect()
                }
            }
        }
    }
    
    override func connect()
    {
        if let mqtt = mqtt
        {
            if !mqtt.connect(timeout: 10)
            {
                print("timed out connecting to broker")
            }
        }
    }

    override func disconnect()
    {
        _ = mqtt?.disconnect()
        connected = false
    }

    override func getTypeName() -> String
    {
        return "MQTT"
    }
    
    override func getName() -> String
    {
        return "Solar"
    }
}

