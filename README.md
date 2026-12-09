# DEMO CINAX — Ultimate Full Stack Laundry Management & Social Community Platform

A complete full-stack laundry management & social community platform built with **Flutter (Dart, Material Design 3)**, **Express.js (Node.js, REST API, Socket.IO, Multer, JWT)**, and **MySQL (Sequelize ORM, Migrations, Seeders)**.

---

## Project Structure

```text
DEMO-CINAX/
├── frontend/          # Flutter multi-platform client (Android, iOS, Web, Windows, macOS, Linux)
├── backend/           # Express.js REST API, Socket.IO server, Multer uploads, Sequelize models
├── database/          # Database schema documentation & ERD
└── README.md          # Complete VS Code installation & run guide
```

---

## Visual Studio Code Installation Guide

### Prerequisites
- **Flutter SDK** (`flutter doctor` verified) & **Dart SDK**
- **Node.js LTS** & **npm**
- **MySQL Server 8.0+** & **MySQL Workbench**
- **VS Code** with **Flutter** and **Dart** extensions

### 1. Database Setup (MySQL)
Open MySQL Workbench or MySQL CLI and create the database:
```sql
CREATE DATABASE demo_cinax CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
```

### 2. Backend Setup (`backend/`)
```bash
cd backend
npm install
```

Create `backend/.env` from `backend/.env.example`:
```env
PORT=3000
NODE_ENV=development
DB_HOST=localhost
DB_PORT=3306
DB_NAME=demo_cinax
DB_USER=root
DB_PASSWORD=YOUR_MYSQL_PASSWORD
JWT_SECRET=CHANGE_THIS_TO_A_SECURE_RANDOM_SECRET
JWT_REFRESH_SECRET=CHANGE_THIS_TO_ANOTHER_SECURE_SECRET
APP_URL=http://localhost:3000
FRONTEND_URL=http://localhost:3000
TZ=Asia/Jakarta

PAYMENT_PROVIDER=manual
MIDTRANS_IS_PRODUCTION=false
MIDTRANS_SERVER_KEY=
MIDTRANS_CLIENT_KEY=
XENDIT_SECRET_KEY=
XENDIT_WEBHOOK_TOKEN=
```

Run migrations, seed initial catalog data (roles, 8 laundry services, 11 clothing categories, payment methods, business location), and create your Super Admin interactively:
```bash
npm run migrate
npm run seed
npm run create-admin
npm run dev
```

Verify the backend health endpoint: `http://localhost:3000/api/health`.

### 3. Frontend Setup (`frontend/`)
Make sure the Express.js backend is running first.
```bash
cd frontend
flutter pub get
flutter doctor
```

Run on your target platform:
- **Chrome / Web**: `flutter run -d chrome`
- **Android Emulator**: `flutter run -d android` (auto-connects to `http://10.0.2.2:3000/api`)
- **Windows Desktop**: enable desktop if needed (`flutter config --enable-windows-desktop` & `flutter create --platforms=windows .`), then `flutter run -d windows`
- **iOS Simulator (macOS)**: `flutter run -d ios`
- **Physical Mobile Device**: Tap the server icon on the Login screen (or Settings -> Security & Server URL) and set `http://<YOUR_LAN_IP>:3000/api`.

---

## Payment Gateway Configuration (Midtrans / Xendit)
- **Manual Static QR**: Upload QRIS / OVO / DANA / GoPay / ShopeePay QR images in **Admin -> Payments & QR -> QR Code Management**. Static QR uploads require proof verification by an admin.
- **Dynamic Gateway QRIS**: Set `MIDTRANS_SERVER_KEY` or `XENDIT_SECRET_KEY` + `XENDIT_WEBHOOK_TOKEN` in `backend/.env`, and point your provider webhook URL to `https://your-domain/api/payments/webhook`. Webhook signatures are verified using SHA-512 (Midtrans) or `x-callback-token` (Xendit) with idempotent duplicate protection.

---

## Running Automated Tests
- **Backend (Jest + Supertest)**:
  ```bash
  cd backend
  npm test
  ```
- **Frontend (Flutter Analyzer & Widget/Unit Tests)**:
  ```bash
  cd frontend
  flutter analyze
  flutter test
  ```
