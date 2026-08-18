# NYC Taxi Analytics Platform

Data platform de portfólio construída sobre **Google Cloud Platform (BigQuery)**, **dbt Cloud** e **Looker**, usando os dados públicos da NYC Taxi & Limousine Commission (TLC) como fonte.

## Arquitetura

```
bigquery-public-data.new_york_taxi_trips  (fonte pública)
            │
            ▼
   ┌─────────────────┐
   │     staging      │  views: limpeza, renomeação, padronização de tipos
   └─────────────────┘
            │
            ▼
   ┌─────────────────┐
   │   intermediate   │  view: union Yellow + Green, filtros de qualidade, surrogate keys
   └─────────────────┘
            │
            ▼
   ┌─────────────────┐
   │       marts       │  tabelas: modelo dimensional (Star Schema)
   │  fct_trips         │  incremental, particionada por mês, clusterizada
   │  dim_date           │
   │  dim_zone           │
   │  dim_payment_type   │
   └─────────────────┘
            │
            ▼
        Looker (LookML + Dashboards)
```

## Modelo dimensional

- **Fato**: `fct_trips` — uma linha por corrida (Yellow + Green Taxi, 2022)
- **Dimensões**: `dim_date`, `dim_zone`, `dim_payment_type`

## Decisões técnicas

- **Particionamento por mês** (`pickup_date`) e **clustering** por `service_type` + `pickup_location_id` no `fct_trips`, para reduzir bytes escaneados em consultas filtradas por período/serviço/zona — controle direto de custo no BigQuery.
- **Materialização incremental** com `insert_overwrite`, simulando como a tabela seria atualizada em um cenário de carga contínua, sem reprocessar o histórico inteiro a cada execução.
- **Testes de qualidade de dados** (`not_null`, `unique`, `accepted_values`, `relationships`) em todas as camadas, com integridade referencial entre fato e dimensões.
- **Filtros de qualidade** na camada intermediate (distância e duração de corrida implausíveis) para evitar outliers de digitação/erro de sensor comuns nesse tipo de dataset.

## Stack

| Camada | Ferramenta |
|---|---|
| Data Warehouse | Google BigQuery |
| Transformação | dbt Cloud |
| Orquestração | dbt Cloud (Jobs) |
| BI / Semantic Layer | Looker (LookML) |
| Fonte de dados | `bigquery-public-data.new_york_taxi_trips` |

## Como rodar

```bash
dbt deps
dbt build
```

## Próximos passos

- [ ] LookML: explores e dashboards sobre `fct_trips`
- [ ] Materialized views / BI Engine para consultas mais consumidas no Looker
- [ ] Terraform para provisionamento do dataset e permissões IAM
- [ ] CI (GitHub Actions) rodando `dbt build` em PRs
