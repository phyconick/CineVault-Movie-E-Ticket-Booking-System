# 🎬 CineVault — Movie E-Ticket Booking System

A full-stack web application for booking movie tickets online, 
built with Node.js, Express, MySQL and vanilla JavaScript.

## Authors

- [@phyconick](https://github.com/phyconick)

## ✨ Features

- 🎥 Browse now-showing movies with genre filters
- 📅 Select show dates and available time slots
- 💺 Interactive seat map with categories (Recliner, Premium, Gold, Silver)
- 💳 Real payment gateway integration via Razorpay
- 🎟️ E-Ticket generation with QR code after payment
- 🗄️ Full MySQL database with 15 tables
- 🔄 Auto daily show date sync
- 📱 Mobile responsive design

## 🛠️ Tech Stack

| Layer | Technology |
|---|---|
| Frontend | HTML, CSS, Vanilla JavaScript |
| Backend | Node.js, Express.js |
| Database | MySQL |
| Payment | Razorpay Payment Gateway |
| Tools | dotenv, mysql2, cors, crypto |

## 📁 Project Structure
```
cinevault/
├── index.html              # Frontend — all 5 pages
├── schema.sql              # Complete MySQL database schema
└── backend/
    ├── server.js           # Express server entry point
    ├── db.js               # MySQL connection pool
    ├── .env                # Environment variables (not committed)
    └── routes/
        ├── shows.js        # Movies and shows API
        ├── bookings.js     # Booking creation API
        └── payments.js     # Razorpay integration API
```

## 🗄️ Database Schema

15 tables covering the complete booking lifecycle:

- **users** — customer accounts
- **cities, cinemas, screens, seats** — venue structure
- **movies, shows, show_pricing, show_seats** — scheduling
- **bookings, booking_seats** — reservation management
- **payments** — Razorpay transaction records
- **tickets** — e-ticket generation
- **coupons, reviews** — offers and ratings

## 🚀 Getting Started

### Prerequisites
- Node.js v18+
- MySQL 8.0+
- Razorpay account (free)

### Installation

**1. Clone the repository**
```bash
git clone https://github.com/phyconick/CineVault-Movie-E-Ticket-Booking-System.git
cd cinevault
```

**2. Setup the database**
```bash
mysql -u root -p
```
```sql
CREATE DATABASE cinevault;
USE cinevault;
source schema.sql
```

**3. Install backend dependencies**
```bash
cd backend
npm install
```

**4. Configure environment variables**

Create `backend/.env`:
```env
PORT=5000
DB_HOST=localhost
DB_USER=root
DB_PASSWORD=your_mysql_password
DB_NAME=cinevault
RAZORPAY_KEY_ID=rzp_test_xxxxxxxxxxxxxxxxxx
RAZORPAY_KEY_SECRET=xxxxxxxxxxxxxxxxxxxxxxxx
```

**5. Start the backend server**
```bash
node server.js
```

**6. Open the frontend**

Open `index.html` with Live Server in VS Code or visit:
```
http://127.0.0.1:5500/index.html
```

## 💳 Test Payment Details
```
Card Number : 4111 1111 1111 1111
Expiry      : 12/26
CVV         : 123
OTP         : 1234

UPI ID      : success@razorpay
```

## 📸 Pages

| Page | Description |
|---|---|
| Home | Movie listings with search and filters |
| Event Detail | Movie info, date picker, show times by cinema |
| Seat Selection | Interactive seat map with live pricing |
| Checkout | Contact details, coupon codes, order summary |
| Confirmation | E-ticket with QR code and booking reference |

## 🔑 API Endpoints
```
GET  /api/shows/movies              → fetch all active movies
GET  /api/shows/movie/:id?date=     → fetch shows by movie and date
GET  /api/shows/:showId/seats       → fetch seat availability
POST /api/bookings/create           → create a new booking
POST /api/payments/create-order     → create Razorpay order
POST /api/payments/verify           → verify payment signature
```

## ⚙️ Environment Variables

| Variable | Description |
|---|---|
| PORT | Backend server port (default 5000) |
| DB_HOST | MySQL host (localhost) |
| DB_USER | MySQL username |
| DB_PASSWORD | MySQL password |
| DB_NAME | Database name (cinevault) |
| RAZORPAY_KEY_ID | Razorpay API key ID |
| RAZORPAY_KEY_SECRET | Razorpay API secret key |

## 📝 Important Notes

- Never commit your `.env` file — add it to `.gitignore`
- Use Razorpay **test keys** during development
- Switch to Razorpay **live keys** only after completing KYC

## 🙏 Acknowledgements

- [Razorpay](https://razorpay.com) — Payment gateway
- [MySQL](https://mysql.com) — Database
- [Express.js](https://expressjs.com) — Backend framework








## License

[MIT](https://choosealicense.com/licenses/mit/)-- free to use and modify

