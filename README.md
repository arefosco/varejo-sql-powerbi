# Varejo Olist: SQL, esquema estrela e Looker Studio

🇧🇷 Português · [🇺🇸 English](README.en.md)

Case de análise de dados de varejo com dados públicos de **~100 mil pedidos** de um marketplace brasileiro (Olist, 2016–2018): **PostgreSQL em Docker**, **esquema estrela**, **10 consultas analíticas** (CTEs, JOINs, window functions, cohort) e **dashboard no Looker Studio** alimentado pelas tabelas agregadas geradas pelo SQL.

## Perguntas de negócio

1. **Quais categorias e regiões puxam a receita**, e como ela evolui mês a mês?
2. **Qual o impacto do atraso na entrega na avaliação do cliente?**
3. **Onde o frete pesa demais** sobre o valor do pedido?
4. **Os clientes voltam a comprar?** Quanto da receita vem de recompra?
5. **Quais vendedores concentram atrasos** e avaliações ruins?

> Não há custo de produto no dataset, então **margem não é calculável**. As análises tratam de receita, frete, entrega, satisfação e retenção.

## O que os dados mostram

Período analisado: **jan/2017 a ago/2018** (meses completos). Receita = produtos + frete de pedidos não cancelados. Todos os números abaixo saem das consultas em [`sql/analises/`](sql/analises/), com resultados salvos em [`docs/resultados/`](docs/resultados/).

**Receita e concentração**
- **R$ 15,68 milhões** em **97.910 pedidos**, com ticket médio de **R$ 160,18**.
- De jan a ago, a receita de **2018 cresceu 140,4%** sobre 2017 (R$ 8,59 mi contra R$ 3,57 mi), mas **estabilizou** entre R$ 1,0 e 1,16 mi por mês desde jan/2018. O pico foi **nov/2017** (Black Friday): R$ 1,17 mi, +53,3% sobre outubro.
- **7 de 74 categorias geram 49,9% da receita** de produtos; 17 categorias somam 79,7% (curva ABC). As líderes são beleza e saúde, relógios e presentes, e cama, mesa e banho.
- **São Paulo responde por 37,4% da receita**, e o Sudeste por 64,6%. Estados do Norte e Nordeste têm ticket maior (de R$ 181 a R$ 265), mas pouco volume.

**Entrega e satisfação**
- **6,8%** dos pedidos entregues chegam depois da data prometida.
- **O atraso derruba a nota:** quem recebe 7 ou mais dias antes do prazo dá nota média **4,31**. Com 1 a 3 dias de atraso, cai para **3,29**; com **4 a 7 dias, para 2,10, e 67,7% das notas são 1 ou 2**; acima de 8 dias, fica em torno de **1,7**, com cerca de 80% de notas 1 ou 2.
- **Os atrasos estão concentrados:** entre os 424 vendedores com pelo menos 50 pedidos, os **10% piores atrasam 15,2%** dos pedidos (nota 3,86), contra **0,9%** dos 10% melhores (nota 4,34). Os **30% piores respondem por 53,9% de todos os atrasos**.

**Frete**
- No **Norte**, o frete é em média **28,4%** do valor do pedido, e passa de 30% em **40,6% dos pedidos**. No Sudeste, a média é 19,5%, e só 16,9% dos pedidos passam de 30%.
- Por categoria, o frete pesa mais em **eletrônicos (35,9%)** e **telefonia (30,0%)**: itens baratos com frete fixo.

**Clientes**
- **Só 3,04% dos clientes compram de novo**, e eles geram **2,98% da receita**. Na safra (cohort) de jan/2017 a fev/2018, a recompra em 180 dias é de **3,16%**.
- Quem volta leva em média (mediana) **71 dias** até a segunda compra.

**Pagamento e perdas**
- **75,5%** dos pedidos são pagos com cartão de crédito. No cartão, o ticket sobe com o parcelamento: **R$ 100,80 à vista** contra **R$ 334,81 em 7x ou mais**.
- Cancelamentos e indisponibilidades somam **1.182 pedidos (1,2%)** e **R$ 102,5 mil**. É pouco: não é a prioridade.

