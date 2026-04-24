DROP TABLE IF EXISTS schedule_assignments CASCADE;
DROP TABLE IF EXISTS care_schedules CASCADE;
DROP TABLE IF EXISTS adoption_applications CASCADE;
DROP TABLE IF EXISTS animals CASCADE;
DROP TABLE IF EXISTS users CASCADE;

CREATE TABLE users (
    id          SERIAL PRIMARY KEY,
    full_name   VARCHAR(150) NOT NULL,
    email       VARCHAR(150) NOT NULL UNIQUE,
    login       VARCHAR(50)  NOT NULL UNIQUE,
    password    VARCHAR(255) NOT NULL,  -- В продакшене хранить хеш!
    role        VARCHAR(50)  NOT NULL DEFAULT 'volunteer',
    created_at  TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT chk_role CHECK (role IN ('admin', 'manager', 'volunteer', 'veterinarian'))
);

COMMENT ON TABLE users IS 'Сотрудники и волонтеры приюта';
COMMENT ON COLUMN users.password IS 'В демо — plain text. В продакшене используйте bcrypt/argon2';

-- -----------------------------------------------------
-- 2. ТАБЛИЦА ЖИВОТНЫХ (animals)
--    Титул (name), описание, ID внешнего пользователя (caretaker_id)
-- -----------------------------------------------------
CREATE TABLE animals (
    id              SERIAL PRIMARY KEY,
    name            VARCHAR(100) NOT NULL,
    species         VARCHAR(50)  NOT NULL,  -- собака, кошка, кролик и т.д.
    breed           VARCHAR(100),
    age_months      INTEGER CHECK (age_months >= 0),
    description     TEXT,
    health_status   VARCHAR(50) DEFAULT 'healthy',
    shelter_status  VARCHAR(50) DEFAULT 'available',
    arrival_date    DATE NOT NULL DEFAULT CURRENT_DATE,
    photo_url       VARCHAR(255),
    caretaker_id    INTEGER REFERENCES users(id) ON DELETE SET NULL,

    CONSTRAINT chk_shelter_status CHECK (shelter_status IN ('available', 'on_treatment', 'adopted', 'quarantine')),
    CONSTRAINT chk_health_status  CHECK (health_status IN ('healthy', 'sick', 'recovering', 'critical'))
);

COMMENT ON TABLE animals IS 'Животные, находящиеся в приюте';

-- -----------------------------------------------------
-- 3. ТАБЛИЦА РАСПИСАНИЯ (care_schedules)
-- -----------------------------------------------------
CREATE TABLE care_schedules (
    id              SERIAL PRIMARY KEY,
    animal_id       INTEGER NOT NULL REFERENCES animals(id) ON DELETE CASCADE,
    activity_type   VARCHAR(50) NOT NULL,
    scheduled_date  DATE NOT NULL,
    scheduled_time  TIME,
    location        VARCHAR(100),
    notes           TEXT,

    CONSTRAINT chk_activity CHECK (activity_type IN ('feeding', 'walking', 'vet_check', 'grooming', 'training', 'cleaning'))
);

COMMENT ON TABLE care_schedules IS 'Расписание ухода, кормления и активностей для животных';

-- -----------------------------------------------------
-- 4. СОЕДИНИТЕЛЬНАЯ ТАБЛИЦА (schedule_assignments)
--    Связывает care_schedules + users (кто выполняет задачу)
-- -----------------------------------------------------
CREATE TABLE schedule_assignments (
    id              SERIAL PRIMARY KEY,
    schedule_id     INTEGER NOT NULL REFERENCES care_schedules(id) ON DELETE CASCADE,
    user_id         INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    assigned_at     TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    status          VARCHAR(50) DEFAULT 'assigned',
    completed_at    TIMESTAMP,
    notes           TEXT,

    CONSTRAINT chk_assign_status CHECK (status IN ('assigned', 'in_progress', 'completed', 'cancelled')),
    UNIQUE(schedule_id, user_id)
);

COMMENT ON TABLE schedule_assignments IS 'Назначения сотрудников/волонтеров на задачи из расписания';

