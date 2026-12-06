-- =====================================================================
-- V1__init.sql  (Flyway)  PostgreSQL 14+
-- Маркетплейс мастеров + магазин материалов. Рынок: Казахстан (KZT).
-- Соглашения:
--   * PK = uuid (gen_random_uuid(), встроено с PG13); справочники = serial
--   * деньги = numeric(12,2), валюта KZT
--   * перечисления = text + CHECK (проще мигрировать, чем ENUM)
--   * все даты = timestamptz (UTC)
--   * локализация: поля name_ru / name_kk
-- =====================================================================

CREATE EXTENSION IF NOT EXISTS citext;

CREATE OR REPLACE FUNCTION set_updated_at() RETURNS trigger AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END $$ LANGUAGE plpgsql;

-- ---------- Файлы (метаданные; сами файлы в S3/MinIO) ---------------
CREATE TABLE files (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  owner_id      uuid,                                   -- FK на users добавляется ниже
  bucket        text NOT NULL,
  object_key    text NOT NULL,
  content_type  text NOT NULL,
  size_bytes    bigint CHECK (size_bytes > 0),          -- заполняется при подтверждении
  width         int,
  height        int,
  visibility    text NOT NULL DEFAULT 'PUBLIC' CHECK (visibility IN ('PUBLIC','PRIVATE')),
  -- PENDING: выдан presigned URL, файл не подтверждён; READY: загружен, превью готовы
  status        text NOT NULL DEFAULT 'PENDING' CHECK (status IN ('PENDING','READY','FAILED')),
  created_at    timestamptz NOT NULL DEFAULT now(),
  UNIQUE (bucket, object_key)
);
CREATE INDEX idx_files_owner ON files(owner_id);
-- Чистка «осиротевших» PENDING-файлов старше суток делается плановой задачей.
CREATE INDEX idx_files_pending ON files(created_at) WHERE status = 'PENDING';

-- ---------- Справочники ---------------------------------------------
CREATE TABLE cities (
  id        serial PRIMARY KEY,
  name_ru   text NOT NULL,
  name_kk   text NOT NULL,
  is_active boolean NOT NULL DEFAULT true
);

CREATE TABLE service_categories (          -- сантехник, электрик, ...
  id        serial PRIMARY KEY,
  parent_id int REFERENCES service_categories(id),
  slug      text NOT NULL UNIQUE,
  name_ru   text NOT NULL,
  name_kk   text NOT NULL,
  icon_file_id uuid REFERENCES files(id),
  sort_order int NOT NULL DEFAULT 0,
  is_active boolean NOT NULL DEFAULT true
);

CREATE TABLE product_categories (          -- электрика, обои, цемент, ...
  id        serial PRIMARY KEY,
  parent_id int REFERENCES product_categories(id),
  slug      text NOT NULL UNIQUE,
  name_ru   text NOT NULL,
  name_kk   text NOT NULL,
  image_file_id uuid REFERENCES files(id),
  sort_order int NOT NULL DEFAULT 0,
  is_active boolean NOT NULL DEFAULT true
);

-- ---------- Пользователи и авторизация ------------------------------
CREATE TABLE users (
  id             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  phone          text UNIQUE CHECK (phone ~ '^\+7[0-9]{10}$'),   -- +77011234567
  email          citext UNIQUE,
  password_hash  text,                         -- NULL, если вход только по SMS
  full_name      text NOT NULL,
  avatar_file_id uuid REFERENCES files(id),
  locale         text NOT NULL DEFAULT 'ru' CHECK (locale IN ('ru','kk')),
  status         text NOT NULL DEFAULT 'ACTIVE' CHECK (status IN ('ACTIVE','BLOCKED','DELETED')),
  phone_verified_at timestamptz,
  email_verified_at timestamptz,
  last_login_at  timestamptz,
  created_at     timestamptz NOT NULL DEFAULT now(),
  updated_at     timestamptz NOT NULL DEFAULT now(),
  CHECK (phone IS NOT NULL OR email IS NOT NULL)
);
CREATE TRIGGER trg_users_updated BEFORE UPDATE ON users
  FOR EACH ROW EXECUTE FUNCTION set_updated_at();

