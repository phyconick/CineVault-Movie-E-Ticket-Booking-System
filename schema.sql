-- ============================================================
-- E-TICKET BOOKING SYSTEM - MOVIE CINEMA
-- Database: PostgreSQL / MySQL Compatible
-- ============================================================

-- -----------------------------------------------
-- 1. USERS
-- -----------------------------------------------
CREATE TABLE users (
    id            BIGINT PRIMARY KEY AUTO_INCREMENT,
    name          VARCHAR(100) NOT NULL,
    email         VARCHAR(150) UNIQUE NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    phone         VARCHAR(20),
    avatar_url    VARCHAR(500),
    is_verified   BOOLEAN DEFAULT FALSE,
    created_at    TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at    TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
);

-- -----------------------------------------------
-- 2. CITIES
-- -----------------------------------------------
CREATE TABLE cities (
    id         INT PRIMARY KEY AUTO_INCREMENT,
    name       VARCHAR(100) NOT NULL,
    state      VARCHAR(100),
    country    VARCHAR(100) DEFAULT 'India'
);

-- -----------------------------------------------
-- 3. CINEMAS / VENUES
-- -----------------------------------------------
CREATE TABLE cinemas (
    id         BIGINT PRIMARY KEY AUTO_INCREMENT,
    name       VARCHAR(200) NOT NULL,
    address    TEXT NOT NULL,
    city_id    INT NOT NULL,
    phone      VARCHAR(20),
    email      VARCHAR(150),
    amenities  JSON,               -- e.g. ["parking", "food_court", "dolby"]
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (city_id) REFERENCES cities(id)
);

-- -----------------------------------------------
-- 4. SCREENS (each cinema can have multiple screens)
-- -----------------------------------------------
CREATE TABLE screens (
    id              BIGINT PRIMARY KEY AUTO_INCREMENT,
    cinema_id       BIGINT NOT NULL,
    name            VARCHAR(50) NOT NULL,      -- e.g. "Screen 1", "Audi 2"
    screen_type     ENUM('2D','3D','IMAX','4DX','Dolby') DEFAULT '2D',
    total_rows      INT NOT NULL,
    seats_per_row   INT NOT NULL,
    total_capacity  INT GENERATED ALWAYS AS (total_rows * seats_per_row) STORED,
    FOREIGN KEY (cinema_id) REFERENCES cinemas(id)
);

-- -----------------------------------------------
-- 5. SEATS (per screen, defined once)
-- -----------------------------------------------
CREATE TABLE seats (
    id           BIGINT PRIMARY KEY AUTO_INCREMENT,
    screen_id    BIGINT NOT NULL,
    row_label    CHAR(2) NOT NULL,           -- A, B, C... AA, AB
    seat_number  INT NOT NULL,
    category     ENUM('recliner','premium','gold','silver') DEFAULT 'silver',
    is_active    BOOLEAN DEFAULT TRUE,
    UNIQUE KEY uq_seat (screen_id, row_label, seat_number),
    FOREIGN KEY (screen_id) REFERENCES screens(id)
);

