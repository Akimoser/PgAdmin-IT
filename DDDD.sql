-- Очистка таблиц 
DROP TABLE IF EXISTS orders CASCADE;
DROP TABLE IF EXISTS pet_listings CASCADE;
DROP TABLE IF EXISTS users CASCADE;
DROP FUNCTION IF EXISTS update_updated_at() CASCADE;

-- 1. Пользователи
CREATE TABLE users (
    id BIGSERIAL PRIMARY KEY,
    full_name VARCHAR(150) NOT NULL CHECK (char_length(full_name) >= 2),
    email VARCHAR(255) NOT NULL UNIQUE,
    login VARCHAR(50) NOT NULL UNIQUE CHECK (login ~ '^[a-zA-Z0-9_]+$'),
    password_hash VARCHAR(255) NOT NULL,
    role VARCHAR(20) NOT NULL DEFAULT 'user' CHECK (role IN ('admin','moderator','user','breeder')),
    phone VARCHAR(20),
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 2. Объявления о продаже питомцев
CREATE TABLE pet_listings (
    id BIGSERIAL PRIMARY KEY,
    title VARCHAR(200) NOT NULL CHECK (char_length(title) >= 5),
    description TEXT CHECK (char_length(description) >= 20),
    user_id BIGINT NOT NULL,
    animal_type VARCHAR(50) NOT NULL CHECK (animal_type IN ('Собака','Кошка','Птица','Грызун','Рептилия','Аквариумная рыбка','Другое')),
    breed VARCHAR(100),
    age_months INTEGER CHECK (age_months >= 0 AND age_months <= 600),
    price NUMERIC(12,2) CHECK (price >= 0),
    city VARCHAR(100),
    photo_url VARCHAR(500),
    status VARCHAR(20) NOT NULL DEFAULT 'moderation' CHECK (status IN ('active','sold','archived','moderation')),
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_listing_owner FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

-- Триггер автообновления updated_at
CREATE OR REPLACE FUNCTION update_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_listings_updated
BEFORE UPDATE ON pet_listings
FOR EACH ROW EXECUTE FUNCTION update_updated_at();

-- 3. Заказы / Сделки (связующая таблица)
CREATE TABLE orders (
    id BIGSERIAL PRIMARY KEY,
    listing_id BIGINT NOT NULL,
    buyer_id BIGINT NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','confirmed','completed','cancelled')),
    final_price NUMERIC(12,2) NOT NULL CHECK (final_price >= 0),
    buyer_comment TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    completed_at TIMESTAMPTZ,
    CONSTRAINT fk_order_listing FOREIGN KEY (listing_id) REFERENCES pet_listings(id) ON DELETE RESTRICT,
    CONSTRAINT fk_order_buyer FOREIGN KEY (buyer_id) REFERENCES users(id) ON DELETE RESTRICT
);

-- Индексы
CREATE INDEX idx_users_email ON users(email);
CREATE INDEX idx_listings_user ON pet_listings(user_id);
CREATE INDEX idx_listings_status ON pet_listings(status) WHERE status = 'active';
CREATE INDEX idx_orders_listing ON orders(listing_id);
CREATE INDEX idx_orders_buyer ON orders(buyer_id);



INSERT INTO users (full_name, email, login, password_hash, role, phone) VALUES
('Иванов Пётр Сергеевич', 'petr@example.com', 'petr_ivanov', '$2a$10$hashhashhashhashhashhashhashhashhashhashhashh', 'breeder', '+79161234567'),
('Сидорова Анна Владимировна', 'anna@example.com', 'anna_s', '$2a$10$hashhashhashhashhashhashhashhashhashhashhashh', 'user', '+79169876543'),
('Петров Алексей Николаевич', 'admin@petmarket.ru', 'admin', '$2a$10$hashhashhashhashhashhashhashhashhashhashhashh', 'admin', '+79031234567');

INSERT INTO pet_listings (title, description, user_id, animal_type, breed, age_months, price, city, status) VALUES
('Щенки золотистого ретривера', 'Продаются чистокровные щенки золотистого ретривера. Привиты, с документами РКФ. Родители — чемпионы. Только в хорошие руки!', 1, 'Собака', 'Золотистый ретривер', 3, 45000.00, 'Москва', 'active'),
('Котёнок мейн-кун', 'Крупный котёнок мейн-куна, окрас чёрный мрамор. Лоток приучен, кушает самостоятельно. Ласковый и воспитанный.', 1, 'Кошка', 'Мейн-кун', 4, 35000.00, 'Санкт-Петербург', 'active'),
('Волнистый попугай с клеткой', 'Молодой волнистый попугай, зелёного окраса. Вместе с клеткой, кормом и игрушками. Ручной.', 2, 'Птица', 'Волнистый попугай', 6, 2500.00, 'Казань', 'moderation');

INSERT INTO orders (listing_id, buyer_id, status, final_price, buyer_comment, completed_at) VALUES
(1, 2, 'completed', 45000.00, 'Щенок здоровый, активный! Документы на руках.', '2026-04-15 14:30:00+03'),
(2, 2, 'pending', 35000.00, 'Можно ли организовать доставку в Москву?', NULL);


SELECT 'БД pet_marketplace создана успешно!' AS result;