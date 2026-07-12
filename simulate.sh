#!/bin/bash
# ============================================================
# simulate.sh - Simulación de escritura en Master y
#               verificación de replicación en las réplicas
# ============================================================

MASTER_PORT=5432
REPLICA1_PORT=5433
REPLICA2_PORT=5434
DB_USER="admin"
DB_NAME="testdb"
HOST="localhost"

export PGPASSWORD="admin"
export PAGER=cat


echo "=========================================="
echo "  SIMULACIÓN DE REPLICACIÓN PostgreSQL"
echo "=========================================="

# ----------------------------------------------------------
# 1. Crear tabla en el MASTER
# ----------------------------------------------------------
echo ""
echo "[MASTER] Creando tabla 'productos'..."
psql -h $HOST -p $MASTER_PORT -U $DB_USER -d $DB_NAME -c "
  CREATE TABLE IF NOT EXISTS productos (
    id SERIAL PRIMARY KEY,
    nombre VARCHAR(100),
    precio DECIMAL(10,2),
    creado_en TIMESTAMP DEFAULT NOW()
  );
"

# ----------------------------------------------------------
# 2. Insertar datos en el MASTER
# ----------------------------------------------------------
echo "[MASTER] Insertando datos..."
psql -h $HOST -p $MASTER_PORT -U $DB_USER -d $DB_NAME -c "
  INSERT INTO productos (nombre, precio) VALUES
    ('Laptop Dell XPS 15', 1299.99),
    ('Monitor LG 27\"', 349.50),
    ('Teclado Mecánico', 89.99),
    ('Mouse Logitech MX', 79.99),
    ('Audífonos Sony WH-1000', 299.00);
"

# ----------------------------------------------------------
# 3. Mostrar datos en el MASTER
# ----------------------------------------------------------
echo ""
echo "[MASTER - puerto $MASTER_PORT] Datos actuales:"
psql -h $HOST -p $MASTER_PORT -U $DB_USER -d $DB_NAME -c "
  SELECT * FROM productos ORDER BY id;
"

# ----------------------------------------------------------
# 4. Esperar un momento para que la replicación se propague
# ----------------------------------------------------------
echo "Esperando 2 segundos para replicación..."
sleep 2

# ----------------------------------------------------------
# 5. Verificar datos en RÉPLICA 1
# ----------------------------------------------------------
echo ""
echo "[RÉPLICA 1 - puerto $REPLICA1_PORT] Datos replicados:"
psql -h $HOST -p $REPLICA1_PORT -U $DB_USER -d $DB_NAME -c "
  SELECT * FROM productos ORDER BY id;
"

# ----------------------------------------------------------
# 6. Verificar datos en RÉPLICA 2
# ----------------------------------------------------------
echo ""
echo "[RÉPLICA 2 - puerto $REPLICA2_PORT] Datos replicados:"
psql -h $HOST -p $REPLICA2_PORT -U $DB_USER -d $DB_NAME -c "
  SELECT * FROM productos ORDER BY id;
"

# ----------------------------------------------------------
# 7. Verificar que las réplicas son de solo lectura
# ----------------------------------------------------------
echo ""
echo "=========================================="
echo "  PRUEBA DE SOLO LECTURA EN RÉPLICAS"
echo "=========================================="
echo ""
echo "[RÉPLICA 1] Intentando INSERT (debería fallar)..."
psql -h $HOST -p $REPLICA1_PORT -U $DB_USER -d $DB_NAME -c "
  INSERT INTO productos (nombre, precio) VALUES ('Test', 0.00);
" 2>&1 || true

# ----------------------------------------------------------
# 8. Verificar estado de replicación desde el Master
# ----------------------------------------------------------
echo ""
echo "=========================================="
echo "  ESTADO DE REPLICACIÓN (desde Master)"
echo "=========================================="
psql -h $HOST -p $MASTER_PORT -U $DB_USER -d $DB_NAME -c "
  SELECT client_addr, state, sent_lsn, write_lsn, flush_lsn, replay_lsn
  FROM pg_stat_replication;
"

echo ""
echo "Simulación completada."
