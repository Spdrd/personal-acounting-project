-- Datos iniciales de las tablas paramétricas.
-- Se puede ejecutar varias veces: actualiza los registros existentes sin duplicarlos.
-- Sin BEGIN/COMMIT a propósito: si algo falla en pgAdmin, la sesión no queda bloqueada (error 25P02).
-- Con psql, usa: psql -v ON_ERROR_STOP=1 -1 -f 02_seed.sql

INSERT INTO transaction_types (id, code, name) VALUES
    (1, 'income',  'Ingreso'),
    (2, 'expense', 'Gasto')
ON CONFLICT (id) DO UPDATE SET
    code = EXCLUDED.code,
    name = EXCLUDED.name;

INSERT INTO payment_frecuencies (id, code, name, interval_unit, interval_count) VALUES
    (1, 'weekly',    'Semanal',         'week',  1),
    (2, 'biweekly',  'Cada 2 semanas',  'week',  2),
    (3, 'monthly',   'Mensual',         'month', 1),
    (4, 'quarterly', 'Trimestral',      'month', 3),
    (5, 'yearly',    'Anual',           'year',  1)
ON CONFLICT (id) DO UPDATE SET
    code           = EXCLUDED.code,
    name           = EXCLUDED.name,
    interval_unit  = EXCLUDED.interval_unit,
    interval_count = EXCLUDED.interval_count;

INSERT INTO currencies (code, name, decimal_places) VALUES
    ('COP', 'Peso colombiano',      0),
    ('USD', 'Dólar estadounidense', 2)
ON CONFLICT (code) DO UPDATE SET
    name           = EXCLUDED.name,
    decimal_places = EXCLUDED.decimal_places;