ALTER TABLE files ADD CONSTRAINT fk_files_owner FOREIGN KEY (owner_id) REFERENCES users(id);

-- Один пользователь может иметь несколько ролей (клиент + мастер)
CREATE TABLE user_roles (
  user_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  role    text NOT NULL CHECK (role IN ('CLIENT','SPECIALIST','SUPPLIER','ADMIN')),
  created_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (user_id, role)
);

CREATE TABLE otp_codes (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  phone       text NOT NULL,
  code_hash   text NOT NULL,                   -- хэш, не сам код
  attempts    int NOT NULL DEFAULT 0,
  expires_at  timestamptz NOT NULL,
  consumed_at timestamptz,
  created_at  timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX idx_otp_phone ON otp_codes(phone, created_at DESC);

CREATE TABLE refresh_tokens (
  id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id    uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  token_hash text NOT NULL UNIQUE,
  device_info text,
  expires_at timestamptz NOT NULL,
  revoked_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX idx_refresh_user ON refresh_tokens(user_id);

CREATE TABLE device_tokens (                   -- FCM push
  id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id    uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  fcm_token  text NOT NULL UNIQUE,
  platform   text NOT NULL CHECK (platform IN ('ANDROID','IOS')),
  updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX idx_device_user ON device_tokens(user_id);

CREATE TABLE addresses (
  id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id    uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  label      text,                              -- «Дом», «Офис»
  city_id    int NOT NULL REFERENCES cities(id),
  street     text NOT NULL,
  details    text,                              -- подъезд, этаж, квартира
  lat        double precision,
  lng        double precision,
  is_default boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX idx_addresses_user ON addresses(user_id);

-- ---------- Мастера --------------------------------------------------
CREATE TABLE specialist_profiles (
  user_id            uuid PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  city_id            int NOT NULL REFERENCES cities(id),
  bio                text,
  experience_years   int CHECK (experience_years >= 0),
  hourly_rate_from   numeric(12,2) CHECK (hourly_rate_from >= 0),
  moderation_status  text NOT NULL DEFAULT 'DRAFT'
                     CHECK (moderation_status IN ('DRAFT','PENDING','APPROVED','REJECTED')),
  moderation_comment text,
  moderated_by       uuid REFERENCES users(id),
  moderated_at       timestamptz,
  is_available       boolean NOT NULL DEFAULT true,   -- «принимаю заказы»
  created_at         timestamptz NOT NULL DEFAULT now(),
  updated_at         timestamptz NOT NULL DEFAULT now()
);
CREATE TRIGGER trg_specprof_updated BEFORE UPDATE ON specialist_profiles
  FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE INDEX idx_specprof_mod ON specialist_profiles(moderation_status);

CREATE TABLE specialist_categories (
  user_id             uuid NOT NULL REFERENCES specialist_profiles(user_id) ON DELETE CASCADE,
  service_category_id int  NOT NULL REFERENCES service_categories(id),
  PRIMARY KEY (user_id, service_category_id)
);
CREATE INDEX idx_speccat_cat ON specialist_categories(service_category_id);

CREATE TABLE specialist_documents (            -- удостоверение, сертификаты (PRIVATE-файлы)
  id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id    uuid NOT NULL REFERENCES specialist_profiles(user_id) ON DELETE CASCADE,
  doc_type   text NOT NULL CHECK (doc_type IN ('ID_CARD','CERTIFICATE','OTHER')),
  file_id    uuid NOT NULL REFERENCES files(id),
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX idx_specdoc_user ON specialist_documents(user_id);

CREATE TABLE specialist_portfolio (            -- фото работ (PUBLIC)
  id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id    uuid NOT NULL REFERENCES specialist_profiles(user_id) ON DELETE CASCADE,
  file_id    uuid NOT NULL REFERENCES files(id),
  caption    text,
  position   int NOT NULL DEFAULT 0
);
CREATE INDEX idx_specport_user ON specialist_portfolio(user_id);

-- ---------- Заявки и отклики -----------------------------------------
-- Статусы заявки:
--  OPEN → ASSIGNED (клиент принял отклик) → IN_PROGRESS → COMPLETED
--  OPEN/ASSIGNED/IN_PROGRESS → CANCELLED;  IN_PROGRESS → DISPUTED
CREATE TABLE orders (
  id                  uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  client_id           uuid NOT NULL REFERENCES users(id),
  service_category_id int  NOT NULL REFERENCES service_categories(id),
  title               text NOT NULL,
  description         text,
  city_id             int  NOT NULL REFERENCES cities(id),
  street              text NOT NULL,
  address_details     text,
  lat                 double precision,
  lng                 double precision,
  scheduled_at        timestamptz,                    -- NULL = «как можно скорее»
  budget_from         numeric(12,2) CHECK (budget_from >= 0),
  budget_to           numeric(12,2) CHECK (budget_to >= budget_from),
  status              text NOT NULL DEFAULT 'OPEN'
                      CHECK (status IN ('OPEN','ASSIGNED','IN_PROGRESS','COMPLETED','CANCELLED','DISPUTED')),
  specialist_id       uuid REFERENCES users(id),      -- выбранный мастер
  accepted_bid_id     uuid,                           -- FK ниже (циклическая зависимость)
  final_price         numeric(12,2) CHECK (final_price >= 0),
  -- снимок комиссии на момент принятия отклика (правила могут меняться позже)
  commission_percent  numeric(5,2),
  commission_amount   numeric(12,2),
  cancel_reason       text,
  completed_at        timestamptz,
  created_at          timestamptz NOT NULL DEFAULT now(),
  updated_at          timestamptz NOT NULL DEFAULT now(),
  CHECK (status = 'OPEN' OR status = 'CANCELLED' OR specialist_id IS NOT NULL)
);
CREATE TRIGGER trg_orders_updated BEFORE UPDATE ON orders
  FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE INDEX idx_orders_client ON orders(client_id, created_at DESC);
CREATE INDEX idx_orders_specialist ON orders(specialist_id, status);
-- Лента «открытые заявки» для мастеров: город + категория
CREATE INDEX idx_orders_open_feed ON orders(city_id, service_category_id, created_at DESC)
  WHERE status = 'OPEN';

CREATE TABLE order_files (
  order_id uuid NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
  file_id  uuid NOT NULL REFERENCES files(id),
  position int NOT NULL DEFAULT 0,
  PRIMARY KEY (order_id, file_id)
);

CREATE TABLE bids (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id      uuid NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
  specialist_id uuid NOT NULL REFERENCES users(id),
  price         numeric(12,2) NOT NULL CHECK (price >= 0),
  estimated_hours numeric(5,1) CHECK (estimated_hours > 0),
  message       text,
  status        text NOT NULL DEFAULT 'PENDING'
                CHECK (status IN ('PENDING','ACCEPTED','REJECTED','WITHDRAWN')),
  created_at    timestamptz NOT NULL DEFAULT now(),
  updated_at    timestamptz NOT NULL DEFAULT now(),
  UNIQUE (order_id, specialist_id)                     -- один отклик на заявку от мастера
);
CREATE TRIGGER trg_bids_updated BEFORE UPDATE ON bids
  FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE INDEX idx_bids_specialist ON bids(specialist_id, created_at DESC);

ALTER TABLE orders ADD CONSTRAINT fk_orders_accepted_bid
  FOREIGN KEY (accepted_bid_id) REFERENCES bids(id);
-- Только один принятый отклик на заявку
CREATE UNIQUE INDEX uq_bids_one_accepted ON bids(order_id) WHERE status = 'ACCEPTED';

-- ---------- Чат -------------------------------------------------------
CREATE TABLE chats (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id      uuid NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
  client_id     uuid NOT NULL REFERENCES users(id),
  specialist_id uuid NOT NULL REFERENCES users(id),
  created_at    timestamptz NOT NULL DEFAULT now(),
  UNIQUE (order_id, specialist_id)   -- чат создаётся с первым откликом, до выбора мастера
);
CREATE INDEX idx_chats_client ON chats(client_id);
CREATE INDEX idx_chats_specialist ON chats(specialist_id);

CREATE TABLE messages (
  id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  chat_id    uuid NOT NULL REFERENCES chats(id) ON DELETE CASCADE,
  sender_id  uuid NOT NULL REFERENCES users(id),
  body       text,
  file_id    uuid REFERENCES files(id),
  created_at timestamptz NOT NULL DEFAULT now(),
  read_at    timestamptz,
  CHECK (body IS NOT NULL OR file_id IS NOT NULL)
);
CREATE INDEX idx_messages_chat ON messages(chat_id, created_at DESC);
CREATE INDEX idx_messages_unread ON messages(chat_id) WHERE read_at IS NULL;

-- ---------- Отзывы и рейтинг (двусторонние) --------------------------
CREATE TABLE reviews (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id    uuid NOT NULL REFERENCES orders(id),
  author_id   uuid NOT NULL REFERENCES users(id),
  target_id   uuid NOT NULL REFERENCES users(id),
  target_role text NOT NULL CHECK (target_role IN ('CLIENT','SPECIALIST')),  -- кого оценили
  rating      smallint NOT NULL CHECK (rating BETWEEN 1 AND 5),
  comment     text,
  status      text NOT NULL DEFAULT 'PUBLISHED' CHECK (status IN ('PUBLISHED','HIDDEN')),
  created_at  timestamptz NOT NULL DEFAULT now(),
  UNIQUE (order_id, author_id),                -- по одному отзыву от каждой стороны
  CHECK (author_id <> target_id)
);
CREATE INDEX idx_reviews_target ON reviews(target_id, target_role, created_at DESC);

-- Агрегаты рейтинга: отдельный счёт для роли клиента и роли мастера
CREATE TABLE user_rating_stats (
  user_id      uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  role         text NOT NULL CHECK (role IN ('CLIENT','SPECIALIST')),
  rating_sum   int  NOT NULL DEFAULT 0,
  rating_count int  NOT NULL DEFAULT 0,
  PRIMARY KEY (user_id, role)
);

CREATE OR REPLACE FUNCTION apply_review_to_stats() RETURNS trigger AS $$
BEGIN
  IF TG_OP = 'INSERT' AND NEW.status = 'PUBLISHED' THEN
    INSERT INTO user_rating_stats(user_id, role, rating_sum, rating_count)
    VALUES (NEW.target_id, NEW.target_role, NEW.rating, 1)
    ON CONFLICT (user_id, role) DO UPDATE
      SET rating_sum = user_rating_stats.rating_sum + NEW.rating,
          rating_count = user_rating_stats.rating_count + 1;
  ELSIF TG_OP = 'UPDATE' AND OLD.status = 'PUBLISHED' AND NEW.status = 'HIDDEN' THEN
    UPDATE user_rating_stats
       SET rating_sum = rating_sum - OLD.rating, rating_count = rating_count - 1
     WHERE user_id = OLD.target_id AND role = OLD.target_role;
  END IF;
  RETURN NEW;
END $$ LANGUAGE plpgsql;
CREATE TRIGGER trg_review_stats AFTER INSERT OR UPDATE OF status ON reviews
  FOR EACH ROW EXECUTE FUNCTION apply_review_to_stats();

-- ---------- Магазин ---------------------------------------------------
CREATE TABLE suppliers (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  owner_user_id uuid NOT NULL REFERENCES users(id),
  name          text NOT NULL,
  bin           text UNIQUE CHECK (bin ~ '^[0-9]{12}$'),   -- БИН/ИИН, 12 цифр
  phone         text,
  city_id       int REFERENCES cities(id),
  address       text,
  status        text NOT NULL DEFAULT 'PENDING' CHECK (status IN ('PENDING','ACTIVE','BLOCKED')),
  created_at    timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX idx_suppliers_owner ON suppliers(owner_user_id);

CREATE TABLE products (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  supplier_id   uuid NOT NULL REFERENCES suppliers(id),
  category_id   int  NOT NULL REFERENCES product_categories(id),
  sku           text,
  name_ru       text NOT NULL,
  name_kk       text,
  description_ru text,
  description_kk text,
  unit          text NOT NULL DEFAULT 'шт',          -- шт, кг, м, м², мешок
  cost_price    numeric(12,2) NOT NULL CHECK (cost_price >= 0),   -- цена поставщика
  price         numeric(12,2) NOT NULL CHECK (price >= 0),        -- цена для клиента (с маржой)
  stock_qty     numeric(12,3) NOT NULL DEFAULT 0 CHECK (stock_qty >= 0),
  is_active     boolean NOT NULL DEFAULT true,
  created_at    timestamptz NOT NULL DEFAULT now(),
  updated_at    timestamptz NOT NULL DEFAULT now(),
  UNIQUE (supplier_id, sku)
);
CREATE TRIGGER trg_products_updated BEFORE UPDATE ON products
  FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE INDEX idx_products_category ON products(category_id) WHERE is_active;
CREATE INDEX idx_products_supplier ON products(supplier_id);
-- Поиск по названию (RU): полнотекстовый индекс
CREATE INDEX idx_products_search ON products
  USING gin (to_tsvector('russian', name_ru || ' ' || coalesce(description_ru, '')));

CREATE TABLE product_images (
  product_id uuid NOT NULL REFERENCES products(id) ON DELETE CASCADE,
  file_id    uuid NOT NULL REFERENCES files(id),
  position   int NOT NULL DEFAULT 0,
  PRIMARY KEY (product_id, file_id)
);

CREATE TABLE cart_items (
  user_id    uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  product_id uuid NOT NULL REFERENCES products(id),
  quantity   numeric(12,3) NOT NULL CHECK (quantity > 0),
  added_at   timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (user_id, product_id)
);

-- Заказ товаров. Может быть привязан к заявке на услугу (материалы для мастера)
CREATE TABLE shop_orders (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  client_id       uuid NOT NULL REFERENCES users(id),
  service_order_id uuid REFERENCES orders(id),
  status          text NOT NULL DEFAULT 'NEW'
                  CHECK (status IN ('NEW','PAID','PROCESSING','DELIVERING','DELIVERED','CANCELLED')),
  city_id         int NOT NULL REFERENCES cities(id),
  street          text NOT NULL,
  address_details text,
  phone           text NOT NULL,
  items_total     numeric(12,2) NOT NULL CHECK (items_total >= 0),
  delivery_fee    numeric(12,2) NOT NULL DEFAULT 0 CHECK (delivery_fee >= 0),
  total           numeric(12,2) NOT NULL CHECK (total >= 0),
  created_at      timestamptz NOT NULL DEFAULT now(),
  updated_at      timestamptz NOT NULL DEFAULT now()
);
CREATE TRIGGER trg_shoporders_updated BEFORE UPDATE ON shop_orders
  FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE INDEX idx_shoporders_client ON shop_orders(client_id, created_at DESC);
CREATE INDEX idx_shoporders_service ON shop_orders(service_order_id);

CREATE TABLE shop_order_items (
  id             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  shop_order_id  uuid NOT NULL REFERENCES shop_orders(id) ON DELETE CASCADE,
  product_id     uuid NOT NULL REFERENCES products(id),
  supplier_id    uuid NOT NULL REFERENCES suppliers(id),
  -- снимок на момент покупки: цена и название могут измениться позже
  product_name   text NOT NULL,
  unit           text NOT NULL,
  quantity       numeric(12,3) NOT NULL CHECK (quantity > 0),
  unit_price     numeric(12,2) NOT NULL,
  unit_cost      numeric(12,2) NOT NULL,                 -- для расчёта маржи
  fulfillment_status text NOT NULL DEFAULT 'NEW'
                 CHECK (fulfillment_status IN ('NEW','CONFIRMED','PACKED','SHIPPED','DELIVERED','REJECTED'))
);
CREATE INDEX idx_soi_order ON shop_order_items(shop_order_id);
CREATE INDEX idx_soi_supplier ON shop_order_items(supplier_id, fulfillment_status);

-- ---------- Платежи и комиссии ---------------------------------------
CREATE TABLE commission_rules (
  id                  serial PRIMARY KEY,
  service_category_id int REFERENCES service_categories(id),  -- NULL = правило по умолчанию
  percent             numeric(5,2) NOT NULL CHECK (percent BETWEEN 0 AND 100),
  active_from         timestamptz NOT NULL DEFAULT now(),
  created_by          uuid REFERENCES users(id)
);
CREATE INDEX idx_commission_lookup ON commission_rules(service_category_id, active_from DESC);

CREATE TABLE payments (
  id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  payer_id         uuid NOT NULL REFERENCES users(id),
  order_id         uuid REFERENCES orders(id),
  shop_order_id    uuid REFERENCES shop_orders(id),
  amount           numeric(12,2) NOT NULL CHECK (amount > 0),
  currency         text NOT NULL DEFAULT 'KZT',
  provider         text NOT NULL DEFAULT 'TEST',          -- TEST | KASPI | HALYK | ...
  provider_txn_id  text,
  status           text NOT NULL DEFAULT 'PENDING'
                   CHECK (status IN ('PENDING','SUCCEEDED','FAILED','REFUNDED')),
  is_test          boolean NOT NULL DEFAULT true,
  created_at       timestamptz NOT NULL DEFAULT now(),
  updated_at       timestamptz NOT NULL DEFAULT now(),
  -- платёж относится ровно к одному объекту
  CHECK ((order_id IS NOT NULL)::int + (shop_order_id IS NOT NULL)::int = 1)
);
CREATE TRIGGER trg_payments_updated BEFORE UPDATE ON payments
  FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE INDEX idx_payments_order ON payments(order_id);
CREATE INDEX idx_payments_shop_order ON payments(shop_order_id);
CREATE UNIQUE INDEX uq_payments_provider_txn ON payments(provider, provider_txn_id)
  WHERE provider_txn_id IS NOT NULL;

-- ---------- Уведомления и аудит --------------------------------------
CREATE TABLE notifications (
  id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id    uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  type       text NOT NULL,                    -- NEW_BID, BID_ACCEPTED, NEW_MESSAGE, ...
  payload    jsonb NOT NULL DEFAULT '{}',
  read_at    timestamptz,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX idx_notifications_user ON notifications(user_id, created_at DESC);

CREATE TABLE audit_log (                       -- действия админов
  id         bigserial PRIMARY KEY,
  actor_id   uuid NOT NULL REFERENCES users(id),
  action     text NOT NULL,                    -- SPECIALIST_APPROVED, USER_BLOCKED, ...
  entity     text NOT NULL,
  entity_id  text NOT NULL,
  details    jsonb,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX idx_audit_entity ON audit_log(entity, entity_id);

-- ---------- Стартовые данные -----------------------------------------
INSERT INTO cities(name_ru, name_kk) VALUES
  ('Астана','Астана'), ('Алматы','Алматы'), ('Шымкент','Шымкент');

INSERT INTO commission_rules(service_category_id, percent) VALUES (NULL, 10.00);

INSERT INTO service_categories(slug, name_ru, name_kk, sort_order) VALUES
  ('plumber','Сантехник','Сантехник',1),
  ('electrician','Электрик','Электрик',2),
  ('finishing','Отделочные работы','Әрлеу жұмыстары',3),
  ('appliance-repair','Ремонт техники','Техника жөндеу',4);
