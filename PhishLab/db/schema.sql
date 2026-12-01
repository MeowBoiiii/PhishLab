-- ============================================================================
-- 1. STRUKTURA TABEL
-- Plik wykonywany automatycznie przy pierwszym uruchomieniu kontenera PostgreSQL
-- ============================================================================

-- Tabela administratorów zarządzających platformą (endpointy /api/v1/auth/*)
CREATE TABLE IF NOT EXISTS admins (
    id SERIAL PRIMARY KEY,                          -- Unikalny identyfikator administratora
    username VARCHAR(50) UNIQUE NOT NULL,           -- Unikalna nazwa użytkownika
    email VARCHAR(100) UNIQUE NOT NULL,             -- Unikalny adres email (używany do logowania)
    password_hash VARCHAR(255) NOT NULL,            -- Zahashowane hasło (bcrypt)
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP  -- Data utworzenia konta
);

-- Tabela zanonimizowanych odbiorców kampanii (brak danych osobowych - zgodność z RODO)
CREATE TABLE IF NOT EXISTS target_users (
    id SERIAL PRIMARY KEY,                          -- Unikalny identyfikator odbiorcy
    user_hash VARCHAR(64) UNIQUE NOT NULL,          -- Zanonimizowany identyfikator zamiast imienia/maila
    department VARCHAR(100) NOT NULL,               -- Dział firmy (używany przez /campaigns/{id}/launch)
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP  -- Data dodania odbiorcy
);

-- Tabela szablonów wiadomości phishingowych i stron edukacyjnych (endpointy /api/v1/templates/*)
CREATE TABLE IF NOT EXISTS templates (
    id SERIAL PRIMARY KEY,                          -- Unikalny identyfikator szablonu
    name VARCHAR(100) NOT NULL,                     -- Nazwa szablonu widoczna w kreatorze kampanii
    email_subject VARCHAR(200) NOT NULL,            -- Temat wysyłanej wiadomości email
    email_body TEXT NOT NULL,                       -- Treść wiadomości phishingowej
    edu_page_content TEXT NOT NULL                  -- Treść edukacyjna wyświetlana po kliknięciu w link
);

-- Tabela kampanii phishingowych (endpointy /api/v1/campaigns/*)
CREATE TABLE IF NOT EXISTS campaigns (
    id SERIAL PRIMARY KEY,                          -- Unikalny identyfikator kampanii
    name VARCHAR(100) NOT NULL,                     -- Nazwa kampanii
    admin_id INTEGER REFERENCES admins(id) ON DELETE SET NULL, -- Twórca kampanii (po usunięciu admina ustawiane na NULL)
    template_id INTEGER NOT NULL REFERENCES templates(id) ON DELETE CASCADE, -- Szablon użyty w kampanii
    target_department VARCHAR(100) NOT NULL,        -- Docelowy dział (lub "wszyscy")
    status VARCHAR(20) NOT NULL DEFAULT 'DRAFT',    -- Status kampanii: DRAFT, ACTIVE lub FINISHED
    scheduled_at TIMESTAMP,                         -- Planowana data uruchomienia (opcjonalna)
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP  -- Data utworzenia kampanii
);

-- Tabela śledzenia reakcji odbiorców (endpointy /t/pixel/*, /t/click/* oraz /dashboard-stats)
CREATE TABLE IF NOT EXISTS campaign_tracking (
    id SERIAL PRIMARY KEY,                          -- Unikalny identyfikator wpisu śledzenia
    campaign_id INTEGER NOT NULL REFERENCES campaigns(id) ON DELETE CASCADE, -- Powiązana kampania
    user_id INTEGER NOT NULL REFERENCES target_users(id) ON DELETE CASCADE,  -- Powiązany odbiorca
    tracking_token VARCHAR(64) UNIQUE NOT NULL,     -- Losowy token UUID generowany przy starcie kampanii
    is_opened BOOLEAN NOT NULL DEFAULT FALSE,       -- Czy odbiorca otworzył maila (piksel 1x1)
    is_clicked BOOLEAN NOT NULL DEFAULT FALSE,      -- Czy odbiorca kliknął w link phishingowy
    reaction_time_sec INTEGER,                      -- Czas reakcji w sekundach (opcjonalny)
    quiz_score INTEGER,                             -- Wynik z quizu edukacyjnego (pod przyszły moduł quizów)
    UNIQUE (campaign_id, user_id)                   -- Zabezpieczenie: ten sam odbiorca raz w danej kampanii
);

-- Tabela pytań do quizów edukacyjnych powiązanych z szablonami (gotowa pod Tydzień 4)
CREATE TABLE IF NOT EXISTS quiz_questions (
    id SERIAL PRIMARY KEY,                          -- Unikalny identyfikator pytania
    template_id INTEGER NOT NULL REFERENCES templates(id) ON DELETE CASCADE, -- Szablon, którego dotyczy pytanie
    question VARCHAR(255) NOT NULL,                 -- Treść pytania
    option_a VARCHAR(150) NOT NULL,                 -- Opcja odpowiedzi A
    option_b VARCHAR(150) NOT NULL,                 -- Opcja odpowiedzi B
    option_c VARCHAR(150) NOT NULL,                 -- Opcja odpowiedzi C
    correct_answer CHAR(1) NOT NULL                 -- Poprawna odpowiedź ('A', 'B' lub 'C')
);

-- ============================================================================
-- 2. DANE STARTOWE (SEED) - pozwalają testować API od razu po uruchomieniu
-- ============================================================================

-- Przykładowe szablony phishingowe (wymagane, aby POST /campaigns nie zwracał błędu 404)
INSERT INTO templates (name, email_subject, email_body, edu_page_content) VALUES
(
    'Fałszywa faktura',
    'PILNE: Nieopłacona faktura FV/2026/04 - ostateczne wezwanie',
    'Dzień dobry, przypominamy o pilnym uregulowaniu zaległej faktury. Kliknij w link, aby pobrać dokument PDF.',
    'To była symulacja phishingu! Zwracaj uwagę na presję czasu ("PILNE") oraz podejrzane linki zamiast oficjalnego systemu księgowego.'
),
(
    'Reset hasła IT',
    'Twoje hasło wygasa za 2 godziny - wymagane działanie',
    'Dział IT informuje, że Twoje hasło domenowe wkrótce wygaśnie. Zaloguj się przez poniższy odnośnik, aby je przedłużyć.',
    'To była symulacja phishingu! Dział IT nigdy nie prosi o zmianę hasła przez zewnętrzne linki z maila.'
),
(
    'Paczka kurierska',
    'Nieudana próba doręczenia przesyłki - dopłać 2,50 zł',
    'Kurier nie mógł dostarczyć Twojej paczki. Potwierdź adres i ureguluj drobną opłatę manipulacyjną pod linkiem.',
    'To była symulacja phishingu! Oszuści często wykorzystują drobne kwoty, aby wyłudzić dane logowania do banku.'
);

-- Przykładowi zanonimizowani odbiorcy w 3 działach (wymagani przez POST /campaigns/{id}/launch)
INSERT INTO target_users (user_hash, department) VALUES
('usr_it_001_a1b2c3d4', 'IT'),
('usr_it_002_e5f6g7h8', 'IT'),
('usr_hr_001_i9j0k1l2', 'HR'),
('usr_hr_002_m3n4o5p6', 'HR'),
('usr_fin_001_q7r8s9t0', 'Finanse'),
('usr_fin_002_u1v2w3x4', 'Finanse')
ON CONFLICT (user_hash) DO NOTHING;                 -- Pomija duplikaty przy ponownym uruchomieniu skryptu

-- Przykładowe pytania do quizu powiązane z powyższymi szablonami (ID 1, 2, 3)
INSERT INTO quiz_questions (template_id, question, option_a, option_b, option_c, correct_answer) VALUES
(1, 'Co powinno wzbudzić największą podejrzliwość w mailu o pilnej fakturze?', 'Brak podpisu z numerem telefonu', 'Wywoływanie presji czasu i nieznany link do pobrania pliku', 'Wysłanie wiadomości w godzinach porannych', 'B'),
(2, 'Jak należy postąpić po otrzymaniu prośby o pilny reset hasła z maila?', 'Kliknąć link i szybko wpisać stare hasło', 'Odpisać nadawcy z prośbą o potwierdzenie', 'Zweryfikować informację bezpośrednio w dziale IT lub w oficjalnym portalu', 'C'),
(3, 'Dlaczego oszuści proszą w fałszywych mailach o bardzo małe kwoty (np. 2,50 zł)?', 'Aby uśpić czujność i przekierować ofiarę na fałszywą bramkę płatności', 'Ponieważ banki blokują większe przelewy', 'Żeby pokryć koszty wysyłki maila', 'A');