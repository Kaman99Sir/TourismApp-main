
-- =====================================================================
-- AFRI-TRAVEL (Uganda) — Advanced MySQL Database Schema
-- Engine: InnoDB, Charset: utf8mb4, Collation: utf8mb4_0900_ai_ci
-- MySQL 8.0+ recommended
-- =====================================================================

-- Safety first
SET NAMES utf8mb4 COLLATE utf8mb4_0900_ai_ci;
SET FOREIGN_KEY_CHECKS = 0;

-- Create database (optional)
-- CREATE DATABASE IF NOT EXISTS afritravel CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
-- USE afritravel;

-- =====================================================================
-- 1) Utility
-- =====================================================================

CREATE TABLE IF NOT EXISTS app_settings (
  `key`           VARCHAR(100) PRIMARY KEY,
  `value`         JSON NOT NULL,
  `updated_at`    TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  `created_at`    TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS districts (
  id              BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  name            VARCHAR(160) NOT NULL,
  region          VARCHAR(120) NULL,
  geo             JSON NULL,
  created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uk_district_name (name)
) ENGINE=InnoDB;

-- =====================================================================
-- 2) Users, Auth, RBAC
-- =====================================================================

CREATE TABLE IF NOT EXISTS users (
  id              BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  name            VARCHAR(120) NOT NULL,
  email           VARCHAR(160) UNIQUE,
  phone           VARCHAR(40),
  password_hash   VARCHAR(255) NOT NULL,
  role            ENUM('tourist','operator','hotel_manager','admin','super_admin') DEFAULT 'tourist',
  status          ENUM('active','suspended') DEFAULT 'active',
  email_verified_at DATETIME NULL,
  phone_verified_at DATETIME NULL,
  last_login_at   DATETIME NULL,
  created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  INDEX idx_users_role (role),
  INDEX idx_users_status (status),
  INDEX idx_users_email (email)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS profiles (
  user_id         BIGINT UNSIGNED PRIMARY KEY,
  bio             TEXT NULL,
  languages       JSON NULL,
  preferences     JSON NULL,
  avatar_path     VARCHAR(255) NULL,
  marketing_opt_in TINYINT(1) DEFAULT 0,
  created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_profiles_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS sessions (
  id              VARCHAR(128) PRIMARY KEY,
  user_id         BIGINT UNSIGNED NULL,
  ip_address      VARBINARY(16) NULL,
  user_agent      VARCHAR(255) NULL,
  payload         JSON NOT NULL,
  last_activity   TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_sessions_user (user_id),
  CONSTRAINT fk_sessions_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS password_resets (
  id              BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  user_id         BIGINT UNSIGNED NOT NULL,
  token           CHAR(64) NOT NULL,
  expires_at      DATETIME NOT NULL,
  used_at         DATETIME NULL,
  created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_pw_user (user_id),
  INDEX idx_pw_token (token),
  CONSTRAINT fk_pw_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- Optional granular RBAC
CREATE TABLE IF NOT EXISTS roles (
  id          BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  name        VARCHAR(80) NOT NULL,
  slug        VARCHAR(80) NOT NULL UNIQUE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS permissions (
  id          BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  name        VARCHAR(120) NOT NULL,
  slug        VARCHAR(120) NOT NULL UNIQUE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS role_user (
  user_id     BIGINT UNSIGNED NOT NULL,
  role_id     BIGINT UNSIGNED NOT NULL,
  PRIMARY KEY (user_id, role_id),
  CONSTRAINT fk_ru_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  CONSTRAINT fk_ru_role FOREIGN KEY (role_id) REFERENCES roles(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS permission_role (
  permission_id BIGINT UNSIGNED NOT NULL,
  role_id       BIGINT UNSIGNED NOT NULL,
  PRIMARY KEY (permission_id, role_id),
  CONSTRAINT fk_pr_perm FOREIGN KEY (permission_id) REFERENCES permissions(id) ON DELETE CASCADE,
  CONSTRAINT fk_pr_role FOREIGN KEY (role_id) REFERENCES roles(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- =====================================================================
-- 3) Operators & Verification
-- =====================================================================

CREATE TABLE IF NOT EXISTS operators (
  id              BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  user_id         BIGINT UNSIGNED NOT NULL,
  legal_name      VARCHAR(160),
  brand_name      VARCHAR(160),
  tin             VARCHAR(60) NULL,
  address         VARCHAR(255) NULL,
  contact_email   VARCHAR(160) NULL,
  contact_phone   VARCHAR(40) NULL,
  status          ENUM('pending','approved','rejected','suspended') DEFAULT 'pending',
  rating_avg      DECIMAL(3,2) NOT NULL DEFAULT 0.00,
  rating_count    INT UNSIGNED NOT NULL DEFAULT 0,
  payout_account  JSON NULL,
  verified_at     DATETIME NULL,
  created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  INDEX idx_ops_user (user_id),
  INDEX idx_ops_status (status),
  CONSTRAINT fk_ops_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS operator_documents (
  id              BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  operator_id     BIGINT UNSIGNED NOT NULL,
  type            ENUM('certificate','license','permit','ID','other') NOT NULL,
  file_path       VARCHAR(255) NOT NULL,
  status          ENUM('pending','approved','rejected') DEFAULT 'pending',
  notes           VARCHAR(255) NULL,
  created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  INDEX idx_opdocs_operator (operator_id),
  INDEX idx_opdocs_status (status),
  CONSTRAINT fk_opdocs_op FOREIGN KEY (operator_id) REFERENCES operators(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS operator_verifications (
  id              BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  operator_id     BIGINT UNSIGNED NOT NULL,
  submitted_at    DATETIME NOT NULL,
  reviewed_by     BIGINT UNSIGNED NULL,
  reviewed_at     DATETIME NULL,
  decision        ENUM('approved','rejected') NULL,
  remarks         TEXT NULL,
  created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_opver_operator (operator_id),
  INDEX idx_opver_reviewed_by (reviewed_by),
  CONSTRAINT fk_opver_operator FOREIGN KEY (operator_id) REFERENCES operators(id) ON DELETE CASCADE,
  CONSTRAINT fk_opver_reviewer FOREIGN KEY (reviewed_by) REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB;

-- =====================================================================
-- 4) Hotels & Rooms
-- =====================================================================

CREATE TABLE IF NOT EXISTS hotels (
  id              BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  manager_user_id BIGINT UNSIGNED NOT NULL,
  name            VARCHAR(160) NOT NULL,
  description     TEXT NULL,
  address         VARCHAR(255) NULL,
  district_id     BIGINT UNSIGNED NULL,
  geo_lat         DECIMAL(9,6) NULL,
  geo_lng         DECIMAL(9,6) NULL,
  policies        JSON NULL,
  amenities       JSON NULL,
  status          ENUM('draft','pending','approved','rejected') DEFAULT 'draft',
  star_rating     TINYINT UNSIGNED NULL,
  rating_avg      DECIMAL(3,2) NOT NULL DEFAULT 0.00,
  rating_count    INT UNSIGNED NOT NULL DEFAULT 0,
  created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  INDEX idx_hotels_manager (manager_user_id),
  INDEX idx_hotels_status (status),
  INDEX idx_hotels_district (district_id),
  FULLTEXT INDEX ftx_hotels_name_desc (name, description),
  CONSTRAINT fk_hotels_manager FOREIGN KEY (manager_user_id) REFERENCES users(id) ON DELETE CASCADE,
  CONSTRAINT fk_hotels_district FOREIGN KEY (district_id) REFERENCES districts(id) ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS hotel_images (
  id              BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  hotel_id        BIGINT UNSIGNED NOT NULL,
  file_path       VARCHAR(255) NOT NULL,
  alt_text        VARCHAR(160) NULL,
  is_cover        TINYINT(1) NOT NULL DEFAULT 0,
  sort_order      SMALLINT UNSIGNED NOT NULL DEFAULT 0,
  created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_hotel_img (hotel_id),
  CONSTRAINT fk_hotel_img_h FOREIGN KEY (hotel_id) REFERENCES hotels(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS rooms (
  id              BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  hotel_id        BIGINT UNSIGNED NOT NULL,
  name            VARCHAR(120) NOT NULL,
  occupancy_adults TINYINT UNSIGNED DEFAULT 2,
  occupancy_children TINYINT UNSIGNED DEFAULT 0,
  bed_type        VARCHAR(60) NULL,
  amenities       JSON NULL,
  area_sq_m       SMALLINT UNSIGNED NULL,
  refundable      TINYINT(1) NOT NULL DEFAULT 1,
  base_rate_cents INT NOT NULL,
  currency        CHAR(3) NOT NULL DEFAULT 'UGX',
  status          ENUM('active','inactive') DEFAULT 'active',
  created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  INDEX idx_rooms_hotel (hotel_id),
  CONSTRAINT fk_rooms_hotel FOREIGN KEY (hotel_id) REFERENCES hotels(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS room_rate_plans (
  id              BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  room_id         BIGINT UNSIGNED NOT NULL,
  name            VARCHAR(120) NOT NULL,
  description     TEXT NULL,
  meal_plan       ENUM('none','breakfast','half_board','full_board') DEFAULT 'none',
  cancel_policy   JSON NULL,
  created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_rate_room (room_id),
  CONSTRAINT fk_rate_room FOREIGN KEY (room_id) REFERENCES rooms(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS room_availability (
  id              BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  room_id         BIGINT UNSIGNED NOT NULL,
  date            DATE NOT NULL,
  total           SMALLINT UNSIGNED NOT NULL,
  allocated       SMALLINT UNSIGNED NOT NULL DEFAULT 0,
  blocked         SMALLINT UNSIGNED NOT NULL DEFAULT 0,
  price_override_cents INT NULL,
  UNIQUE KEY uk_room_date (room_id, date),
  INDEX idx_room_date (room_id, date),
  CONSTRAINT fk_ravail_room FOREIGN KEY (room_id) REFERENCES rooms(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- =====================================================================
-- 5) Destinations, Attractions, Tags
-- =====================================================================

CREATE TABLE IF NOT EXISTS destinations (
  id              BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  name            VARCHAR(160) NOT NULL,
  slug            VARCHAR(200) NOT NULL UNIQUE,
  summary         VARCHAR(255) NULL,
  description     TEXT NULL,
  district_id     BIGINT UNSIGNED NULL,
  geo_lat         DECIMAL(9,6) NULL,
  geo_lng         DECIMAL(9,6) NULL,
  tags            JSON NULL,
  visibility      ENUM('public','hidden') DEFAULT 'public',
  created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FULLTEXT INDEX ftx_dest_name_desc (name, summary, description),
  INDEX idx_dest_district (district_id),
  CONSTRAINT fk_dest_district FOREIGN KEY (district_id) REFERENCES districts(id) ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS attractions (
  id              BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  destination_id  BIGINT UNSIGNED NOT NULL,
  name            VARCHAR(160) NOT NULL,
  description     TEXT NULL,
  opening_hours   JSON NULL,
  fees            JSON NULL,
  images          JSON NULL,
  created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  INDEX idx_attr_dest (destination_id),
  CONSTRAINT fk_attr_dest FOREIGN KEY (destination_id) REFERENCES destinations(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- Tagging (optional many-to-many)
CREATE TABLE IF NOT EXISTS tags (
  id          BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  name        VARCHAR(100) NOT NULL UNIQUE,
  type        ENUM('tour','hotel','event','destination','attraction') NOT NULL
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS taggables (
  tag_id      BIGINT UNSIGNED NOT NULL,
  entity_type ENUM('tour','hotel','event','destination','attraction') NOT NULL,
  entity_id   BIGINT UNSIGNED NOT NULL,
  PRIMARY KEY (tag_id, entity_type, entity_id),
  CONSTRAINT fk_tags_tag FOREIGN KEY (tag_id) REFERENCES tags(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- =====================================================================
-- 6) Tours & Events
-- =====================================================================

CREATE TABLE IF NOT EXISTS tours (
  id              BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  operator_id     BIGINT UNSIGNED NOT NULL,
  destination_id  BIGINT UNSIGNED NULL,
  title           VARCHAR(180) NOT NULL,
  slug            VARCHAR(200) UNIQUE,
  description     TEXT,
  duration_hours  SMALLINT UNSIGNED NULL,
  difficulty      ENUM('easy','moderate','hard') DEFAULT 'easy',
  includes        JSON NULL,
  excludes        JSON NULL,
  min_age         TINYINT UNSIGNED NULL,
  max_group_size  SMALLINT UNSIGNED NULL,
  base_price_cents INT NOT NULL,
  currency        CHAR(3) NOT NULL DEFAULT 'UGX',
  status          ENUM('draft','pending','approved','rejected') DEFAULT 'pending',
  rating_avg      DECIMAL(3,2) DEFAULT 0.00,
  rating_count    INT UNSIGNED DEFAULT 0,
  created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  INDEX idx_tours_operator (operator_id),
  INDEX idx_tours_destination (destination_id),
  FULLTEXT INDEX ftx_tours_text (title, description),
  CONSTRAINT fk_tours_operator FOREIGN KEY (operator_id) REFERENCES users(id) ON DELETE CASCADE,
  CONSTRAINT fk_tours_destination FOREIGN KEY (destination_id) REFERENCES destinations(id) ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS tour_schedules (
  id              BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  tour_id         BIGINT UNSIGNED NOT NULL,
  start_date      DATE NOT NULL,
  end_date        DATE NULL,
  capacity_total  SMALLINT UNSIGNED NOT NULL,
  capacity_booked SMALLINT UNSIGNED NOT NULL DEFAULT 0,
  price_override_cents INT NULL,
  created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  INDEX idx_toursched_tour (tour_id),
  INDEX idx_toursched_dates (start_date, end_date),
  CONSTRAINT fk_toursched_tour FOREIGN KEY (tour_id) REFERENCES tours(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS events (
  id              BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  organizer_operator_id BIGINT UNSIGNED NOT NULL,
  title           VARCHAR(180) NOT NULL,
  slug            VARCHAR(200) UNIQUE,
  venue           VARCHAR(200) NULL,
  geo_lat         DECIMAL(9,6) NULL,
  geo_lng         DECIMAL(9,6) NULL,
  start_at        DATETIME NOT NULL,
  end_at          DATETIME NOT NULL,
  capacity_total  INT UNSIGNED NOT NULL,
  capacity_booked INT UNSIGNED NOT NULL DEFAULT 0,
  base_price_cents INT NOT NULL,
  currency        CHAR(3) NOT NULL DEFAULT 'UGX',
  status          ENUM('draft','pending','approved','rejected') DEFAULT 'pending',
  tags            JSON NULL,
  created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  INDEX idx_events_operator (organizer_operator_id),
  INDEX idx_events_times (start_at, end_at),
  FULLTEXT INDEX ftx_events_text (title, venue),
  CONSTRAINT fk_events_operator FOREIGN KEY (organizer_operator_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS event_tickets (
  id              BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  event_id        BIGINT UNSIGNED NOT NULL,
  name            VARCHAR(160) NOT NULL,
  price_cents     INT NOT NULL,
  currency        CHAR(3) NOT NULL DEFAULT 'UGX',
  quota_total     INT UNSIGNED NOT NULL,
  quota_sold      INT UNSIGNED NOT NULL DEFAULT 0,
  created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_ticket_event (event_id),
  CONSTRAINT fk_ticket_event FOREIGN KEY (event_id) REFERENCES events(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- =====================================================================
-- 7) Bookings, Payments, Refunds, Disputes
-- =====================================================================

CREATE TABLE IF NOT EXISTS bookings (
  id              BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  user_id         BIGINT UNSIGNED NOT NULL,
  bookable_type   ENUM('tour','event','room') NOT NULL,
  bookable_id     BIGINT UNSIGNED NOT NULL,
  status          ENUM('pending','held','confirmed','cancelled','refunded','expired') DEFAULT 'pending',
  starts_at       DATETIME NULL,
  ends_at         DATETIME NULL,
  pax_adults      TINYINT UNSIGNED DEFAULT 1,
  pax_children    TINYINT UNSIGNED DEFAULT 0,
  subtotal_cents  INT NOT NULL DEFAULT 0,
  fees_cents      INT NOT NULL DEFAULT 0,
  taxes_cents     INT NOT NULL DEFAULT 0,
  total_cents     INT NOT NULL,
  currency        CHAR(3) NOT NULL DEFAULT 'UGX',
  payment_status  ENUM('unpaid','authorized','captured','partially_refunded','refunded') DEFAULT 'unpaid',
  hold_expires_at DATETIME NULL,
  created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  INDEX idx_book_user (user_id),
  INDEX idx_book_type_id (bookable_type, bookable_id),
  INDEX idx_book_status (status),
  INDEX idx_book_payment_status (payment_status),
  CONSTRAINT fk_book_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS booking_items (
  id              BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  booking_id      BIGINT UNSIGNED NOT NULL,
  name            VARCHAR(200) NOT NULL,
  qty             INT UNSIGNED NOT NULL DEFAULT 1,
  unit_price_cents INT NOT NULL,
  total_cents     INT NOT NULL,
  meta            JSON NULL,
  INDEX idx_bitems_booking (booking_id),
  CONSTRAINT fk_bitems_booking FOREIGN KEY (booking_id) REFERENCES bookings(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS payments (
  id              BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  booking_id      BIGINT UNSIGNED NOT NULL,
  provider        ENUM('card','mtn_momo','airtel_money','bank') NOT NULL,
  external_ref    VARCHAR(120) NULL,
  amount_cents    INT NOT NULL,
  currency        CHAR(3) NOT NULL,
  status          ENUM('initiated','authorized','captured','failed','refunded') DEFAULT 'initiated',
  paid_at         DATETIME NULL,
  raw_payload     JSON NULL,
  created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  INDEX idx_pay_booking (booking_id),
  INDEX idx_pay_provider (provider),
  INDEX idx_pay_status (status),
  CONSTRAINT fk_pay_booking FOREIGN KEY (booking_id) REFERENCES bookings(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS refunds (
  id              BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  payment_id      BIGINT UNSIGNED NOT NULL,
  amount_cents    INT NOT NULL,
  reason          VARCHAR(255) NULL,
  status          ENUM('requested','processed','failed') DEFAULT 'requested',
  processed_at    DATETIME NULL,
  created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_ref_payment (payment_id),
  CONSTRAINT fk_ref_payment FOREIGN KEY (payment_id) REFERENCES payments(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS disputes (
  id              BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  booking_id      BIGINT UNSIGNED NOT NULL,
  opened_by       BIGINT UNSIGNED NOT NULL,
  message         TEXT NOT NULL,
  status          ENUM('open','in_review','resolved','rejected') DEFAULT 'open',
  resolution_note TEXT NULL,
  created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  INDEX idx_disp_booking (booking_id),
  CONSTRAINT fk_disp_booking FOREIGN KEY (booking_id) REFERENCES bookings(id) ON DELETE CASCADE,
  CONSTRAINT fk_disp_user FOREIGN KEY (opened_by) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- =====================================================================
-- 8) Reviews, Favorites, Messages, Notifications
-- =====================================================================

CREATE TABLE IF NOT EXISTS reviews (
  id              BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  user_id         BIGINT UNSIGNED NOT NULL,
  reviewable_type ENUM('tour','hotel','event') NOT NULL,
  reviewable_id   BIGINT UNSIGNED NOT NULL,
  rating          TINYINT UNSIGNED NOT NULL CHECK (rating BETWEEN 1 AND 5),
  title           VARCHAR(160) NULL,
  body            TEXT NULL,
  photos          JSON NULL,
  is_verified     TINYINT(1) NOT NULL DEFAULT 0,
  status          ENUM('pending','approved','rejected') DEFAULT 'pending',
  created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  INDEX idx_reviews_user (user_id),
  INDEX idx_reviews_target (reviewable_type, reviewable_id),
  INDEX idx_reviews_status (status),
  CONSTRAINT fk_reviews_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS favorites (
  id              BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  user_id         BIGINT UNSIGNED NOT NULL,
  favoritable_type ENUM('tour','hotel','event','destination') NOT NULL,
  favoritable_id  BIGINT UNSIGNED NOT NULL,
  created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uk_fav (user_id, favoritable_type, favoritable_id),
  CONSTRAINT fk_fav_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS message_threads (
  id              BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  subject         VARCHAR(200) NULL,
  participants    JSON NOT NULL, -- [user_ids]
  last_message_at DATETIME NULL,
  created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS messages (
  id              BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  thread_id       BIGINT UNSIGNED NOT NULL,
  sender_id       BIGINT UNSIGNED NOT NULL,
  body            TEXT NOT NULL,
  attachments     JSON NULL,
  sent_at         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_msg_thread (thread_id),
  INDEX idx_msg_sender (sender_id),
  CONSTRAINT fk_msg_thread FOREIGN KEY (thread_id) REFERENCES message_threads(id) ON DELETE CASCADE,
  CONSTRAINT fk_msg_sender FOREIGN KEY (sender_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS notifications (
  id              BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  user_id         BIGINT UNSIGNED NOT NULL,
  channel         ENUM('email','sms','inapp') NOT NULL,
  template        VARCHAR(120) NOT NULL,
  payload         JSON NOT NULL,
  sent_at         DATETIME NULL,
  status          ENUM('queued','sent','failed') DEFAULT 'queued',
  created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_notif_user (user_id),
  CONSTRAINT fk_notif_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- =====================================================================
-- 9) Media, Audit, Rankings, Promos, Webhooks
-- =====================================================================

CREATE TABLE IF NOT EXISTS media (
  id              BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  owner_type      ENUM('tour','hotel','event','destination','attraction','operator','user') NOT NULL,
  owner_id        BIGINT UNSIGNED NOT NULL,
  path            VARCHAR(255) NOT NULL,
  mime            VARCHAR(80) NOT NULL,
  size_bytes      INT UNSIGNED NOT NULL,
  alt_text        VARCHAR(160) NULL,
  sort_order      SMALLINT UNSIGNED NOT NULL DEFAULT 0,
  created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_media_owner (owner_type, owner_id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS audit_logs (
  id              BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  actor_id        BIGINT UNSIGNED NULL,
  action          VARCHAR(120) NOT NULL,
  entity_type     VARCHAR(60) NULL,
  entity_id       BIGINT UNSIGNED NULL,
  ip              VARBINARY(16) NULL,
  user_agent      VARCHAR(255) NULL,
  before_state    JSON NULL,
  after_state     JSON NULL,
  created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_audit_actor (actor_id),
  INDEX idx_audit_entity (entity_type, entity_id),
  CONSTRAINT fk_audit_actor FOREIGN KEY (actor_id) REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS rankings_cache (
  id              BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  entity_type     ENUM('tour','hotel','event') NOT NULL,
  entity_id       BIGINT UNSIGNED NOT NULL,
  composite_score DECIMAL(6,4) NOT NULL,
  factors         JSON NULL,
  computed_at     DATETIME NOT NULL,
  UNIQUE KEY uk_rank (entity_type, entity_id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS promo_codes (
  id              BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  code            VARCHAR(40) NOT NULL UNIQUE,
  type            ENUM('percent','fixed') NOT NULL,
  value_cents     INT NOT NULL DEFAULT 0,
  percent_off     DECIMAL(5,2) NULL,
  max_uses        INT UNSIGNED NULL,
  used_count      INT UNSIGNED NOT NULL DEFAULT 0,
  starts_at       DATETIME NULL,
  ends_at         DATETIME NULL,
  created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS booking_promos (
  booking_id      BIGINT UNSIGNED NOT NULL,
  promo_id        BIGINT UNSIGNED NOT NULL,
  discount_cents  INT NOT NULL,
  PRIMARY KEY (booking_id, promo_id),
  CONSTRAINT fk_bpromo_booking FOREIGN KEY (booking_id) REFERENCES bookings(id) ON DELETE CASCADE,
  CONSTRAINT fk_bpromo_promo FOREIGN KEY (promo_id) REFERENCES promo_codes(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS webhooks_log (
  id              BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  provider        ENUM('card','mtn_momo','airtel_money','bank') NOT NULL,
  event_type      VARCHAR(120) NOT NULL,
  external_id     VARCHAR(120) NULL,
  payload         JSON NOT NULL,
  signature_ok    TINYINT(1) NOT NULL DEFAULT 0,
  processed_ok    TINYINT(1) NOT NULL DEFAULT 0,
  created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_webhook_provider (provider),
  INDEX idx_webhook_external (external_id)
) ENGINE=InnoDB;

-- =====================================================================
-- 10) Views & Helpers
-- =====================================================================

-- Unified search materialized view alternative: use this view for quick search results
CREATE OR REPLACE VIEW v_search_catalog AS
SELECT 'tour' AS entity_type, t.id AS entity_id, t.title AS title, t.description AS description,
       t.base_price_cents AS price_cents, t.currency, t.rating_avg, t.rating_count,
       d.name AS location_name, NULL AS venue, NULL AS start_at, NULL AS end_at
FROM tours t LEFT JOIN destinations d ON d.id = t.destination_id WHERE t.status='approved'
UNION ALL
SELECT 'hotel', h.id, h.name, h.description, r.base_rate_cents, COALESCE(r.currency,'UGX'),
       h.rating_avg, h.rating_count, d2.name, NULL, NULL, NULL
FROM hotels h
LEFT JOIN districts d2 ON d2.id = h.district_id
LEFT JOIN (SELECT hotel_id, MIN(base_rate_cents) AS base_rate_cents, MAX(currency) AS currency FROM rooms GROUP BY hotel_id) r
  ON r.hotel_id = h.id
WHERE h.status='approved'
UNION ALL
SELECT 'event', e.id, e.title, NULL, e.base_price_cents, e.currency, 0, 0, e.venue, e.venue, e.start_at, e.end_at
FROM events e WHERE e.status='approved';

-- =====================================================================
-- 11) Triggers (lightweight examples)
-- =====================================================================

-- Keep tour rating cache in sync when a review is approved
DROP TRIGGER IF EXISTS trg_reviews_after_insert;
DELIMITER $$
CREATE TRIGGER trg_reviews_after_insert
AFTER INSERT ON reviews FOR EACH ROW
BEGIN
  IF NEW.status = 'approved' THEN
    IF NEW.reviewable_type = 'tour' THEN
      UPDATE tours SET rating_avg = (
        SELECT COALESCE(AVG(rating),0) FROM reviews
        WHERE reviewable_type='tour' AND reviewable_id=NEW.reviewable_id AND status='approved'
      ), rating_count = (
        SELECT COUNT(*) FROM reviews
        WHERE reviewable_type='tour' AND reviewable_id=NEW.reviewable_id AND status='approved'
      ) WHERE id=NEW.reviewable_id;
    ELSEIF NEW.reviewable_type = 'hotel' THEN
      UPDATE hotels SET rating_avg = (
        SELECT COALESCE(AVG(rating),0) FROM reviews
        WHERE reviewable_type='hotel' AND reviewable_id=NEW.reviewable_id AND status='approved'
      ), rating_count = (
        SELECT COUNT(*) FROM reviews
        WHERE reviewable_type='hotel' AND reviewable_id=NEW.reviewable_id AND status='approved'
      ) WHERE id=NEW.reviewable_id;
    END IF;
  END IF;
END$$
DELIMITER ;

-- Ensure holds expire automatically when a cron updates status (just index helpers here)
CREATE INDEX IF NOT EXISTS idx_book_hold_exp ON bookings (hold_expires_at);

-- =====================================================================
-- 12) Sample Seed Pointers (no data inserted here)
-- =====================================================================
-- INSERT INTO districts(name, region) VALUES ('Kampala','Central'), ...;
-- INSERT INTO users(name,email,password_hash,role) VALUES (...);
-- INSERT INTO operators(user_id,legal_name,brand_name,status) VALUES (...);
-- INSERT INTO hotels(...);
-- INSERT INTO rooms(...);
-- INSERT INTO tours(...);
-- INSERT INTO tour_schedules(...);
-- INSERT INTO events(...);

SET FOREIGN_KEY_CHECKS = 1;