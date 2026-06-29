# Fila de Pedidos — Trabalho Final BD2

Implementação de um sistema de fila de pedidos usando **Redis** como banco de dados NoSQL.

---

## Requisitos

- [Docker](https://www.docker.com/) instalado e rodando
- [Docker Compose](https://docs.docker.com/compose/) (já incluso no Docker Desktop)
- `make`

---

## Passo a passo para subir o projeto

### 1. Subir os containers

Abra um terminal na raiz do projeto e rode:

```bash
make up
```

> Os logs dos containers vão aparecer neste terminal. **Deixe ele aberto e abra um segundo terminal** para os próximos comandos.

---

### 2. Criar a estrutura base do banco

No **segundo terminal**, rode:

```bash
make create-db
```

Isso inicializa os contadores e metadados do banco (só precisa rodar uma vez após o `make up`).

---

## Estrutura do banco

| Chave | Tipo | Descrição |
|-------|------|-----------|
| `cliente:{id}` | Hash | Dados do cliente |
| `produto:{id}` | Hash | Dados do produto |
| `pedido:{id}` | Hash | Dados do pedido |
| `fila:pendentes` | List | Pedidos aguardando preparo (FIFO) |
| `fila:processando` | List | Pedidos em preparo |
| `fila:concluidos` | List | Pedidos entregues |
| `fila:cancelados` | List | Pedidos cancelados |
| `cliente:{id}:pedidos` | Set | IDs dos pedidos de cada cliente |
| `ranking:produtos` | Sorted Set | Produtos mais vendidos por quantidade |
| `contador:*` | String | Contadores de ID auto-incremento |
| `db:*` | String | Metadados do banco |

---

### 3. Acessar o RedisInsight

Abra o browser em:

```
http://localhost:5540
```

Na tela inicial clique em **"Add Redis Database"** e preencha:

| Campo | Valor |
|-------|-------|
| Connection URL | `redis://redis:6379` |

Clique em **"Add Redis Database"** para confirmar.

> O host é `redis` (nome do serviço no Docker) pois o RedisInsight roda dentro da mesma rede Docker que o Redis.

---

### 4. Popular o banco com dados de exemplo

No segundo terminal, rode:

```bash
make populate
```

Isso insere **500 clientes**, **20 produtos** e **5.000 pedidos** gerados aleatoriamente.  
Pode ser rodado novamente a qualquer momento para resetar o banco com novos dados.

---

### 5. Executar as consultas

```bash
make queries
```

Roda as 10 consultas demonstrativas e exibe o resultado no terminal.  
O output também é salvo automaticamente em `output/queries_YYYY-MM-DD_HH-MM-SS.txt`.

---

## Consultas implementadas

| # | Comando principal | Estrutura | Descrição |
|---|---|---|---|
| 1 | `HGETALL cliente:{id}` | Hash | Dados completos de um cliente |
| 2 | `HGETALL pedido:{id}` | Hash | Dados completos de um pedido |
| 3 | `HGET` / `HMGET` | Hash | Buscar campos específicos de um pedido |
| 4 | `LLEN fila:*` | List | Contagem de pedidos por status |
| 5 | `LRANGE fila:pendentes 0 9` | List | Listar os primeiros pedidos pendentes |
| 6 | `SMEMBERS` / `SCARD` | Set | Todos os pedidos de um cliente |
| 7 | `ZREVRANGE ... WITHSCORES` | Sorted Set | Top 5 produtos mais vendidos |
| 8 | `LMOVE fila:pendentes fila:processando` | List | Avançar pedido na fila |
| 9 | `ZREVRANGEBYSCORE ... +inf 1050` | Sorted Set | Produtos com mais de 1050 vendas |
| 10 | `DBSIZE` / `GET contador:*` / `ZCARD` | String / Geral | Visão geral do banco |

---

## Comandos disponíveis

| Comando | O que faz |
|---------|-----------|
| `make up` | Sobe os containers (Redis + RedisInsight) |
| `make create-db` | Inicializa a estrutura base do banco |
| `make populate` | Popula o banco com dados aleatórios |
| `make queries` | Executa as 10 consultas e salva o output |
| `make stop` | Para os containers (dados preservados) |
| `make down` | Remove os containers (dados preservados) |
| `make clean` | Remove containers e apaga todos os dados |