-- -----------------------------------------------------
-- 5. ДОПОЛНИТЕЛЬНО: ЗАЯВКИ НА УСЫНОВЛЕНИЕ (adoption_applications)
-- -----------------------------------------------------
CREATE TABLE adoption_applications (
    id              SERIAL PRIMARY KEY,
    animal_id       INTEGER NOT NULL REFERENCES animals(id) ON DELETE CASCADE,
    applicant_name  VARCHAR(150) NOT NULL,
    applicant_phone VARCHAR(20)  NOT NULL,
    applicant_email VARCHAR(150),
    status          VARCHAR(50) DEFAULT 'pending',
    applied_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    processed_by    INTEGER REFERENCES users(id) ON DELETE SET NULL,
    notes           TEXT,

    CONSTRAINT chk_app_status CHECK (status IN ('pending', 'approved', 'rejected', 'completed'))
);

COMMENT ON TABLE adoption_applications IS 'Заявки от граждан на усыновление животных';

-- =====================================================
-- ЗАПОЛНЕНИЕ ДАННЫМИ
-- =====================================================

-- Пользователи
INSERT INTO users (full_name, email, login, password, role, created_at) VALUES
('Иванова Мария Петровна', 'director@shelter.ru', 'admin_maria', 'admin123', 'admin', '2024-01-15 09:00:00'),
('Смирнов Алексей Викторович', 'manager@shelter.ru', 'manager_alex', 'manager2024', 'manager', '2024-02-01 10:30:00'),
('Козлова Елена Сергеевна', 'vet@shelter.ru', 'vet_elena', 'vetpass99', 'veterinarian', '2024-02-10 08:00:00'),
('Петров Дмитрий Иванович', 'volunteer1@shelter.ru', 'vol_dimka', 'volunteer1', 'volunteer', '2024-03-05 14:00:00'),
('Соколова Анна Владимировна', 'volunteer2@shelter.ru', 'vol_anna', 'volunteer2', 'volunteer', '2024-03-12 11:00:00'),
('Новиков Сергей Павлович', 'volunteer3@shelter.ru', 'vol_sergey', 'volunteer3', 'volunteer', '2024-04-01 09:00:00'),
('Морозова Ольга Андреевна', 'manager2@shelter.ru', 'manager_olga', 'managerOlga1', 'manager', '2024-04-10 10:00:00');

-- Животные
INSERT INTO animals (name, species, breed, age_months, description, health_status, shelter_status, arrival_date, photo_url, caretaker_id) VALUES
('Барсик', 'кошка', 'дворовая', 24, 'Ласковый рыжий кот. Любит играть с мячиками. Приучен к лотку.', 'healthy', 'available', '2024-01-20', '/photos/barsik.jpg', 4),
('Шарик', 'собака', 'лабрадор', 36, 'Энергичный и дружелюбный пёс. Отлично ладит с детьми. Требует активных прогулок.', 'healthy', 'available', '2024-02-05', '/photos/sharik.jpg', 4),
('Мурка', 'кошка', 'сиамская', 12, 'Спокойная кошка. Немного пугливая, но привыкает к людям.', 'recovering', 'on_treatment', '2024-03-10', '/photos/murka.jpg', 3),
('Рекс', 'собака', 'немецкая овчарка', 48, 'Верный и умный пёс. Прошёл курс дрессировки. Ищет заботливого хозяина.', 'healthy', 'available', '2024-01-15', '/photos/rex.jpg', 5),
('Белка', 'кролик', 'карликовый', 8, 'Маленький пушистый кролик. Любит морковь и внимание.', 'healthy', 'available', '2024-04-01', '/photos/belka.jpg', 6),
('Тоша', 'попугай', 'корелла', 60, 'Говорящий попугай. Знает несколько слов. Очаровательный характер.', 'healthy', 'available', '2023-12-10', '/photos/tosha.jpg', 7),
('Лайма', 'собака', 'бездомная', 6, 'Щенок, найденный на улице. Проходит карантин и вакцинацию.', 'recovering', 'quarantine', '2024-04-15', '/photos/laima.jpg', 3),
('Пушок', 'кошка', 'персидская', 30, 'Пушистый кот с добрым характером. Нужен регулярный уход за шерстью.', 'healthy', 'adopted', '2024-02-20', '/photos/pushok.jpg', 5);

