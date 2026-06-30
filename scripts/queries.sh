#!/bin/bash
# ============================================================
#  queries.sh — 10 consultas demonstrativas no Redis
#  Cada query exibe: resultado + tempo de execução + análise
#  (encoding interno, memória, complexidade, elementos)
# ============================================================

R="docker exec redis_fila_pedidos redis-cli"

mkdir -p "$(dirname "$0")/../output"
OUTPUT_FILE="$(dirname "$0")/../output/queries_$(date +%Y-%m-%d_%H-%M-%S).txt"
exec > >(tee "$OUTPUT_FILE")

# ── Helpers ──────────────────────────────────────────────────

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

# Imprime bloco de análise após cada query
# Uso: analise <key> <complexidade> <tipo_busca> <retornados> <total> <elapsed_us>
analise() {
    local KEY="$1" COMPLEXITY="$2" SEARCH="$3" RET="$4" TOTAL="$5" US="$6"
    local ENC MEM MS_INT MS_DEC

    ENC=$($R OBJECT ENCODING "$KEY" 2>/dev/null || echo "N/A")
    MEM=$($R MEMORY USAGE "$KEY" 2>/dev/null || echo "N/A")
    MS_INT=$(( US / 1000 ))
    MS_DEC=$(( US % 1000 ))

    echo ""
    echo "  ┌─ Análise ─────────────────────────────────────────────────────"
    printf "  │  %-26s %d.%03dms\n"  "Tempo de execução:"  "$MS_INT" "$MS_DEC"
    printf "  │  %-26s %s\n"         "Tipo de busca:"      "$SEARCH"
    printf "  │  %-26s %s\n"         "Complexidade:"       "$COMPLEXITY"
    printf "  │  %-26s %s\n"         "Encoding interno:"   "$ENC"
    printf "  │  %-26s %s bytes\n"   "Memória da chave:"   "$MEM"
    printf "  │  %-26s %s de %s\n"   "Elementos:"          "$RET" "$TOTAL"
    echo   "  └───────────────────────────────────────────────────────────────"
}

# Mede tempo em microsegundos ao redor de um bloco
# Uso: START=$(ts); ...; US=$(elapsed $START)
ts()      { date +%s%N; }
elapsed() { echo $(( ($(date +%s%N) - $1) / 1000 )); }

# ── Cabeçalho ────────────────────────────────────────────────
echo "════════════════════════════════════════════════════════════════════"
echo "  Fila de Pedidos — Trabalho Final BD2"
echo "  Redis NoSQL — Consultas Demonstrativas"
printf "  Data/Hora : %s\n" "$(date '+%d/%m/%Y %H:%M:%S')"
echo "  Nota: tempo inclui overhead do docker exec (~5-15ms por chamada)"
echo "════════════════════════════════════════════════════════════════════"

# ─────────────────────────────────────────────────────────────
sep "Query 1 — Dados completos de um cliente [Hash]"
cmd "HGETALL cliente:1"
T=$(ts); $R HGETALL cliente:1; US=$(elapsed $T)
analise "cliente:1" \
    "O(N) — N = número de campos" \
    "Lookup direto por chave exata" \
    "$($R HLEN cliente:1) campos" \
    "$($R HLEN cliente:1) campos totais" \
    "$US"

# ─────────────────────────────────────────────────────────────
sep "Query 2 — Dados completos de um pedido [Hash]"
cmd "HGETALL pedido:100"
T=$(ts); $R HGETALL pedido:100; US=$(elapsed $T)
analise "pedido:100" \
    "O(N) — N = número de campos" \
    "Lookup direto por chave exata" \
    "$($R HLEN pedido:100) campos" \
    "$($R HLEN pedido:100) campos totais" \
    "$US"

# ─────────────────────────────────────────────────────────────
sep "Query 3 — Buscar campos específicos de um pedido [Hash]"
cmd "HGET pedido:100 status"
T=$(ts); $R HGET pedido:100 status; US=$(elapsed $T)
echo ""
cmd "HMGET pedido:100 cliente_id valor_total status"
T2=$(ts); $R HMGET pedido:100 cliente_id valor_total status; US2=$(elapsed $T2)
TOTAL_FIELDS=$($R HLEN pedido:100)
echo ""
echo "  ┌─ Análise ─────────────────────────────────────────────────────"
MS1_INT=$(( US / 1000 ));  MS1_DEC=$(( US % 1000 ))
MS2_INT=$(( US2 / 1000 )); MS2_DEC=$(( US2 % 1000 ))
ENC=$($R OBJECT ENCODING pedido:100 2>/dev/null || echo "N/A")
MEM=$($R MEMORY USAGE pedido:100 2>/dev/null || echo "N/A")
printf "  │  %-26s %d.%03dms (HGET) / %d.%03dms (HMGET)\n" "Tempo de execução:" "$MS1_INT" "$MS1_DEC" "$MS2_INT" "$MS2_DEC"
printf "  │  %-26s %s\n" "Tipo de busca:"    "Lookup de campo específico em Hash"
printf "  │  %-26s %s\n" "Complexidade:"     "O(1) HGET — O(N) HMGET onde N = campos pedidos"
printf "  │  %-26s %s\n" "Encoding interno:" "$ENC"
printf "  │  %-26s %s bytes\n" "Memória da chave:"  "$MEM"
printf "  │  %-26s %s\n" "Elementos:"        "1 / 3 campos pedidos de $TOTAL_FIELDS totais"
echo   "  └───────────────────────────────────────────────────────────────"

