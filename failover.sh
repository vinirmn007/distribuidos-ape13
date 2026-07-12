#!/bin/bash

MASTER_PORT=5432
REPLICA1_PORT=5433
REPLICA2_PORT=5434
DB_USER="admin"
DB_NAME="testdb"
HOST="localhost"

export PGPASSWORD="admin"
export PAGER=cat

echo "=========================================="
echo "  SIMULACIÓN DE FAILOVER (PostgreSQL)"
echo "=========================================="

# 1. Detener el Master
echo ""
echo "[1] Deteniendo el contenedor MASTER (simulando caída)..."
sudo docker compose stop master

# 2. Promover la Réplica 1 a nuevo Master
echo ""
echo "[2] Promoviendo RÉPLICA 1 (puerto $REPLICA1_PORT) a nuevo MASTER..."
sudo docker exec -u postgres -t replica1 pg_ctl promote

echo "Esperando 2 segundos para que la promoción se complete..."
sleep 2

# 3. Probar escritura en la Réplica 1 (ahora Master)
echo ""
echo "[3] Insertando nuevo producto en la RÉPLICA 1 (debería tener éxito)..."
psql -h $HOST -p $REPLICA1_PORT -U $DB_USER -d $DB_NAME -c "
  INSERT INTO productos (nombre, precio) VALUES ('Producto Post-Failover', 777.77);
"

echo ""
echo "[RÉPLICA 1] Datos actuales:"
psql -h $HOST -p $REPLICA1_PORT -U $DB_USER -d $DB_NAME -c "
  SELECT * FROM productos ORDER BY id DESC;
"

# 4. Reconfigurar Réplica 2 para que siga a Réplica 1
echo ""
echo "[4] Reconfigurando RÉPLICA 2 para seguir a RÉPLICA 1 (nuevo master)..."
# Modificamos la cadena de conexión en postgresql.auto.conf para apuntar al host 'replica1'
sudo docker exec -u postgres -t replica2 sed -i 's/host=master/host=replica1/g' /var/lib/postgresql/data/postgresql.auto.conf

echo "Reiniciando RÉPLICA 2 para aplicar la nueva configuración..."
sudo docker compose restart replica2

echo "Esperando 3 segundos para la reconexión y replicación..."
sleep 3

# 5. Verificar que la Réplica 2 haya replicado los datos de la Réplica 1
echo ""
echo "[5] [RÉPLICA 2 - puerto $REPLICA2_PORT] Datos replicados desde RÉPLICA 1:"
psql -h $HOST -p $REPLICA2_PORT -U $DB_USER -d $DB_NAME -c "
  SELECT * FROM productos ORDER BY id DESC;
"

echo ""
echo "  Simulación de Failover Completada"