-- -----------------------------------------------
-- 6. MOVIES
-- -----------------------------------------------
CREATE TABLE movies (
    id            BIGINT PRIMARY KEY AUTO_INCREMENT,
    title         VARCHAR(255) NOT NULL,
    description   TEXT,
    genre         VARCHAR(100),              -- Action, Drama, Comedy, etc.
    language      VARCHAR(50),              -- Hindi, English, Tamil
    duration_min  INT NOT NULL,             -- runtime in minutes
    rating        ENUM('U','UA','A','S') DEFAULT 'UA',
    release_date  DATE,
    poster_url    VARCHAR(500),
    trailer_url   VARCHAR(500),
    cast_info     JSON,                     -- [{"name": "...", "role": "..."}]
    is_active     BOOLEAN DEFAULT TRUE,
    created_at    TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- -----------------------------------------------
-- 7. SHOWS (scheduled screenings)
-- -----------------------------------------------
CREATE TABLE shows (
    id            BIGINT PRIMARY KEY AUTO_INCREMENT,
    movie_id      BIGINT NOT NULL,
    screen_id     BIGINT NOT NULL,
    show_date     DATE NOT NULL,
    show_time     TIME NOT NULL,
    language      VARCHAR(50),              -- overrides movie language (dubbed)
    format        ENUM('2D','3D','IMAX','4DX','Dolby') DEFAULT '2D',
    status        ENUM('active','cancelled','housefull','completed') DEFAULT 'active',
    created_at    TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (movie_id)  REFERENCES movies(id),
    FOREIGN KEY (screen_id) REFERENCES screens(id)
);

-- -----------------------------------------------
-- 8. SEAT PRICING (per show, per seat category)
-- -----------------------------------------------
CREATE TABLE show_pricing (
    id          BIGINT PRIMARY KEY AUTO_INCREMENT,
    show_id     BIGINT NOT NULL,
    category    ENUM('recliner','premium','gold','silver') NOT NULL,
    price       DECIMAL(10,2) NOT NULL,
    UNIQUE KEY uq_show_category (show_id, category),
    FOREIGN KEY (show_id) REFERENCES shows(id)
);

-- -----------------------------------------------
-- 9. SHOW SEAT AVAILABILITY (instance per show)
-- -----------------------------------------------
CREATE TABLE show_seats (
    id         BIGINT PRIMARY KEY AUTO_INCREMENT,
    show_id    BIGINT NOT NULL,
    seat_id    BIGINT NOT NULL,
    status     ENUM('available','reserved','booked') DEFAULT 'available',
    reserved_at TIMESTAMP NULL,             -- for temp hold during checkout
    UNIQUE KEY uq_show_seat (show_id, seat_id),
    FOREIGN KEY (show_id) REFERENCES shows(id),
    FOREIGN KEY (seat_id) REFERENCES seats(id)
);

-- -----------------------------------------------
-- 10. BOOKINGS
-- -----------------------------------------------
CREATE TABLE bookings (
    id              BIGINT PRIMARY KEY AUTO_INCREMENT,
    booking_ref     VARCHAR(20) UNIQUE NOT NULL,  -- e.g. "TKT2024001234"
    user_id         BIGINT NOT NULL,
    show_id         BIGINT NOT NULL,
    num_seats       INT NOT NULL,
    subtotal        DECIMAL(10,2) NOT NULL,
    convenience_fee DECIMAL(10,2) DEFAULT 0.00,
    gst             DECIMAL(10,2) DEFAULT 0.00,
    total_amount    DECIMAL(10,2) NOT NULL,
    booking_status  ENUM('pending','confirmed','cancelled','expired') DEFAULT 'pending',
    created_at      TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    confirmed_at    TIMESTAMP NULL,
    cancelled_at    TIMESTAMP NULL,
    FOREIGN KEY (user_id) REFERENCES users(id),
    FOREIGN KEY (show_id) REFERENCES shows(id)
);

-- -----------------------------------------------
-- 11. BOOKED SEATS (which seats per booking)
-- -----------------------------------------------
CREATE TABLE booking_seats (
    id           BIGINT PRIMARY KEY AUTO_INCREMENT,
    booking_id   BIGINT NOT NULL,
    show_seat_id BIGINT NOT NULL,
    seat_price   DECIMAL(10,2) NOT NULL,
    FOREIGN KEY (booking_id)   REFERENCES bookings(id),
    FOREIGN KEY (show_seat_id) REFERENCES show_seats(id)
);

-- -----------------------------------------------
-- 12. PAYMENTS (Razorpay)
-- -----------------------------------------------
CREATE TABLE payments (
    id                    BIGINT PRIMARY KEY AUTO_INCREMENT,
    booking_id            BIGINT NOT NULL,
    razorpay_order_id     VARCHAR(100) UNIQUE NOT NULL,  -- order_xxx from Razorpay
    razorpay_payment_id   VARCHAR(100),                  -- pay_xxx after success
    razorpay_signature    VARCHAR(255),                  -- HMAC signature
    amount                DECIMAL(10,2) NOT NULL,
    currency              VARCHAR(10) DEFAULT 'INR',
    status                ENUM('created','paid','failed','refunded') DEFAULT 'created',
    payment_method        VARCHAR(50),                   -- card, upi, netbanking, wallet
    paid_at               TIMESTAMP NULL,
    refunded_at           TIMESTAMP NULL,
    refund_id             VARCHAR(100),
    gateway_response      JSON,                          -- raw Razorpay response
    created_at            TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (booking_id) REFERENCES bookings(id)
);

-- -----------------------------------------------
-- 13. TICKETS (E-Tickets issued after payment)
-- -----------------------------------------------
CREATE TABLE tickets (
    id             BIGINT PRIMARY KEY AUTO_INCREMENT,
    booking_id     BIGINT NOT NULL,
    ticket_code    VARCHAR(50) UNIQUE NOT NULL,  -- unique QR code value
    qr_url         VARCHAR(500),                 -- generated QR image URL
    is_used        BOOLEAN DEFAULT FALSE,
    scanned_at     TIMESTAMP NULL,
    issued_at      TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (booking_id) REFERENCES bookings(id)
);

-- -----------------------------------------------
-- 14. COUPONS / OFFERS
-- -----------------------------------------------
CREATE TABLE coupons (
    id              BIGINT PRIMARY KEY AUTO_INCREMENT,
    code            VARCHAR(50) UNIQUE NOT NULL,
    discount_type   ENUM('flat','percent') DEFAULT 'flat',
    discount_value  DECIMAL(10,2) NOT NULL,
    min_amount      DECIMAL(10,2) DEFAULT 0,
    max_discount    DECIMAL(10,2),
    usage_limit     INT DEFAULT 1,
    used_count      INT DEFAULT 0,
    valid_from      DATE,
    valid_until     DATE,
    is_active       BOOLEAN DEFAULT TRUE
);

-- -----------------------------------------------
-- 15. REVIEWS
-- -----------------------------------------------
CREATE TABLE reviews (
    id         BIGINT PRIMARY KEY AUTO_INCREMENT,
    user_id    BIGINT NOT NULL,
    movie_id   BIGINT NOT NULL,
    rating     TINYINT CHECK (rating BETWEEN 1 AND 5),
    review     TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uq_user_movie (user_id, movie_id),
    FOREIGN KEY (user_id)  REFERENCES users(id),
    FOREIGN KEY (movie_id) REFERENCES movies(id)
);

-- ============================================================
-- INDEXES FOR PERFORMANCE
-- ============================================================
CREATE INDEX idx_shows_date       ON shows(show_date);
CREATE INDEX idx_shows_movie      ON shows(movie_id);
CREATE INDEX idx_shows_screen     ON shows(screen_id);
CREATE INDEX idx_show_seats_show  ON show_seats(show_id);
CREATE INDEX idx_show_seats_status ON show_seats(status);
CREATE INDEX idx_bookings_user    ON bookings(user_id);
CREATE INDEX idx_bookings_ref     ON bookings(booking_ref);
CREATE INDEX idx_payments_booking ON payments(booking_id);
CREATE INDEX idx_tickets_code     ON tickets(ticket_code);

-- ============================================================
-- SAMPLE DATA
-- ============================================================

INSERT INTO cities (name, state) VALUES
('Mumbai', 'Maharashtra'),
('Delhi', 'Delhi'),
('Bengaluru', 'Karnataka'),
('Chennai', 'Tamil Nadu'),
('Hyderabad', 'Telangana');

INSERT INTO movies (title, description, genre, language, duration_min, rating, release_date, poster_url) VALUES
('Kalki 2898-AD', 'A futuristic sci-fi epic set in the year 2898, blending mythology and technology.', 'Sci-Fi/Action', 'Hindi', 181, 'UA', '2024-06-27', 'https://via.placeholder.com/300x450/1a1a2e/e94560?text=KALKI'),
('Stree 2', 'The supernatural horror comedy returns with new twists and an all-star cast.', 'Horror/Comedy', 'Hindi', 144, 'UA', '2024-08-15', 'https://via.placeholder.com/300x450/0f3460/e94560?text=STREE+2'),
('Devara', 'An action thriller about a feared gangster whose legacy haunts his son.', 'Action/Thriller', 'Hindi', 166, 'UA', '2024-09-27', 'https://via.placeholder.com/300x450/16213e/e94560?text=DEVARA'),
('Singham Again', 'The iconic cop returns in a massive multi-starrer action extravaganza.', 'Action', 'Hindi', 156, 'UA', '2024-11-01', 'https://via.placeholder.com/300x450/1a1a2e/f5a623?text=SINGHAM');

INSERT INTO cinemas (name, address, city_id) VALUES
('PVR Cinemas - BKC', 'Bandra Kurla Complex, Mumbai', 1),
('INOX - Nariman Point', 'Marine Drive, Mumbai', 1),
('Cinepolis - Phoenix Mall', 'Lower Parel, Mumbai', 1);

INSERT INTO screens (cinema_id, name, screen_type, total_rows, seats_per_row) VALUES
(1, 'Screen 1', 'IMAX', 15, 20),
(1, 'Screen 2', '3D', 12, 18),
(2, 'Screen 1', 'Dolby', 14, 18),
(3, 'Screen 1', '2D', 10, 16);

-- ============================================================
-- STORED PROCEDURE: Generate show_seats for a show
-- ============================================================
DELIMITER $$
CREATE PROCEDURE GenerateShowSeats(IN p_show_id BIGINT, IN p_screen_id BIGINT)
BEGIN
    INSERT INTO show_seats (show_id, seat_id, status)
    SELECT p_show_id, id, 'available'
    FROM seats
    WHERE screen_id = p_screen_id AND is_active = TRUE;
END$$
DELIMITER ;

-- ============================================================
-- VIEW: Available shows with details
-- ============================================================
CREATE VIEW vw_show_details AS
SELECT
    s.id           AS show_id,
    m.title        AS movie_title,
    m.poster_url,
    m.duration_min,
    m.rating       AS movie_rating,
    s.show_date,
    s.show_time,
    s.format,
    s.language,
    s.status,
    c.name         AS cinema_name,
    c.address      AS cinema_address,
    ci.name        AS city,
    sc.name        AS screen_name,
    sc.screen_type,
    COUNT(CASE WHEN ss.status = 'available' THEN 1 END) AS available_seats
FROM shows s
JOIN movies m        ON s.movie_id = m.id
JOIN screens sc      ON s.screen_id = sc.id
JOIN cinemas c       ON sc.cinema_id = c.id
JOIN cities ci       ON c.city_id = ci.id
LEFT JOIN show_seats ss ON ss.show_id = s.id
WHERE s.status = 'active'
GROUP BY s.id;
