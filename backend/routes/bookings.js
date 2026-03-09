const express = require('express');
const router  = express.Router();
const db      = require('../db');

// POST /api/bookings/create
router.post('/create', async (req, res) => {
  const { user_id, show_id, seats } = req.body;
  try {
    const subtotal    = seats.reduce((sum, s) => sum + s.price, 0);
    const convenience = seats.length * 30;
    const gst         = Math.round((subtotal + convenience) * 0.18);
    const total       = subtotal + convenience + gst;
    const booking_ref = 'TKT' + Date.now().toString().slice(-8);

    console.log('Creating booking:', booking_ref, 'total:', total);

    const [result] = await db.query(
      `INSERT INTO bookings
        (booking_ref, user_id, show_id, num_seats,
         subtotal, convenience_fee, gst, total_amount, booking_status)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, 'pending')`,
      [booking_ref, user_id||1, show_id,
       seats.length, subtotal, convenience, gst, total]
    );

    const booking_id = result.insertId;

    // Reserve seats
    for (const seat of seats) {
      if (seat.show_seat_id) {
        await db.query(
          `UPDATE show_seats SET status='reserved' WHERE id=?`,
          [seat.show_seat_id]
        );
        await db.query(
          `INSERT INTO booking_seats (booking_id, show_seat_id, seat_price)
           VALUES (?, ?, ?)`,
          [booking_id, seat.show_seat_id, seat.price]
        );
      }
    }

    console.log('✅ Booking created:', booking_id);
    res.json({ success:true, booking_id, booking_ref, total });

  } catch (err) {
    console.error('❌ Booking error:', err.message);
    res.status(500).json({ error: err.message });
  }
});

// GET /api/bookings/:ref
router.get('/:ref', async (req, res) => {
  try {
    const [rows] = await db.query(
      `SELECT b.*, m.title, s.show_date, s.show_time,
              s.format, c.name AS cinema_name
       FROM bookings b
       JOIN shows   s  ON b.show_id   = s.id
       JOIN movies  m  ON s.movie_id  = m.id
       JOIN screens sc ON s.screen_id = sc.id
       JOIN cinemas c  ON sc.cinema_id= c.id
       WHERE b.booking_ref = ?`,
      [req.params.ref]
    );
    if (!rows.length)
      return res.status(404).json({ error: 'Booking not found' });
    res.json(rows[0]);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;