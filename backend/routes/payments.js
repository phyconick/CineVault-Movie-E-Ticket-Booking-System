const express  = require('express');
const router   = express.Router();
const Razorpay = require('razorpay');
const crypto   = require('crypto');
const db       = require('../db');
require('dotenv').config();
console.log('Razorpay Keys:', {
  key_id:     process.env.RAZORPAY_KEY_ID ? '✅ SET' : '❌ NOT SET',
  key_secret: process.env.RAZORPAY_KEY_SECRET ? '✅ SET' : '❌ NOT SET'
});
const razorpay = new Razorpay({
  key_id:     process.env.RAZORPAY_KEY_ID,
  key_secret: process.env.RAZORPAY_KEY_SECRET,
});

// POST /api/payments/create-order
router.post('/create-order', async (req, res) => {
  const { booking_id, amount } = req.body;
  try {
    console.log('Creating order — booking:', booking_id, 'amount:', amount);

    const order = await razorpay.orders.create({
      amount:   Math.round(amount * 100),
      currency: 'INR',
      receipt:  `booking_${booking_id}`,
      notes:    { booking_id }
    });

    console.log('✅ Order created:', order.id);

    await db.query(
      `INSERT INTO payments (booking_id, razorpay_order_id, amount, status)
       VALUES (?, ?, ?, 'created')`,
      [booking_id, order.id, amount]
    );

    res.json({
      order_id:  order.id,
      amount:    order.amount,
      currency:  order.currency,
      key_id:    process.env.RAZORPAY_KEY_ID
    });

  } catch (err) {
  console.error('❌ Create order error:', err);
  res.status(500).json({ error: err.message || JSON.stringify(err) });
  }
});

// POST /api/payments/verify
router.post('/verify', async (req, res) => {
  const { razorpay_order_id, razorpay_payment_id, razorpay_signature } = req.body;
  try {
    console.log('Verifying payment:', razorpay_payment_id);

    // Verify HMAC signature
    const body     = razorpay_order_id + '|' + razorpay_payment_id;
    const expected = crypto
      .createHmac('sha256', process.env.RAZORPAY_KEY_SECRET)
      .update(body)
      .digest('hex');

    if (expected !== razorpay_signature) {
      console.error('❌ Signature mismatch!');
      return res.status(400).json({ success: false, message: 'Invalid signature' });
    }

    console.log('✅ Signature verified!');

    // Update payment status
    await db.query(
      `UPDATE payments
       SET razorpay_payment_id = ?,
           razorpay_signature  = ?,
           status              = 'paid',
           paid_at             = NOW()
       WHERE razorpay_order_id = ?`,
      [razorpay_payment_id, razorpay_signature, razorpay_order_id]
    );

    // Confirm booking
    await db.query(
      `UPDATE bookings
       SET booking_status = 'confirmed',
           confirmed_at   = NOW()
       WHERE id = (
         SELECT booking_id FROM payments
         WHERE razorpay_order_id = ?
       )`,
      [razorpay_order_id]
    );

    // Generate ticket
    const ticketCode = 'TKT' + Date.now() +
      Math.random().toString(36).slice(2,6).toUpperCase();

    await db.query(
      `INSERT INTO tickets (booking_id, ticket_code, issued_at)
       SELECT booking_id, ?, NOW()
       FROM payments WHERE razorpay_order_id = ?`,
      [ticketCode, razorpay_order_id]
    );

    console.log('✅ Ticket generated:', ticketCode);

    res.json({
      success:    true,
      payment_id: razorpay_payment_id,
      ticket:     ticketCode
    });

  } catch (err) {
    console.error('❌ Verify error:', err.message);
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;