-- Расписание
INSERT INTO care_schedules (animal_id, activity_type, scheduled_date, scheduled_time, location, notes) VALUES
(1, 'feeding', '2024-04-25', '08:00:00', 'Кошачий блок A', 'Сухой корм + вода'),
(1, 'feeding', '2024-04-25', '18:00:00', 'Кошачий блок A', 'Влажный корм'),
(2, 'walking', '2024-04-25', '09:00:00', 'Выгул B', 'Длительность 30 минут'),
(2, 'feeding', '2024-04-25', '08:30:00', 'Собачий блок C', 'Гранулы для крупных пород'),
(3, 'vet_check', '2024-04-25', '10:00:00', 'Ветеринарный кабинет', 'Осмотр после операции'),
(4, 'training', '2024-04-25', '11:00:00', 'Площадка дрессировки', 'Отработка команд: сидеть, лежать'),
(5, 'feeding', '2024-04-25', '08:00:00', 'Грызун блок D', 'Сено + овощи'),
(6, 'cleaning', '2024-04-25', '09:30:00', 'Птиц блок E', 'Помыть клетку, сменить воду'),
(7, 'vet_check', '2024-04-25', '14:00:00', 'Ветеринарный кабинет', 'Вторая вакцинация'),
(2, 'walking', '2024-04-25', '17:00:00', 'Выгул B', 'Вечерняя прогулка'),
(1, 'grooming', '2024-04-26', '10:00:00', 'Груминг-зона', 'Расчёска шерсти');

-- Соединительная таблица: назначения сотрудников на задачи
INSERT INTO schedule_assignments (schedule_id, user_id, assigned_at, status, completed_at, notes) VALUES
(1, 4, '2024-04-24 20:00:00', 'completed', '2024-04-25 08:05:00', 'Покормлено вовремя'),
(2, 4, '2024-04-24 20:00:00', 'assigned', NULL, NULL),
(3, 5, '2024-04-24 20:00:00', 'completed', '2024-04-25 09:10:00', 'Шарик вёл себя отлично'),
(4, 4, '2024-04-24 20:00:00', 'completed', '2024-04-25 08:35:00', NULL),
(5, 3, '2024-04-24 20:00:00', 'completed', '2024-04-25 10:15:00', 'Мурка чувствует себя хорошо, швы заживают'),
(6, 5, '2024-04-24 20:00:00', 'in_progress', NULL, 'Рекс работает хорошо'),
(7, 6, '2024-04-24 20:00:00', 'assigned', NULL, NULL),
(8, 6, '2024-04-24 20:00:00', 'assigned', NULL, NULL),
(9, 3, '2024-04-24 20:00:00', 'assigned', NULL, 'Подготовить вакцину'),
(10, 4, '2024-04-24 20:00:00', 'assigned', NULL, 'Взять поводок и намордник'),
(11, 5, '2024-04-24 20:00:00', 'assigned', NULL, NULL);

-- Заявки на усыновление
INSERT INTO adoption_applications (animal_id, applicant_name, applicant_phone, applicant_email, status, applied_at, processed_by, notes) VALUES
(1, 'Кузнецов Павел Андреевич', '+79161234567', 'pavel.k@mail.ru', 'pending', '2024-04-20 10:00:00', NULL, 'Хочет взять кота для ребёнка'),
(2, 'Васильева Светлана Игоревна', '+79169876543', 'svetlana.v@gmail.com', 'approved', '2024-04-18 14:30:00', 2, 'Проведена беседа, условия подходят'),
(4, 'Попов Игорь Дмитриевич', '+79163456789', 'igor.popov@yandex.ru', 'pending', '2024-04-22 09:00:00', NULL, 'Есть опыт содержания собак'),
(5, 'Семёнова Дарья Викторовна', '+79164567890', 'daria.s@mail.ru', 'rejected', '2024-04-15 16:00:00', 7, 'Нет подходящих условий содержания кролика'),
(8, 'Андреев Максим Олегович', '+79165678901', 'max.andreev@gmail.com', 'completed', '2024-03-01 11:00:00', 2, 'Усыновление успешно завершено 10.03.2024');