#!/bin/bash
# ============================================================
#  populate.sh — Geração aleatória de dados
#  Gera todos os comandos Redis em memória e os envia de
#  uma vez via pipe, evitando um docker exec por linha.
# ============================================================
set -e

# ── Volumes ──────────────────────────────────────────────────
NUM_CLIENTES=500
NUM_PRODUTOS=20
NUM_PEDIDOS=5000

REDIS_PIPE="docker exec -i redis_fila_pedidos redis-cli"
REDIS_EXEC="docker exec redis_fila_pedidos redis-cli"

# ── Dados para geração aleatória ─────────────────────────────
PRIMEIRO=("Ana" "Bruno" "Carlos" "Daniela" "Eduardo" "Fernanda" "Gabriel" "Helena" "Igor" "Julia" "Kevin" "Laura" "Marcos" "Natalia" "Otavio" "Patricia" "Rafael" "Sandra" "Thiago" "Vanessa" "Wilson" "Pedro" "Mariana" "Lucas" "Beatriz" "Rodrigo" "Camila" "Felipe" "Amanda" "Gustavo")
ULTIMO=("Silva" "Souza" "Pereira" "Costa" "Oliveira" "Santos" "Lima" "Ferreira" "Rodrigues" "Alves" "Nascimento" "Carvalho" "Gomes" "Martins" "Araujo" "Barbosa" "Ribeiro" "Cardoso" "Moreira" "Nunes" "Machado" "Mendes" "Freitas" "Dias")
RUAS=("Rua das Flores" "Av. Brasil" "Rua XV de Novembro" "Av. Farrapos" "Rua Garibaldi" "Av. Ipiranga" "Rua Voluntarios da Patria" "Av. Sertorio" "Rua Sao Manoel" "Av. Carlos Gomes")
CIDADES=("Porto Alegre" "Canoas" "Novo Hamburgo" "Sao Leopoldo" "Gravatai" "Viamao" "Cachoeirinha" "Alvorada" "Esteio" "Sapucaia do Sul")

PROD_NOMES=("X-Burguer" "X-Bacon" "X-Frango" "X-Tudo" "X-Veggie" "Fritas P" "Fritas M" "Fritas G" "Onion Rings" "Refrigerante" "Suco Natural" "Agua" "Sorvete P" "Sorvete G" "Combo Duplo" "Combo Familia" "Nuggets 6pc" "Nuggets 12pc" "Salada" "Milkshake")
PROD_CENTS=(2590 2990 2790 3590 2490 1000 1250 1500 1300 700 900 400 800 1200 4590 8990 1800 2800 1600 1400)
PROD_CATS=("lanche" "lanche" "lanche" "lanche" "lanche" "acompanhamento" "acompanhamento" "acompanhamento" "acompanhamento" "bebida" "bebida" "bebida" "sobremesa" "sobremesa" "combo" "combo" "acompanhamento" "acompanhamento" "acompanhamento" "sobremesa")