## Recomendações de negócio

1. **Atacar o atraso, onde ele se concentra.** O atraso é a principal alavanca da avaliação: a partir de 4 dias, a nota média cai abaixo de 2,1. Comece pelos **43 vendedores do pior decil (15,2% de atraso)**, com metas de prazo de postagem e revisão do prazo prometido, e avise o cliente proativamente quando um pedido entrar em risco. Meta de acompanhamento: % de entregas atrasadas e % de notas 1 e 2.
2. **Criar um programa de recompra.** Com 3% de clientes recorrentes, quase toda a receita depende de aquisição. Uma ação pós-compra perto dos **60 a 70 dias** (antes da mediana de 71 dias para a segunda compra), focada nas categorias de reposição que lideram a receita (beleza e saúde, cama, mesa e banho), é a forma mais barata de crescer depois que a receita estabilizou em 2018.
3. **Reduzir o peso do frete no Norte e Nordeste.** Com frete acima de 30% do pedido em 40,6% (Norte) e 34,8% (Nordeste) dos casos, vale testar frete subsidiado acima de um ticket mínimo e priorizar vendedores mais próximos dessas regiões, sobretudo em eletrônicos e telefonia.

## Dashboard (Looker Studio)

O relatório é montado no Looker Studio a partir das **tabelas agregadas** que o SQL exporta (`make exportar` → `looker/dados/`, uma aba Planilha Google por tabela). O roteiro completo — páginas, fontes e visuais — está em [`looker/README.md`](looker/README.md).

> 🖼️ **Link público do relatório e prints do dashboard:** serão adicionados aqui após a montagem (prints em `docs/img/`). Os números são os mesmos das consultas abaixo.

| Página | Pergunta | Fonte |
|---|---|---|
| Visão geral | KPIs, evolução mensal e pagamentos | `kpis`, `mensal`, `pagamentos` |
| Categorias e regiões | Curva ABC e receita por UF | `categorias`, `uf` |
| Entrega × satisfação | Nota por faixa de atraso | `atraso_nota` |
| Frete e regiões | Peso do frete por região | `frete_regiao` |
| Clientes e vendedores | Cohort de recompra e concentração de atrasos | `cohort`, `vendedores_decil` |

## Dados e licença

- **Fonte:** [Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) (Kaggle), publicado pela Olist.
- **Licença dos dados:** [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/): uso **não comercial**, com atribuição e compartilhamento pela mesma licença. O dataset **não é versionado** neste repositório: o script `scripts/baixar_dados.sh` baixa os arquivos.
- **Privacidade:** os IDs de clientes, vendedores e pedidos são anônimos na origem. O texto livre das avaliações não é usado no modelo nem nas exportações; só a nota de 1 a 5.

## Modelagem: esquema estrela

```mermaid
erDiagram
    dim_data      ||--o{ fato_pedido      : data_key
    dim_cliente   ||--o{ fato_pedido      : cliente_key
    dim_data      ||--o{ fato_item_pedido : data_key
    dim_cliente   ||--o{ fato_item_pedido : cliente_key
    dim_produto   ||--o{ fato_item_pedido : produto_key
    dim_vendedor  ||--o{ fato_item_pedido : vendedor_key
    fato_pedido   ||--|{ fato_item_pedido : order_id

    fato_pedido {
        text order_id PK
        int data_key FK
        int cliente_key FK
        text status
        numeric valor_produtos
        numeric valor_frete
        numeric valor_total
        int nota
        int dias_atraso
        bool atrasado
    }
    fato_item_pedido {
        text order_id PK
        int item_seq PK
        int produto_key FK
        int vendedor_key FK
        numeric preco
        numeric frete
    }
    dim_data {
        int data_key PK
        date data
        text ano_mes
    }
    dim_cliente {
        int cliente_key PK
        text cidade
        text uf
        text regiao
    }
    dim_produto {
        int produto_key PK
        text categoria
        numeric peso_g
    }
    dim_vendedor {
        int vendedor_key PK
        text uf
        text regiao
    }
```

