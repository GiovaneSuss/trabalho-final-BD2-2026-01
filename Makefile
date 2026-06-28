up:
	docker compose up

create-db:
	docker exec -i redis_fila_pedidos redis-cli < scripts/create_db.redis

populate:
	bash scripts/populate.sh

queries:
	bash scripts/queries.sh

stop:
	docker compose stop

down:
	docker compose down

clean:
	docker compose down -v
