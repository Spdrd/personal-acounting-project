-- ATENCIÓN: borra TODAS las tablas del proyecto y sus datos. No se puede deshacer.
-- Solo elimina las tablas de esta lista. Si agregas una tabla al esquema, añádela aquí.
-- Después, ejecuta en orden: 01_ddl.sql, 02_seed.sql y 03_refresh_tokens.sql.

-- Cierra una transacción fallida anterior (error 25P02). Si no hay ninguna, solo muestra un aviso.
ROLLBACK;

DROP TABLE IF EXISTS
    refresh_tokens,
    transactions,
    pocket_movements,
    budgets,
    recurrent_payments,
    pockets,
    app_users,
    transaction_types,
    payment_frecuencies,
    currencies;
