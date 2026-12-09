# DEMO CINAX — Express.js Backend API

Node.js + Express.js + Sequelize (MySQL) + Socket.IO + Multer + JWT Authentication + Midtrans/Xendit Payment Gateway.

## Quick Start

1. Copy `.env.example` to `.env` and fill in your MySQL credentials & strong JWT secrets.
2. Install packages:
   ```bash
   npm install
   ```
3. Run migrations & seeders:
   ```bash
   npm run migrate
   npm run seed
   ```
4. Create the first Super Admin securely (never hardcoded):
   ```bash
   npm run create-admin
   ```
5. Start development server:
   ```bash
   npm run dev
   ```
6. Run Jest & Supertest test suite:
   ```bash
   npm test
   ```