# ─────────────────────────────────────────────────────────────
sep "Query 4 — Resumo de pedidos por status [List]"
cmd "LLEN fila:pendentes / processando / concluidos / cancelados"
T=$(ts)
P=$($R LLEN fila:pendentes)
PR=$($R LLEN fila:processando)
C=$($R LLEN fila:concluidos)
CA=$($R LLEN fila:cancelados)
US=$(elapsed $T)
printf "  %-16s %s\n" "pendentes:"   "$P"
printf "  %-16s %s\n" "processando:" "$PR"
printf "  %-16s %s\n" "concluidos:"  "$C"
printf "  %-16s %s\n" "cancelados:"  "$CA"
TOTAL=$(( P + PR + C + CA ))
MS_INT=$(( US / 1000 )); MS_DEC=$(( US % 1000 ))
echo ""
echo "  ┌─ Análise ─────────────────────────────────────────────────────"
printf "  │  %-26s %d.%03dms (4 chamadas LLEN)\n" "Tempo de execução:" "$MS_INT" "$MS_DEC"
printf "  │  %-26s %s\n" "Tipo de busca:"    "Leitura de metadado de List (sem varredura)"
printf "  │  %-26s %s\n" "Complexidade:"     "O(1) por LLEN — Redis mantém contador interno"
printf "  │  %-26s %s\n" "Encoding interno:" "$($R OBJECT ENCODING fila:pendentes 2>/dev/null)"
printf "  │  %-26s %s\n" "Elementos:"        "$TOTAL de $TOTAL pedidos contabilizados"
echo   "  └───────────────────────────────────────────────────────────────"

# ─────────────────────────────────────────────────────────────
sep "Query 5 — Listar os 10 primeiros pedidos pendentes [List]"
cmd "LRANGE fila:pendentes 0 9"
TOTAL_PEND=$($R LLEN fila:pendentes)
T=$(ts); $R LRANGE fila:pendentes 0 9; US=$(elapsed $T)
analise "fila:pendentes" \
    "O(S+N) — S = offset, N = elementos retornados" \
    "Acesso por intervalo de índice em List" \
    "10 elementos" \
    "$TOTAL_PEND na fila" \
    "$US"

# ─────────────────────────────────────────────────────────────
sep "Query 6 — Todos os pedidos de um cliente [Set]"
cmd "SMEMBERS cliente:1:pedidos"
TOTAL_SET=$($R SCARD cliente:1:pedidos)
T=$(ts); $R SMEMBERS cliente:1:pedidos; US=$(elapsed $T)
echo ""
cmd "SCARD cliente:1:pedidos  (total de pedidos do cliente)"
$R SCARD cliente:1:pedidos
analise "cliente:1:pedidos" \
    "O(N) — N = elementos do Set" \
    "Leitura completa de Set (todos os membros)" \
    "$TOTAL_SET elementos" \
    "$TOTAL_SET elementos totais" \
    "$US"

# ─────────────────────────────────────────────────────────────
sep "Query 7 — Top 5 produtos mais vendidos [Sorted Set]"
cmd "ZREVRANGE ranking:produtos 0 4 WITHSCORES"
TOTAL_RANK=$($R ZCARD ranking:produtos)
T=$(ts); $R ZREVRANGE ranking:produtos 0 4 WITHSCORES; US=$(elapsed $T)
analise "ranking:produtos" \
    "O(log N + M) — N = total, M = retornados" \
    "Acesso por rank em Sorted Set (skiplist + hashtable)" \
    "5 elementos" \
    "$TOTAL_RANK no ranking" \
    "$US"

