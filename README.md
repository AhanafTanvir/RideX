# Ridex 🚗

A fast, accurate, cross-platform ride-sharing mobile application built with Flutter, featuring a real-time pre-arrival alarm system.

## Features

### 🗺️ Google Maps Integration
- Full-screen hardware-accelerated Google Maps
- Auto-detect GPS pickup location
- Places autocomplete search for destination
- Accurate road polylines between pickup and drop-off
- Smooth driver marker animation

### 💰 Fare Engine (Bangladeshi Taka - ৳)
- Road distance (km) and traffic-aware ETA calculation
- Real-time fare computation across vehicle tiers:
  - **Ridex Bike** 🏍️ — Fast & affordable
  - **Ridex CNG** 🛺 — Eco-friendly ride
  - **Car Mini** 🚗 — Comfortable sedan
  - **Car Plus** 🚙 — Premium comfort
- Base Fare + Per-km + Per-minute rate structure
- Itemized receipt at trip completion

### 🔔 Pre-Arrival Pickup Alarm (Critical Feature)
- Toggle and customize alarm triggers:
  - Distance-based: 200m, 300m, 500m, 1km
  - Time-based: 1 min, 2 min, 3 min, 5 min
- Continuous driver distance/ETA monitoring
- High-priority local notification
- Looping alarm sound with device vibration
- Full-screen modal alert with "I'm at Pickup!" button
- **Single-fire guarantee** — alarm triggers only once per ride

### 🔄 Dual-Role Demo
- Clean Rider / Driver mode switcher
- Book a ride as Rider → Accept as Driver
- Simulate driver movement toward pickup
- Test alarm firing in real-time
- Complete the full ride lifecycle

### 🧪 Mock Simulation Mode
- Built-in toggle (`APP_MODE=mock` in `.env`)
- Full Rider + Driver flow testable without live API keys
- Dhaka, Bangladesh landmarks as mock locations
- Simulated route generation and fare calculation

## Tech Stack

| Component | Technology |
|---|---|
| Framework | Flutter (Material 3) |
| State Management | flutter_riverpod |
| Navigation | go_router |
| Maps | google_maps_flutter ^2.19.0 |
| Location | geolocator ^14.0.2 |
| Notifications | flutter_local_notifications ^22.0.0 |
| Audio | audioplayers |
| Vibration | vibration |
| HTTP | dio |
| Architecture | Feature-first, clean separation |

## Project Structure

```
lib/
├── main.dart                          # App entry point
├── core/
│   ├── config/app_config.dart         # Env config, constants
│   ├── theme/app_theme.dart           # Colors, typography, spacing
│   ├── router/app_router.dart         # GoRouter routes
│   ├── services/
│   │   ├── notification_service.dart  # Local notifications
│   │   └── mock_location_service.dart # Mock data for simulation
│   └── widgets/common_widgets.dart    # Reusable UI components
├── data/
│   ├── models/ride_models.dart        # All data models
│   └── providers/ride_providers.dart  # Riverpod state management
└── features/
    ├── splash/                        # Splash screen
    ├── home/                          # Home with map & location
    ├── booking/                       # Vehicle selection & booking
    ├── ride/                          # Live ride tracking
    ├── receipt/                       # Trip receipt with breakdown
    ├── alarm/                         # Alarm settings & overlay
    ├── driver/                        # Driver mode screens
    └── profile/                       # User profile & settings
```

## Getting Started

### Prerequisites
- Flutter SDK ^3.6.0
- Google Maps API key (for live mode)
- Android Studio / Xcode

### Setup

1. **Clone and install dependencies:**
   ```bash
   cd "RideX Flutter"
   flutter pub get
   ```

2. **Configure API keys:**
   - Copy `.env.example` to `.env`
   - Replace `YOUR_GOOGLE_MAPS_API_KEY_HERE` with your actual key
   - For simulation mode, leave `APP_MODE=mock`

3. **Android setup:**
   - Add your Google Maps API key in `android/app/src/main/AndroidManifest.xml`:
     ```xml
     <meta-data
         android:name="com.google.android.geo.API_KEY"
         android:value="YOUR_ACTUAL_KEY" />
     ```
   - See `AndroidManifest_SNIPPET.xml` for all required permissions

4. **iOS setup:**
   - In `ios/Runner/AppDelegate.swift`:
     ```swift
     import GoogleMaps
     // In didFinishLaunchingWithOptions:
     GMSServices.provideAPIKey("YOUR_ACTUAL_KEY")
     ```
   - Add Info.plist permissions from `InfoPlist_SNIPPET.xml`

5. **Run the app:**
   ```bash
   flutter run
   ```

### Testing the Full Flow (Simulation Mode)

1. Launch the app — it starts in **Rider Mode**
2. Tap "Where to?" → search for a destination (e.g., "Banani")
3. Select a destination → see route and fare estimates
4. Choose a vehicle tier and tap **Confirm**
5. A mock driver is auto-assigned; watch them approach on the map
6. The **Arrival Alarm** triggers when the driver crosses your threshold
7. Dismiss the alarm → Driver arrives → Tap **Start Ride**
8. Ride completes → View the **itemized receipt**

**Driver Mode Testing:**
1. Switch to **Driver Mode** via the top toggle
2. Book a ride first in Rider mode
3. Switch to Driver mode → Accept the request
4. Tap **Advance Position** to simulate movement toward pickup
5. Watch the alarm fire on the Rider side

## Configuration

### `.env` file

```env
GOOGLE_MAPS_API_KEY=YOUR_KEY
GOOGLE_ROUTES_API_KEY=YOUR_KEY
GOOGLE_PLACES_API_KEY=YOUR_KEY
APP_MODE=mock  # or 'live'
```

### Alarm Defaults

| Setting | Default |
|---|---|
| Enabled | ✅ Yes |
| Trigger Type | Distance |
| Distance Threshold | 500m |
| Time Threshold | 2 min |
| Sound | ✅ On |
| Vibration | ✅ On |

## License

MIT License — see [LICENSE](LICENSE) for details.
