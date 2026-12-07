# Dashboard no Looker Studio

O painel deste case roda no **Looker Studio** (gratuito), alimentado por
**tabelas agregadas** exportadas do PostgreSQL — não por conexão direta ao
banco. A fonte é uma Planilha Google com uma aba por tabela; o Looker Studio
conecta uma fonte de dados por aba.

> **Link público do relatório:** _pendente — publicar após a montagem (passos abaixo)._
> **Prints:** serão adicionados em [`docs/img/`](../docs/img/) ao lado dos prints da execução registrada.

## Fluxo dos dados

```
PostgreSQL (Docker) ──make exportar──▶ looker/dados/*.csv ──▶ Planilha Google ──▶ Looker Studio
        sql/exportar_looker.sql            (gerados, fora do git)    1 aba por tabela
```

- `make exportar` roda [`sql/exportar_looker.sql`](../sql/exportar_looker.sql),
  que usa a mesma lógica das 10 consultas em `sql/analises/` — os números do
  dashboard batem com os do README.
- Percentuais saem em **fração** (`0.068` = 6,8%): no Looker Studio, formate
  essas colunas como porcentagem.
- Como são tabelas agregadas (e não as 99 mil linhas de pedidos), os **filtros
  cruzados entre gráficos são limitados** — cada gráfico lê a sua aba. É a
  troca aceita para um case de portfólio reproduzível sem banco público.

## Abas, origem e visuais

| Aba (= CSV) | Origem (`sql/exportar_looker.sql`) | Pergunta | Visual sugerido |
|---|---|---|---|
| `kpis` | §1 KPIs gerais | Totais do período | Scorecards: receita, pedidos, ticket, nota, % atrasos, % recorrentes |
| `mensal` | §2 Evolução mensal | Como a receita evolui? | Série temporal (`mes` × `receita`), barras de `pedidos` |
| `uf` | §3 Estados | Quais UFs/regiões puxam a receita? | Barras por `uf` ordenadas por receita |
| `categorias` | §4 Curva ABC | Quais categorias concentram? | Pareto: barras `receita` + linha `acumulado` |
| `atraso_nota` | §5 Atraso × nota | Quanto o atraso derruba a nota? | Barras `nota_media` e `% notas 1–2` por `faixa` |
| `frete_regiao` | §6 Frete por região | Onde o frete pesa? | Barras `peso_frete_medio` e `% acima de 30%` por `regiao` |
| `cohort` | §7 Cohort de recompra | Os clientes voltam? | Linhas `recompra_90d`/`recompra_180d` por safra |
| `vendedores_decil` | §8 Vendedores | Onde os atrasos se concentram? | Barras `taxa_atraso` e `% dos atrasos` por decil |
| `pagamentos` | §9 Pagamentos | Como se paga? | Barras `pct_pedidos` por `forma_pagamento` |

## Páginas propostas

1. **Visão geral** — scorecards (`kpis`), série mensal (`mensal`), pagamentos (`pagamentos`)
2. **Categorias e regiões** — Pareto (`categorias`), barras por UF (`uf`)
3. **Entrega × satisfação** — nota por faixa de atraso (`atraso_nota`)
4. **Frete e regiões** — peso do frete por região (`frete_regiao`)
5. **Clientes e vendedores** — cohort (`cohort`), concentração de atrasos (`vendedores_decil`)

## Montagem (manual, ~30 min)

Pré-requisito: conta Google (diferente do Power BI online, o Looker Studio
aceita qualquer conta Google comum).

1. `make subir && make exportar` → CSVs em `looker/dados/`.
2. No Google Drive, crie uma planilha (ex.: `varejo_looker`) e importe cada
   CSV como uma aba, mantendo o nome do arquivo sem extensão. _(Uma planilha
   `.xlsx` consolidada, com as 9 abas, já foi gerada a partir desses CSVs e
   pode ser enviada de uma vez.)_
3. Em [looker.studio.google.com](https://looker.studio.google.com): **Criar →
   Relatório** em branco; para cada aba, **Adicionar dados** e selecionar a
   aba correspondente como fonte.
4. Monte as 5 páginas acima; formate as colunas `pct_*`/`participacao`/
   `acumulado`/`peso_frete*` como porcentagem.
5. **Compartilhar → qualquer pessoa com o link pode ver.** Cole o link no
   título desta seção e no README principal; salve os prints das páginas em
   `docs/img/dashboard-*.png` e referencie-os no README.

## Status

- [x] Exportação SQL das tabelas agregadas (`sql/exportar_looker.sql`)
- [x] CSVs gerados e validados (`make testar` + conferência dos totais)
- [x] Planilha `.xlsx` consolidada (9 abas) gerada a partir dos CSVs
- [ ] Upload da planilha para o Google Drive/Sheets
- [ ] Relatório montado no Looker Studio (5 páginas)
- [ ] Link público e prints do dashboard no repositório
