-- Sesiones de usuario de la API (refresh tokens rotativos).
-- Ejecutar después de 01_ddl.sql.
-- Sin BEGIN/COMMIT a propósito: si algo falla en pgAdmin, la sesión no queda bloqueada (error 25P02).
-- Con psql, usa: psql -v ON_ERROR_STOP=1 -1 -f 03_refresh_tokens.sql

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

CREATE INDEX idx_refresh_tokens_family ON refresh_tokens (family_id);
CREATE INDEX idx_refresh_tokens_user   ON refresh_tokens (user_id);
