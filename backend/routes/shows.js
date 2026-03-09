const express = require('express');
const router  = express.Router();
const db      = require('../db');

// GET /api/shows/movies
router.get('/movies', async (req, res) => {
  try {
    const [movies] = await db.query(
      'SELECT * FROM movies WHERE is_active = 1'
    );
    res.json(movies);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// GET /api/shows/movie/:id?date=YYYY-MM-DD
router.get('/movie/:id', async (req, res) => {
  try {
    const { id }   = req.params;
    const { date } = req.query;

    console.log('Fetching shows — movie:', id, 'date:', date);

    const [shows] = await db.query(`
      SELECT
        s.id            AS show_id,
        s.movie_id,
        m.title         AS movie_title,
        m.duration_min,
        m.rating        AS movie_rating,
        s.show_date,
        s.show_time,
        s.format,
        s.language,
        s.status,
        c.name          AS cinema_name,
        c.address       AS cinema_address,
        ci.name         AS city,
        sc.name         AS screen_name,
        sc.screen_type,
        COUNT(CASE WHEN ss.status = 'available' THEN 1 END) AS available_seats
      FROM shows s
      JOIN movies  m   ON m.id = s.movie_id
      JOIN screens sc  ON sc.id = s.screen_id
      JOIN cinemas c   ON c.id = sc.cinema_id
      JOIN cities  ci  ON ci.id = c.city_id
      LEFT JOIN show_seats ss ON ss.show_id = s.id
      WHERE s.movie_id = ?
        AND s.show_date = ?
        AND s.status    = 'active'
      GROUP BY
        s.id, s.movie_id, m.title, m.duration_min, m.rating,
        s.show_date, s.show_time, s.format, s.language, s.status,
        c.name, c.address, ci.name, sc.name, sc.screen_type
    `, [id, date]);

    console.log('Shows found:', shows.length);
    res.json(shows);

  } catch (err) {
    console.error('Shows error:', err.message);
    res.status(500).json({ error: err.message });
  }
});

// GET /
router.get('/:showId/seats', async (req, res) => {
  try {
    const [seats] = await db.query(`
      SELECT
        ss.id,
        s.row_label,
        s.seat_number,
        s.category,
        ss.status,
        sp.price
      FROM show_seats ss
      JOIN seats        s  ON s.id  = ss.seat_id
      JOIN show_pricing sp ON sp.show_id  = ss.show_id
                          AND sp.category = s.category
      WHERE ss.show_id = ?
      ORDER BY s.row_label, s.seat_number
    `, [req.params.showId]);

    res.json(seats);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;