![Esquema estrela](docs/img/00_esquema_estrela.png)

- **Dois fatos com granularidades diferentes:** `fato_pedido` (1 linha por pedido: pagamento, nota, entrega) e `fato_item_pedido` (1 linha por item: categoria e vendedor). Isso evita somar o frete ou a nota do pedido várias vezes.
- **Cliente = pessoa** (`customer_unique_id`): o Olist gera um `customer_id` por pedido, o que esconderia a recompra.
- **Regras de limpeza**, documentadas em [`sql/init/02_modelo_estrela.sql`](sql/init/02_modelo_estrela.sql):
  - datas tipadas, com vazios convertidos em NULL;
  - cidades padronizadas;
  - categorias sem nome ou sem tradução tratadas;
  - avaliações duplicadas por pedido: fica a mais recente;
  - métricas de entrega só para pedidos entregues.

## Como foi feito (execução registrada)

Prints da execução real, de 04/12/2026. Assim, dá para ver o processo sem subir o Docker.

| Etapa | Print |
|---|---|
| **1. Ambiente:** PostgreSQL 16 sobe com `make recarregar`, acessível só em localhost | ![Docker](docs/img/01_docker_subir.png) |
| **2. Carga automática:** os CSVs entram no staging (`COPY`) e viram o esquema estrela (`SELECT`), com as contagens esperadas | ![Carga](docs/img/02_carga_automatica.png) |
| **3. Testes:** contagens, chaves únicas e integridade passam | ![Testes](docs/img/03_testes_carga.png) |
| **4. Modelo:** linhas de cada dimensão e fato | ![Modelo](docs/img/04_modelo_estrela.png) |
| **5. Atraso x nota:** a consulta que sustenta a principal conclusão | ![Atraso](docs/img/05_consulta_atraso_nota.png) |
| **6. Vendedores:** concentração de atrasos por decil (`NTILE`) | ![Vendedores](docs/img/06_consulta_vendedores.png) |
| **7. Cohort:** recompra em 90 e 180 dias por safra | ![Cohort](docs/img/07_consulta_cohort.png) |

Os resultados completos das 10 consultas estão em [`docs/resultados/`](docs/resultados/).

## Consultas SQL

| Arquivo | Pergunta | Técnicas |
|---|---|---|
| [01_receita_mensal](sql/analises/01_receita_mensal.sql) | Evolução mensal e crescimento | CTE, `LAG`, `SUM OVER (PARTITION BY)` |
| [02_pareto_categorias](sql/analises/02_pareto_categorias.sql) | Concentração por categoria (ABC) | `RANK`, % acumulado com `SUM OVER` |
| [03_receita_regiao_uf](sql/analises/03_receita_regiao_uf.sql) | Receita por região e UF | `ROW_NUMBER` por partição, participação |
| [04_atraso_vs_avaliacao](sql/analises/04_atraso_vs_avaliacao.sql) | Atraso x nota do cliente | `CASE`, `FILTER`, `UNION ALL` |
| [05_peso_do_frete](sql/analises/05_peso_do_frete.sql) | Onde o frete pesa | `PERCENTILE_CONT` (mediana), `HAVING` |
| [06_cohort_recompra](sql/analises/06_cohort_recompra.sql) | Recompra por safra em 90 e 180 dias | Cohort, `MIN OVER`, `bool_or` |
| [07_receita_recorrente](sql/analises/07_receita_recorrente.sql) | Receita de recompra e intervalo entre compras | `ROW_NUMBER`, `LAG`, mediana |
| [08_vendedores_risco](sql/analises/08_vendedores_risco.sql) | Concentração de atrasos por vendedor | `NTILE` (decis), `SUM OVER` |
| [09_pagamentos](sql/analises/09_pagamentos.sql) | Formas de pagamento e parcelamento | Agregação, participação |
| [10_cancelamentos](sql/analises/10_cancelamentos.sql) | Perdas por cancelamento | `FILTER`, `LAG` trimestral |

