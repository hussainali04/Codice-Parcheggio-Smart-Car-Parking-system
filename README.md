# 🅿️ Codice Parcheggio – Smart Parking System

A full-stack intelligent parking management system built with **Flutter**, **Python**, **YOLOv8**, and **Firebase**. The system uses computer vision to detect parking slot availability in real time from a camera feed and provides a complete mobile application for users, organizations, and admins.

---

## 📱 Overview

Codice Parcheggio solves the everyday problem of finding and reserving parking in busy urban areas. It connects drivers with registered parking organizations through a real-time, AI-powered platform — eliminating the frustration of searching for a spot during rush hours.

---

## 🏗️ System Architecture

The system is divided into **3 modules**:

### 👤 User Module
- Search any location and navigate to it via Google Maps
- Find the **5 nearest parking places** based on current GPS location
- View real-time slot availability of registered organizations (total, filled, remaining)
- **Reserve a parking slot** in advance before arriving
- **Pay parking fees** through the app (JazzCash, Credit/Debit Card)
- Walk-in customer option — pay fees without reservation
- View reservation and search history
- Manage payment methods and app preferences

### 🏢 Organization Module
- Register organization and set up parking areas
- Access **live camera feed** showing real-time parking lot status
- View real-time slot count — total, available, filled, reserved
- See incoming bookings from users instantly
- Contact users who are late on their booking time
- Cancel bookings automatically if user does not arrive on time

### 🔧 Admin Module
- System-wide overview — total organizations, drivers, reservations, blocked accounts
- Manage and approve registered organizations
- Manage all users and drivers on the platform
- Block or remove accounts

---

## 🤖 AI / Computer Vision

- **Model:** YOLOv8 trained on custom parking dataset
- **Function:** Detects vehicles and empty parking slots from camera feed
- **Integration:** Python backend processes the video stream and updates Firebase in real time
- **OCR:** Used for license plate and slot identification
- **Stream:** Supports HLS live stream; tested with recorded video feed

---

## 🛠️ Tech Stack

| Layer | Technology |
|---|---|
| Mobile App | Flutter (Dart) |
| AI / CV Model | YOLOv8 (Ultralytics), OpenCV |
| Backend | Python |
| Database & Auth | Firebase (Realtime DB, Firestore, Auth, Storage) |
| Maps | Google Maps API |
| Payments | JazzCash (Simulated), Credit/Debit Card (Simulated) |
| Video Stream | HLS Stream |

---

---

## 🚀 Getting Started

### Prerequisites
- Flutter SDK installed
- Python 3.8+
- Firebase project set up
- Android Studio or VS Code

### Installation

**1. Clone the repository**
```bash
git clone https://github.com/hussainali04/smart-parking-system.git
cd smart-parking-system
```

**2. Install Flutter dependencies**
```bash
flutter pub get
```

**3. Set up Firebase**
- Create a Firebase project at [firebase.google.com](https://firebase.google.com)
- Add your `google-services.json` to the `android/app/` directory
- Enable Authentication, Firestore, Realtime Database, and Storage

**4. Install Python dependencies**
```bash
pip install ultralytics opencv-python firebase-admin
```

**5. Run the Python backend**
```bash
python update_polygons.py
```

**6. Run the Flutter app**
```bash
flutter run
```

> ⚠️ **Note:** YOLOv8 model weights (`.pt` files) are not included in this repository due to file size. You can download YOLOv8 weights from [Ultralytics](https://github.com/ultralytics/ultralytics) or contact the developer for the custom trained weights.

> 🔐 **Security:** Never include your `serviceAccountKey.json` or Firebase credentials in the repository. Use environment variables or Firebase App Check instead.

---

## 📁 Project Structure

```
smart-parking-system/
├── lib/                  # Flutter app source code
│   ├── screens/          # UI screens (user, org, admin)
│   ├── models/           # Data models
│   ├── services/         # Firebase & API services
│   └── widgets/          # Reusable UI components
├── android/              # Android configuration
├── assets/               # Images and static assets
├── update_polygons.py    # Parking polygon detection script
├── visualize_overlay.py  # Camera overlay visualization
├── firestore.rules       # Firestore security rules
└── pubspec.yaml          # Flutter dependencies
```

---

## 👨‍💻 Developer

**Hussain Ali Shahab Aslam**
- 📧 hussainalishahab04@gmail.com
- 💼 [LinkedIn](https://linkedin.com/in/Hussain-Ali)
- 🐙 [GitHub](https://github.com/hussainali04)

---

## 📄 License

This project was developed as a Final Year Project at the **University of Central Punjab, Lahore** (2022–2026).
