#!/bin/bash
# ============================================================
#  queries.sh — 10 consultas demonstrativas no Redis
#  Saída exibida no terminal e salva em output/
# ============================================================

R="docker exec redis_fila_pedidos redis-cli"

mkdir -p "$(dirname "$0")/../output"
OUTPUT_FILE="$(dirname "$0")/../output/queries_$(date +%Y-%m-%d_%H-%M-%S).txt"

# Redireciona stdout para terminal e arquivo simultaneamente
exec > >(tee "$OUTPUT_FILE")

sep() {
    echo ""
    echo "╔══════════════════════════════════════════════════════╗"
    printf  "║  %-52s  ║\n" "$1"
    echo "╚══════════════════════════════════════════════════════╝"
}

cmd() {
    echo "  Comando : $*"
    echo ""
}

# ── Cabeçalho ────────────────────────────────────────────────
echo "══════════════════════════════════════════════════════════"
echo "  Fila de Pedidos — Trabalho Final BD2"
echo "  Redis NoSQL — Consultas Demonstrativas"
printf "  Data/Hora : %s\n" "$(date '+%d/%m/%Y %H:%M:%S')"
echo "══════════════════════════════════════════════════════════"

# ─────────────────────────────────────────────────────────────
sep "Query 1 — Dados completos de um cliente [Hash]"
cmd "HGETALL cliente:1"
$R HGETALL cliente:1

# ─────────────────────────────────────────────────────────────
sep "Query 2 — Dados completos de um pedido [Hash]"
cmd "HGETALL pedido:100"
$R HGETALL pedido:100

# ─────────────────────────────────────────────────────────────
sep "Query 3 — Buscar campos específicos de um pedido [Hash]"
cmd "HGET pedido:100 status"
$R HGET pedido:100 status

echo ""
cmd "HMGET pedido:100 cliente_id valor_total status"
$R HMGET pedido:100 cliente_id valor_total status

# ─────────────────────────────────────────────────────────────
sep "Query 4 — Resumo de pedidos por status [List]"
cmd "LLEN fila:pendentes / processando / concluidos / cancelados"
printf "  %-16s %s\n" "pendentes:"   "$($R LLEN fila:pendentes)"
printf "  %-16s %s\n" "processando:" "$($R LLEN fila:processando)"
printf "  %-16s %s\n" "concluidos:"  "$($R LLEN fila:concluidos)"
printf "  %-16s %s\n" "cancelados:"  "$($R LLEN fila:cancelados)"

# ─────────────────────────────────────────────────────────────
sep "Query 5 — Listar os 10 primeiros pedidos pendentes [List]"
cmd "LRANGE fila:pendentes 0 9"
$R LRANGE fila:pendentes 0 9

# ─────────────────────────────────────────────────────────────
sep "Query 6 — Todos os pedidos de um cliente [Set]"
cmd "SMEMBERS cliente:1:pedidos"
$R SMEMBERS cliente:1:pedidos

echo ""
cmd "SCARD cliente:1:pedidos  (total de pedidos do cliente)"
$R SCARD cliente:1:pedidos

# ─────────────────────────────────────────────────────────────
sep "Query 7 — Top 5 produtos mais vendidos [Sorted Set]"
cmd "ZREVRANGE ranking:produtos 0 4 WITHSCORES"
$R ZREVRANGE ranking:produtos 0 4 WITHSCORES

# ─────────────────────────────────────────────────────────────
sep "Query 8 — Avançar pedido na fila: pendente → processando [List]"
cmd "LMOVE fila:pendentes fila:processando RIGHT LEFT"

echo "  Antes:"
printf "  %-16s %s\n" "  pendentes:"   "$($R LLEN fila:pendentes)"
printf "  %-16s %s\n" "  processando:" "$($R LLEN fila:processando)"
echo ""

MOVIDO=$($R LMOVE fila:pendentes fila:processando RIGHT LEFT)
echo "  Pedido movido: pedido $MOVIDO"
echo ""

echo "  Depois:"
printf "  %-16s %s\n" "  pendentes:"   "$($R LLEN fila:pendentes)"
printf "  %-16s %s\n" "  processando:" "$($R LLEN fila:processando)"

# ─────────────────────────────────────────────────────────────
sep "Query 9 — Produtos com mais de 500 vendas [Sorted Set]"
cmd "ZREVRANGEBYSCORE ranking:produtos +inf 500 WITHSCORES"
$R ZREVRANGEBYSCORE ranking:produtos +inf 500 WITHSCORES

# ─────────────────────────────────────────────────────────────
sep "Query 10 — Visão geral do banco [String / Sorted Set]"
cmd "DBSIZE | GET contador:* | ZCARD ranking:produtos"
printf "  %-32s %s\n" "Total de chaves no banco:"    "$($R DBSIZE)"
printf "  %-32s %s\n" "Total de clientes:"           "$($R GET contador:clientes)"
printf "  %-32s %s\n" "Total de produtos:"           "$($R GET contador:produtos)"
printf "  %-32s %s\n" "Total de pedidos:"            "$($R GET contador:pedidos)"
printf "  %-32s %s\n" "Produtos no ranking:"         "$($R ZCARD ranking:produtos)"
printf "  %-32s %s\n" "Versao do banco:"             "$($R GET db:version)"
printf "  %-32s %s\n" "Data de criacao:"             "$($R GET db:created_at)"

# ── Rodapé ───────────────────────────────────────────────────
echo ""
echo "══════════════════════════════════════════════════════════"
echo "  Consultas concluidas."
printf "  Arquivo salvo em: %s\n" "$OUTPUT_FILE"
echo "══════════════════════════════════════════════════════════"
echo ""
