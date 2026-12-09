# DEMO CINAX — MySQL Database Schema

This directory documents the **25+ relational MySQL tables** managed via Sequelize ORM (`backend/src/models/`) and migrations (`backend/src/migrations/`).

## Entity Relationship Overview

```mermaid
erDiagram
    roles ||--o{ users : assigns
    users ||--o{ refresh_tokens : holds
    users ||--o{ addresses : saves
    users ||--o{ orders : places
    services ||--o{ orders : fulfills
    orders ||--o{ order_items : contains
    clothing_items ||--o{ order_items : categorizes
    orders ||--o{ order_status_logs : tracks
    orders ||--o{ payments : bills
    payment_methods ||--o{ payments : routes
    payment_methods ||--o{ payment_qr : maps
    payments ||--o{ payment_proofs : attaches
    payments ||--o{ refunds : refunds
    users ||--o{ posts : publishes
    posts ||--o{ post_images : displays
    posts ||--o{ comments : receives
    comments ||--o{ comment_images : attaches
    posts ||--o{ post_likes : likes
    comments ||--o{ comment_likes : likes
    users ||--o{ follows : follows
    users ||--o{ notifications : receives
    users ||--o{ reports : submits
```

## Tables Created by Migrations

1. `roles` (`super_admin`, `admin`, `user`)
2. `users` (with soft deletes & bcrypt hashes)
3. `refresh_tokens` (rotation & session revocation)
4. `services` (per-KG rates, min weight, duration)
5. `clothing_items` (11 clothing categories + weight estimation)
6. `orders` (`CINAX-00001` codes, authoritative pricing, coordinates, schedule)
7. `order_items`
8. `order_status_logs` (11-stage timeline audit log)
9. `payment_methods` (QRIS, OVO, DANA, GoPay, ShopeePay, Bank Transfer, Tokopedia, Gateway QRIS)
10. `payment_qr` (Admin-managed static QR images)
11. `payments` (`Unpaid`, `Pending`, `Paid`, `Failed`, `Rejected`, `Refunded`)
12. `payment_proofs`
13. `refunds`
14. `reviews`
15. `posts`
16. `post_images` (strictly owned by `post_id`)
17. `comments` (supports nested `parent_id` replies)
18. `comment_images` (strictly owned by `comment_id` — never overwrites `post_images`)
19. `post_likes`
20. `comment_likes`
21. `follows`
22. `notifications`
23. `settings` (user & system scopes)
24. `addresses`
25. `laundry_locations` (business location, radius, base delivery fee, hours)
26. `reports` (community moderation queue)

## Setup Commands

```sql
CREATE DATABASE demo_cinax CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
```

Then from `backend/`:

```bash
npm run migrate
npm run seed
npm run create-admin
```
