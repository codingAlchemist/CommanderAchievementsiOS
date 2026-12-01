# BLE Protocol (CommanderAchievements)

This document describes the current BLE protocol used by `BluetoothGameSessionManager` so Android can interoperate quickly.

## Overview

- Transport: Bluetooth Low Energy (BLE), GATT
- Host role: BLE Peripheral (GATT server)
- Joiner role: BLE Central (GATT client)
- Encoding: UTF-8 JSON for characteristic values

## UUIDs

- Service UUID: `4F6F8E00-95F4-4F44-8A27-6A8A4F2C1001`
- Join Request Characteristic UUID: `4F6F8E01-95F4-4F44-8A27-6A8A4F2C1001`
  - Properties: `WRITE`, `WRITE_NO_RESPONSE`
  - Host behavior: accepts join payloads
- Roster Characteristic UUID: `4F6F8E02-95F4-4F44-8A27-6A8A4F2C1001`
  - Properties: `READ`, `NOTIFY`
  - Host behavior: returns/sends current roster payload

## Discovery / Advertisement

Hosts advertise:

- `localName`: host/player name
- `serviceUUIDs`: includes service UUID above
- `serviceData[serviceUUID]`: UTF-8 device type string

Current iOS device type strings:

- `ios-phone`
- `ios-tablet`
- `ios` (fallback)

Android should advertise/send values like:

- `android-phone`
- `android-tablet`
- `android`

## JSON Payloads

### 1) Join Request (joiner -> host)

Write to Join Request characteristic.

```json
{
  "playerName": "Bob",
  "deviceType": "android-phone"
}
```

Schema:

- `playerName` (string, required)
- `deviceType` (string, required)

### 2) Roster Payload (host -> joiners)

Read from or subscribe to notify on Roster characteristic.

```json
{
  "hostName": "Alice",
  "hostDeviceType": "ios-phone",
  "players": [
    {
      "playerName": "Alice",
      "deviceType": "ios-phone"
    },
    {
      "playerName": "Bob",
      "deviceType": "android-phone"
    }
  ]
}
```

Schema:

- `hostName` (string, required)
- `hostDeviceType` (string, required)
- `players` (array, required)
  - `playerName` (string, required)
  - `deviceType` (string, required)

## Connection Flow (Android Joiner)

1. Scan for peripherals advertising service UUID.
2. Read advertisement local name + service data for device type.
3. Connect to selected host peripheral.
4. Discover service and both characteristics.
5. Enable notifications on Roster characteristic (write CCC descriptor).
6. Write Join Request JSON to Join Request characteristic.
7. Read Roster characteristic once immediately (optional but recommended).
8. Keep UI updated from roster notifications.

## Host Expectations

- Host should include itself in `players`.
- On join write success, host updates roster and emits notify.
- On disconnect/unsubscribe, host removes that peer and emits notify.

## Android Compatibility Notes

- Use BLE GATT only; this protocol does not use Apple MultipeerConnectivity.
- Accept unknown `deviceType` values (treat as display metadata only).
- Use tolerant JSON decoding (ignore unknown keys).
- Names are user-entered; trim whitespace and handle duplicates in UI.

## Practical Limits

- Keep payloads small (short player names).
- Very large rosters may exceed practical BLE notification size depending on MTU.
- No app-layer authentication/encryption is currently defined in this protocol.

## Versioning

Current protocol version is implicit (`v1`).
If fields/UUIDs change, add explicit version metadata and keep backward compatibility where possible.
