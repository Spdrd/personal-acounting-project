-- Esquema de la base de datos (PostgreSQL 13 o superior).
-- Fuente: er_diagram.drawio, más refresh_tokens, que usa la API para las sesiones.
-- Orden: ddl.sql y después seed.sql. Para empezar de cero, ejecuta antes drop_all.sql.
-- Los montos se guardan en la unidad mínima de su moneda (ver currencies.decimal_places).
-- Sin BEGIN/COMMIT a propósito: si algo falla en pgAdmin, la sesión no queda bloqueada (error 25P02).
-- Con psql, usa: psql -v ON_ERROR_STOP=1 -1 -f ddl.sql

-- ---------------------------------------------------------------------------
-- Tablas paramétricas
-- ---------------------------------------------------------------------------

CREATE TABLE transaction_types (
    id   SMALLINT    PRIMARY KEY,
    code VARCHAR(20) NOT NULL UNIQUE,
    name VARCHAR(50) NOT NULL
);

CREATE TABLE payment_frecuencies (
    id             SMALLINT    PRIMARY KEY,
    code           VARCHAR(20) NOT NULL UNIQUE,
    name           VARCHAR(50) NOT NULL,
    interval_unit  VARCHAR(10) NOT NULL CHECK (interval_unit IN ('day', 'week', 'month', 'year')),
    interval_count SMALLINT    NOT NULL CHECK (interval_count > 0)
);

CREATE TABLE currencies (
    code           CHAR(3)     PRIMARY KEY CHECK (code ~ '^[A-Z]{3}$'),
    name           VARCHAR(50) NOT NULL,
    decimal_places SMALLINT    NOT NULL CHECK (decimal_places BETWEEN 0 AND 4)
);

-- ---------------------------------------------------------------------------
-- Tablas del negocio
-- ---------------------------------------------------------------------------

CREATE TABLE app_users (
    id            UUID         PRIMARY KEY DEFAULT gen_random_uuid(),
    email         VARCHAR(255) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    name          VARCHAR(100) NOT NULL,
    created_at    TIMESTAMPTZ  NOT NULL DEFAULT now()
);

-- Sesiones de usuario de la API (refresh tokens rotativos)
CREATE TABLE refresh_tokens (
    id         UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id    UUID        NOT NULL REFERENCES app_users (id),
    family_id  UUID        NOT NULL,
    token_hash CHAR(64)    NOT NULL UNIQUE,
    expires_at TIMESTAMPTZ NOT NULL,
    revoked_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

COMMENT ON COLUMN refresh_tokens.token_hash IS 'SHA-256 del token. El token original nunca se guarda.';
COMMENT ON COLUMN refresh_tokens.family_id IS 'Agrupa los tokens de una misma sesión, para revocarla completa si se reutiliza uno.';

CREATE TABLE pockets (
    id            UUID         PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id       UUID         NOT NULL REFERENCES app_users (id),
    currency_code CHAR(3)      NOT NULL REFERENCES currencies (code),
    name          VARCHAR(100) NOT NULL,
    target_amount INTEGER      CHECK (target_amount > 0),
    is_active     BOOLEAN      NOT NULL DEFAULT TRUE,
    created_at    TIMESTAMPTZ  NOT NULL DEFAULT now(),
    UNIQUE (user_id, name)
);

CREATE TABLE pocket_movements (
    id          UUID         PRIMARY KEY DEFAULT gen_random_uuid(),
    pocket_id   UUID         NOT NULL REFERENCES pockets (id),
    amount      INTEGER      NOT NULL CHECK (amount <> 0),
    date        DATE         NOT NULL,
    description VARCHAR(255),
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT now()
);

COMMENT ON COLUMN pocket_movements.amount IS 'Positivo: aparta dinero en el bolsillo. Negativo: lo libera.';

CREATE TABLE recurrent_payments (
    id                   UUID         PRIMARY KEY DEFAULT gen_random_uuid(),
    amount               INTEGER      NOT NULL CHECK (amount > 0),
    payment_frecuency_id SMALLINT     NOT NULL REFERENCES payment_frecuencies (id),
    user_id              UUID         NOT NULL REFERENCES app_users (id),
    name                 VARCHAR(100) NOT NULL,
    currency_code        CHAR(3)      NOT NULL REFERENCES currencies (code),
    next_payment_date    DATE         NOT NULL
);

CREATE TABLE transactions (
    id                   UUID         PRIMARY KEY DEFAULT gen_random_uuid(),
    amount               INTEGER      NOT NULL CHECK (amount > 0),
    transaction_type_id  SMALLINT     NOT NULL REFERENCES transaction_types (id),
    date                 DATE         NOT NULL,
    pocket_id            UUID         REFERENCES pockets (id),
    currency_code        CHAR(3)      NOT NULL REFERENCES currencies (code),
    recurrent_payment_id UUID         REFERENCES recurrent_payments (id),
    description          VARCHAR(255),
    external_id          VARCHAR(100) UNIQUE,
    created_at           TIMESTAMPTZ  NOT NULL DEFAULT now(),
    user_id              UUID         NOT NULL REFERENCES app_users (id)
);

COMMENT ON COLUMN transactions.amount IS 'Siempre positivo. transaction_type_id indica si es ingreso o gasto.';
COMMENT ON COLUMN transactions.external_id IS 'Identificador del origen (por ejemplo, n8n) para no registrar dos veces lo mismo.';

CREATE TABLE budgets (
    id            UUID    PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id       UUID    NOT NULL REFERENCES app_users (id),
    currency_code CHAR(3) NOT NULL REFERENCES currencies (code),
    amount        INTEGER NOT NULL CHECK (amount > 0),
    month         DATE    NOT NULL CHECK (EXTRACT(DAY FROM month) = 1),
    UNIQUE (user_id, currency_code, month)
);

-- ---------------------------------------------------------------------------
-- Índices (PostgreSQL no los crea solo para las claves foráneas)
-- ---------------------------------------------------------------------------

CREATE INDEX idx_refresh_tokens_family        ON refresh_tokens (family_id);
CREATE INDEX idx_refresh_tokens_user          ON refresh_tokens (user_id);
CREATE INDEX idx_transactions_user_date       ON transactions (user_id, date);
CREATE INDEX idx_transactions_pocket          ON transactions (pocket_id);
CREATE INDEX idx_transactions_recurrent       ON transactions (recurrent_payment_id);
CREATE INDEX idx_pocket_movements_pocket_date ON pocket_movements (pocket_id, date);
CREATE INDEX idx_recurrent_payments_user_date ON recurrent_payments (user_id, next_payment_date);
