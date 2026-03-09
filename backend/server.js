const express = require('express');
const cors    = require('cors');
require('dotenv').config();

const app = express();
const db  = require('./db');

app.use(cors({
  origin: ['http://127.0.0.1:5500', 'http://localhost:5500']
}));
app.use(express.json());

// Routes
app.use('/api/shows',    require('./routes/shows'));
app.use('/api/bookings', require('./routes/bookings'));
app.use('/api/payments', require('./routes/payments'));

app.get('/', (req, res) => res.send('CineVault API running '));


async function syncShowDates() {
  try {
    const [result] = await db.query(
      `UPDATE shows SET show_date = CURDATE() WHERE show_date < CURDATE()`
    );
    console.log(`✅ Show dates synced — ${result.affectedRows} shows updated`);
  } catch (err) {
    console.error('❌ Date sync error:', err.message);
  }
}

const TWENTY_FOUR_HOURS = 24 * 60 * 60 * 1000;

app.listen(process.env.PORT, async () => {
  await syncShowDates();
  console.log(`🎬 Server running on http://localhost:${process.env.PORT}`);
  setInterval(syncShowDates, TWENTY_FOUR_HOURS);
});