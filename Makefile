PSQL = docker compose exec -T db psql -U varejo -d varejo -v ON_ERROR_STOP=1 -P pager=off

.PHONY: dados subir testar analises exportar recarregar derrubar tudo

dados:        ## baixa o dataset Olist para data/raw/
	./scripts/baixar_dados.sh

subir: dados  ## sobe o PostgreSQL; na primeira vez, carrega e modela os dados
	@mkdir -p looker/dados
	docker compose up -d --wait

testar:       ## valida contagens de linhas e chaves únicas após a carga
	$(PSQL) -f /tests/validar_carga.sql

analises:     ## roda as consultas analíticas e salva os resultados em docs/resultados/
	@mkdir -p docs/resultados
	@for f in sql/analises/*.sql; do \
		n=$$(basename $$f .sql); echo "-> $$n"; \
		$(PSQL) -f /sql/analises/$$n.sql > docs/resultados/$$n.txt || exit 1; \
	done

exportar:     ## exporta as tabelas agregadas do dashboard (looker/dados/) para o Google Sheets / Looker Studio
	$(PSQL) -f /sql/exportar_looker.sql

recarregar:   ## apaga o banco e carrega tudo de novo
	docker compose down -v
	@mkdir -p looker/dados
	docker compose up -d --wait

derrubar:     ## para o container (mantém os dados)
	docker compose down

tudo: subir testar analises exportar