## Como reproduzir

Requisitos: Docker (com Docker Compose), `make`, `curl` e `unzip`.

```bash
git clone https://github.com/arefosco/varejo-sql-dashboard.git
cd varejo-sql-dashboard
make subir      # baixa o dataset (~120 MB) e sobe o PostgreSQL; a carga e a modelagem rodam sozinhas
make testar     # valida contagens de linhas e chaves únicas
make analises   # roda as 10 consultas e salva os resultados em docs/resultados/
make exportar   # gera as tabelas agregadas em looker/dados/ (para o Google Sheets / Looker Studio)
```

O banco fica em `localhost:5433`, banco `varejo`, usuário e senha `varejo` (credenciais locais de exemplo; a porta só aceita conexões do próprio computador, e a senha pode ser trocada com `POSTGRES_PASSWORD=... make subir`). Para recomeçar do zero: `make recarregar`.

Conferência do % de entregas atrasadas citado acima:

```sql
SELECT round(100.0 * count(*) FILTER (WHERE atrasado) / count(*), 1)
FROM dw.fato_pedido
WHERE atrasado IS NOT NULL AND data_key BETWEEN 20170101 AND 20180831;   -- 6.8
```

**Testado em 04/12/2026** (macOS, Docker 29.6, PostgreSQL 16): a carga e a modelagem levaram cerca de 20 segundos, e todos os testes e consultas rodaram sem erro.

## Testes

[`tests/validar_carga.sql`](tests/validar_carga.sql) interrompe com erro se:
- alguma tabela de staging não tiver exatamente as linhas dos CSVs originais;
- os fatos perderem ou duplicarem pedidos (99.441) ou itens (112.650);
- houver chave de negócio duplicada (pedido, item ou cliente);
- houver preço menor ou igual a zero, frete negativo, nota fora de 1 a 5, ou pedido sem data ou cliente.

## Estrutura

```
├── docker-compose.yml        PostgreSQL 16 com carga automática
├── Makefile                  subir, testar, analises, exportar, recarregar
├── scripts/baixar_dados.sh   download do dataset (sem conta no Kaggle)
├── sql/
│   ├── init/01_staging.sql         carga bruta (COPY) em TEXT
│   ├── init/02_modelo_estrela.sql  limpeza + dimensões + fatos
│   ├── analises/01..10_*.sql       consultas analíticas comentadas
│   └── exportar_looker.sql         exportação das tabelas agregadas do dashboard
├── tests/validar_carga.sql   testes de contagem e chaves únicas
├── docs/
│   ├── resultados/           saída das consultas (base dos números deste README)
│   └── img/                  prints da execução registrada
└── looker/                   roteiro e fontes do dashboard no Looker Studio
```

## Stack

PostgreSQL 16 · Docker Compose · SQL (CTEs, window functions, cohort) · Looker Studio (Google Sheets) · Make · Bash

## Limitações

- **Sem custo de produto:** não dá para medir margem nem lucro; a análise usa receita e frete.
- **Dados de 2016 a 2018, de um único marketplace:** os padrões ilustram o método e não refletem o varejo atual.
- **A nota vem de quem respondeu a avaliação.** Pedidos sem nota (0,8%) ficam fora da análise de satisfação.
- **Correlação, não causa:** a queda da nota com o atraso é forte e consistente, mas não controla outros fatores (produto, vendedor, região).
- **Cancelamentos:** pedidos indisponíveis muitas vezes não têm itens, então o valor perdido está subestimado.
- **Dashboard:** o relatório fica no Looker Studio, alimentado pelas tabelas agregadas de `looker/` (_planilha, não o banco direto_); pode ser refeito com `make exportar`. Como as fontes são agregadas, filtros cruzados entre gráficos são limitados.

## Licença

Código sob [licença MIT](LICENSE). Dados do Olist sob **CC BY-NC-SA 4.0**, não incluídos no repositório (ver [DATA_LICENSE.md](DATA_LICENSE.md)).
