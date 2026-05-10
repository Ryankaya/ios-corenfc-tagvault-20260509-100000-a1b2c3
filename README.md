# TagVault — CoreNFC Demo App

**TagVault** is a production-quality iOS SwiftUI app demonstrating the **CoreNFC** framework. It reads and writes NFC tags in NDEF format, organises them in a searchable collection, and delivers a sonar-ripple scanning UI.

---

## Featured Framework: CoreNFC

| API | Purpose |
|-----|---------|
| `NFCNDEFReaderSession` | Scan NDEF-formatted NFC tags (ISO 14443/15693) |
| `NFCNDEFReaderSessionDelegate` | Receive tag data — `didDetectNDEFs`, `didInvalidateWithError` |
| `NFCNDEFMessage` / `NFCNDEFPayload` | Inspect and construct NDEF records |
| `NFCNDEFPayload.wellKnownTypeURIPayload(url:)` | Build URL records |
| `NFCNDEFPayload.wellKnownTypeTextPayload(string:locale:)` | Build Text records |
| `NFCTagReaderSession` | Low-level tag access for writing NDEF data |
| `NFCTagReaderSessionDelegate` | Detect, connect, query, and write to NFC tags |
| `NFCNDEFTag.queryNDEFStatus` | Check tag capacity and read/write permissions |
| `NFCNDEFTag.writeNDEF(_:completionHandler:)` | Write a message to a writable NFC tag |

---

## Screens

### Scan Tab
- Animated sonar-ripple UI while the NFC session is active
- Parses NDEF records: **URL** (type U), **Text** (type T), **Smart Poster** (Sp), **vCard** MIME, **WiFi Easy Connect** (WFA-WSC TLV)
- Displays a result sheet with full record breakdown
- One-tap save to the collection

### Collection Tab
- Filterable / searchable list of all scanned tags
- Tag-type filter chips (URL, Text, Contact, WiFi…)
- Favorite / rename any tag
- Swipe-to-delete
- Detail view shows hex dump, per-record NDEF metadata

### Write Tab
- Compose URL or plain-text NDEF messages
- Live NDEF preview card
- Writes to any ISO 14443-A / 15693 / FeliCa NFC tag via `NFCTagReaderSession`
- Graceful error display (read-only tag, unsupported tag type)

---

## Architecture

Strict **MVVM**:
- **Models** — value types (`struct`), `Codable`, `Hashable`  
- **ViewModels** — `ObservableObject` with `@Published`, main-thread dispatching via `DispatchQueue.main`  
- **Views** — pure SwiftUI, zero business logic

Persistence: `UserDefaults` + `JSONEncoder/Decoder`.

---

## Requirements

| | Minimum |
|---|---|
| iOS | 16.2 |
| Swift | 5.9 |
| Xcode | 15 |
| Device | iPhone 7+ (NFC hardware required for live scanning/writing) |

> The app includes 4 demo tags so the Collection and Detail views are fully explorable in the iOS Simulator.

---

## Documentation References

- [CoreNFC Overview](https://developer.apple.com/documentation/corenfc)  
- [NFCNDEFReaderSession](https://developer.apple.com/documentation/corenfc/nfcndefinitializationdata)  
- [NFCTagReaderSession](https://developer.apple.com/documentation/corenfc/nfctagreadersession)  
- [NFCNDEFPayload](https://developer.apple.com/documentation/corenfc/nfcndef_payload)  
- [NDEF Specification (NFC Forum)](https://nfc-forum.org/our-work/specification-releases/)