# ── Gerador de comandos (stdout → pipe para redis-cli) ───────
generate_commands() {

    # Reset + metadados
    echo "FLUSHALL"
    echo "SET db:version \"1.0\""
    echo "SET db:created_at \"$(date +%Y-%m-%d)\""
    echo "SET db:projeto \"Fila de Pedidos - Trabalho Final BD2\""
    echo "SET contador:clientes $NUM_CLIENTES"
    echo "SET contador:produtos $NUM_PRODUTOS"
    echo "SET contador:pedidos $NUM_PEDIDOS"

    # ── Clientes ─────────────────────────────────────────────
    echo "Inserindo $NUM_CLIENTES clientes..." >&2
    for i in $(seq 1 $NUM_CLIENTES); do
        P="${PRIMEIRO[$((RANDOM % ${#PRIMEIRO[@]}))]}"
        U="${ULTIMO[$((RANDOM % ${#ULTIMO[@]}))]}"
        EMAIL="$(echo "$P$U" | tr '[:upper:]' '[:lower:]')${i}@email.com"
        TEL="519$(printf '%08d' $((RANDOM % 100000000)))"
        RUA="${RUAS[$((RANDOM % ${#RUAS[@]}))]}, $((RANDOM % 999 + 1))"
        CIDADE="${CIDADES[$((RANDOM % ${#CIDADES[@]}))]}"
        echo "HSET cliente:$i nome \"$P $U\" email \"$EMAIL\" telefone \"$TEL\" endereco \"$RUA, $CIDADE\""
    done

    # ── Produtos ─────────────────────────────────────────────
    echo "Inserindo $NUM_PRODUTOS produtos..." >&2
    for i in $(seq 1 $NUM_PRODUTOS); do
        IDX=$((i - 1))
        CENTS="${PROD_CENTS[$IDX]}"
        PRECO=$(printf "%d.%02d" $((CENTS / 100)) $((CENTS % 100)))
        ESTOQUE=$((RANDOM % 200 + 20))
        echo "HSET produto:$i nome \"${PROD_NOMES[$IDX]}\" preco \"$PRECO\" categoria \"${PROD_CATS[$IDX]}\" estoque \"$ESTOQUE\""
    done

    # ── Pedidos ──────────────────────────────────────────────
    echo "Inserindo $NUM_PEDIDOS pedidos..." >&2
    NOW=$(date +%s)

    for i in $(seq 1 $NUM_PEDIDOS); do
        CLI=$((RANDOM % NUM_CLIENTES + 1))

        # Status com distribuição realista (50% concluido, 20% processando, 20% pendente, 10% cancelado)
        R=$((RANDOM % 10))
        if   [ $R -lt 5 ]; then STATUS="concluido";    FILA="fila:concluidos"
        elif [ $R -lt 7 ]; then STATUS="processando";  FILA="fila:processando"
        elif [ $R -lt 9 ]; then STATUS="pendente";     FILA="fila:pendentes"
        else                    STATUS="cancelado";    FILA="fila:cancelados"
        fi

        # Data aleatória nos últimos 30 dias
        # RANDOM max = 32767; combina dois valores para cobrir 30 dias (2.592.000s)
        OFFSET=$(( (RANDOM * 32768 + RANDOM) % (30 * 86400) ))
        CRIADO_EPOCH=$((NOW - OFFSET))
        CRIADO=$(date -d "@$CRIADO_EPOCH" "+%Y-%m-%dT%H:%M:%S")
        ATUALIZADO=$(date -d "@$((CRIADO_EPOCH + RANDOM % 3600 + 300))" "+%Y-%m-%dT%H:%M:%S")

        # Itens: 1 a 3 produtos aleatórios
        NUM_ITEMS=$((RANDOM % 3 + 1))
        ITENS_STR=""
        TOTAL_CENTS=0

        for _ in $(seq 1 $NUM_ITEMS); do
            PROD=$((RANDOM % NUM_PRODUTOS + 1))
            QTD=$((RANDOM % 3 + 1))
            TOTAL_CENTS=$((TOTAL_CENTS + QTD * PROD_CENTS[PROD - 1]))
            NOME_P="${PROD_NOMES[$((PROD - 1))]}"
            ITENS_STR="${ITENS_STR:+$ITENS_STR, }${NOME_P} x${QTD}"
            echo "ZINCRBY ranking:produtos $QTD \"produto:$PROD\""
        done

        TOTAL=$(printf "%d.%02d" $((TOTAL_CENTS / 100)) $((TOTAL_CENTS % 100)))

        echo "HSET pedido:$i cliente_id \"$CLI\" itens \"$ITENS_STR\" valor_total \"$TOTAL\" status \"$STATUS\" criado_em \"$CRIADO\" atualizado_em \"$ATUALIZADO\""
        echo "LPUSH $FILA $i"
        echo "SADD cliente:$CLI:pedidos $i"

        [ $((i % 500)) -eq 0 ] && echo "  $i/$NUM_PEDIDOS pedidos gerados..." >&2
    done
}

echo "======================================"
echo " Populando Redis — Fila de Pedidos"
echo " $NUM_CLIENTES clientes | $NUM_PRODUTOS produtos | $NUM_PEDIDOS pedidos"
echo "======================================"

generate_commands | $REDIS_PIPE > /dev/null

echo ""
echo "======================================"
echo " Concluido!"
printf " Total de chaves no banco: %s\n" "$($REDIS_EXEC DBSIZE)"
echo "======================================"