# ─────────────────────────────────────────────────────────────
sep "Query 8 — Avançar pedido na fila: pendente → processando [List]"
cmd "LMOVE fila:pendentes fila:processando RIGHT LEFT"
ANTES_P=$($R LLEN fila:pendentes)
ANTES_PR=$($R LLEN fila:processando)
echo "  Antes:"
printf "  %-18s %s\n" "  pendentes:"   "$ANTES_P"
printf "  %-18s %s\n" "  processando:" "$ANTES_PR"
echo ""
T=$(ts); MOVIDO=$($R LMOVE fila:pendentes fila:processando RIGHT LEFT); US=$(elapsed $T)
echo "  Pedido movido: pedido $MOVIDO"
echo ""
echo "  Depois:"
printf "  %-18s %s\n" "  pendentes:"   "$($R LLEN fila:pendentes)"
printf "  %-18s %s\n" "  processando:" "$($R LLEN fila:processando)"
MS_INT=$(( US / 1000 )); MS_DEC=$(( US % 1000 ))
ENC=$($R OBJECT ENCODING fila:pendentes 2>/dev/null || echo "N/A")
MEM=$($R MEMORY USAGE fila:pendentes 2>/dev/null || echo "N/A")
echo ""
echo "  ┌─ Análise ─────────────────────────────────────────────────────"
printf "  │  %-26s %d.%03dms\n" "Tempo de execução:"  "$MS_INT" "$MS_DEC"
printf "  │  %-26s %s\n" "Tipo de busca:"    "Transferência atômica entre duas Lists"
printf "  │  %-26s %s\n" "Complexidade:"     "O(1) — operação atômica, sem varredura"
printf "  │  %-26s %s\n" "Encoding interno:" "$ENC"
printf "  │  %-26s %s bytes\n" "Memória da chave:"  "$MEM"
printf "  │  %-26s %s\n" "Elementos:"        "1 movido (pop direita → push esquerda)"
echo   "  └───────────────────────────────────────────────────────────────"

# ─────────────────────────────────────────────────────────────
sep "Query 9 — Produtos com mais de 1050 vendas [Sorted Set]"
cmd "ZREVRANGEBYSCORE ranking:produtos +inf 1050 WITHSCORES"
TOTAL_RANK=$($R ZCARD ranking:produtos)
T=$(ts); RESULT=$($R ZREVRANGEBYSCORE ranking:produtos +inf 1050 WITHSCORES); US=$(elapsed $T)
echo "$RESULT"
RET_COUNT=$(echo "$RESULT" | grep -c "produto:" || true)
analise "ranking:produtos" \
    "O(log N + M) — N = total, M = retornados" \
    "Busca por intervalo de score em Sorted Set (skiplist)" \
    "$RET_COUNT produtos" \
    "$TOTAL_RANK no ranking" \
    "$US"

# ─────────────────────────────────────────────────────────────
sep "Query 10 — Visão geral do banco [String / Sorted Set]"
cmd "DBSIZE | GET contador:* | ZCARD ranking:produtos"
T=$(ts)
DBSIZE=$($R DBSIZE)
CLI=$($R GET contador:clientes)
PROD=$($R GET contador:produtos)
PED=$($R GET contador:pedidos)
RANK=$($R ZCARD ranking:produtos)
VER=$($R GET db:version)
DT=$($R GET db:created_at)
US=$(elapsed $T)
printf "  %-32s %s\n" "Total de chaves no banco:"    "$DBSIZE"
printf "  %-32s %s\n" "Total de clientes:"           "$CLI"
printf "  %-32s %s\n" "Total de produtos:"           "$PROD"
printf "  %-32s %s\n" "Total de pedidos:"            "$PED"
printf "  %-32s %s\n" "Produtos no ranking:"         "$RANK"
printf "  %-32s %s\n" "Versao do banco:"             "$VER"
printf "  %-32s %s\n" "Data de criacao:"             "$DT"
MS_INT=$(( US / 1000 )); MS_DEC=$(( US % 1000 ))
echo ""
echo "  ┌─ Análise ─────────────────────────────────────────────────────"
printf "  │  %-26s %d.%03dms (7 chamadas)\n" "Tempo de execução:" "$MS_INT" "$MS_DEC"
printf "  │  %-26s %s\n" "Tipo de busca:"    "Lookups diretos em Strings + metadados do servidor"
printf "  │  %-26s %s\n" "Complexidade:"     "O(1) por GET/DBSIZE/ZCARD"
printf "  │  %-26s %s\n" "Encoding interno:" "embstr (Strings curtas)"
printf "  │  %-26s %s\n" "Elementos:"        "7 valores recuperados"
echo   "  └───────────────────────────────────────────────────────────────"

# ── Rodapé ───────────────────────────────────────────────────
echo ""
echo "════════════════════════════════════════════════════════════════════"
echo "  Consultas concluidas."
printf "  Arquivo salvo em: %s\n" "$OUTPUT_FILE"
echo "════════════════════════════════════════════════════════════════════"
echo ""
