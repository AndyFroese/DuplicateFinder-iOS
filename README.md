# Duplicate Finder - iOS App

Eine iOS-App zum Finden und Löschen von doppelten Fotos und Videos in Ihrer Fotomediathek.

## Features

- 📱 Native iOS App mit Swift
- 🔍 Findet doppelte Fotos und Videos basierend auf MD5-Hash
- 🗑️ Löscht ausgewählte Duplikate direkt aus der Fotomediathek
- 🎨 Modernes, dunkles UI-Design
- ✅ Unterstützt iPhone und iPad

## Systemanforderungen

- **Entwicklung:**
  - macOS (Xcode läuft nur auf Mac)
  - Xcode 15.0 oder neuer
  - iOS SDK 14.0 oder neuer

- **Gerät:**
  - iOS 14.0 oder neuer
  - iPhone oder iPad

## Installation & Build

### 1. Projekt auf einen Mac übertragen

Da Sie das Projekt auf Windows erstellt haben, übertragen Sie den gesamten `iOSApp` Ordner auf einen Mac:

```bash
# Per USB, Netzwerk, Cloud oder Git
# Stellen Sie sicher, dass die Ordnerstruktur erhalten bleibt
```

### 2. Projekt in Xcode öffnen

```bash
cd /path/to/iOSApp
open DuplicateFinder.xcodeproj
```

### 3. Entwickler-Team einstellen

1. Wählen Sie das Projekt in Xcode aus
2. Gehen Sie zu **Signing & Capabilities**
3. Wählen Sie Ihr **Team** aus (Apple Developer Account erforderlich)
4. Xcode generiert automatisch ein Provisioning Profile

### 4. Bundle Identifier anpassen (optional)

In `project.pbxproj` ist der Bundle Identifier auf `com.yourcompany.DuplicateFinder` gesetzt.
Sie können ihn in Xcode unter **General > Identity > Bundle Identifier** ändern.

### 5. Build und Run

**Option A: Simulator**
1. Wählen Sie einen iOS Simulator aus dem Device-Menü
2. Drücken Sie **⌘ + R** oder klicken Sie auf den Play-Button
3. Die App startet im Simulator

**Option B: Echtes Gerät**
1. Verbinden Sie Ihr iPhone/iPad per USB
2. Wählen Sie Ihr Gerät aus dem Device-Menü
3. Vertrauen Sie dem Entwickler-Zertifikat auf dem Gerät
4. Drücken Sie **⌘ + R**

### 6. Berechtigungen auf dem Gerät

Beim ersten Start fragt die App nach Zugriff auf:
- **Fotomediathek** - Zum Lesen und Löschen von Fotos/Videos

Akzeptieren Sie die Berechtigung, damit die App funktioniert.

## Projektstruktur

```
iOSApp/
├── DuplicateFinder.xcodeproj/
│   └── project.pbxproj          # Xcode Projektkonfiguration
└── DuplicateFinder/
    ├── AppDelegate.swift        # App-Einstiegspunkt
    ├── ViewController.swift     # Hauptlogik mit WKWebView
    ├── index.html              # WebView UI
    ├── Info.plist              # App-Konfiguration & Berechtigungen
    ├── LaunchScreen.storyboard # Startbildschirm
    └── Assets.xcassets/        # App-Icons und Assets
        └── AppIcon.appiconset/
```

## Verwendung

1. **App starten** - Die App öffnet sich mit dem Scan-Bildschirm
2. **Medientypen auswählen** - Wählen Sie Fotos und/oder Videos
3. **"Duplikate suchen" tippen** - Die App scannt Ihre Fotomediathek
4. **Duplikate auswählen** - Tippen Sie auf Duplikate zum Auswählen
5. **"Alle Duplikate" (optional)** - Wählt automatisch alle außer dem ersten Foto jeder Gruppe
6. **"Löschen" tippen** - Löscht die ausgewählten Duplikate permanent

## Technische Details

### Swift Code (ViewController.swift)

- **WKWebView**: Zeigt die HTML/CSS/JS UI an
- **WKScriptMessageHandler**: JavaScript-Bridge für native Funktionen
- **PHPhotoLibrary**: Zugriff auf Fotos und Videos
- **CommonCrypto**: MD5-Hash-Berechnung für Duplikaterkennung

### JavaScript Bridge

Die App kommuniziert zwischen Swift und JavaScript:

```javascript
// JavaScript → Swift
calliOS('scanForDuplicates', { searchImages: true, searchVideos: true });

// Swift → JavaScript
window.handleiOSMessage('scanResults', jsonData);
```

## App-Icon hinzufügen (optional)

1. Erstellen Sie App-Icons in verschiedenen Größen
2. Fügen Sie sie zu `Assets.xcassets/AppIcon.appiconset/` hinzu
3. Aktualisieren Sie `Contents.json` mit den Dateinamen

**Benötigte Größen:**
- 20x20, 29x29, 40x40, 60x60 (@2x und @3x)
- 76x76, 83.5x83.5 (iPad)
- 1024x1024 (App Store)

## Veröffentlichung im App Store (optional)

1. **Apple Developer Account** - $99/Jahr
2. **App Store Connect** - App registrieren
3. **Archive erstellen** - Product > Archive in Xcode
4. **Hochladen** - Via Xcode Organizer
5. **App Review** - Apple prüft die App (1-3 Tage)
6. **Veröffentlichen** - Nach Genehmigung

## Fehlersuche

### "Code Signing Error"
- Lösung: Entwickler-Team in Xcode einstellen

### "No bundle identifier"
- Lösung: Bundle Identifier in Signing & Capabilities setzen

### "Untrusted Developer"
- Lösung: Auf dem Gerät: Einstellungen > Allgemein > VPN & Geräteverwaltung > Entwickler-App vertrauen

### "No photos found"
- Lösung: Fotomediathek-Berechtigung in iOS-Einstellungen prüfen

## Lizenz

Erstellt mit Claude Code.
Frei verwendbar für private und kommerzielle Zwecke.

## Support

Bei Fragen oder Problemen öffnen Sie ein Issue auf GitHub oder kontaktieren Sie den Entwickler.
