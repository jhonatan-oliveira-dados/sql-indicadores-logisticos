# SQL — Indicadores Logísticos

Kit SQL reutilizável para vendas, estoque e entregas: modelagem, dados de exemplo, índices e consultas analíticas prontas para conectar em Excel ou Power BI.

> **Dados fictícios:** a massa de exemplo (5 clientes, 6 produtos, 3 rotas, 10 pedidos) é fictícia, criada para testar as consultas — incluindo um atraso e uma entrega parcial.

## Problema

Sem um modelo de dados consistente, indicadores como OTIF, custo por rota e giro de estoque são calculados de forma diferente em cada relatório, e o saldo de estoque manual diverge do movimento real.

## Solução

Um kit numerado, executável em sequência:

1. **`01_schema.sql`** — tabelas `clientes`, `produtos`, `rotas`, `pedidos`, `itens_pedido`, `entregas`, `estoque_movimentos` + views de saldo e resumo. O estoque é **derivado dos movimentos**, sem saldo manual divergente.
2. **`02_dados_exemplo.sql`** — massa fictícia para validar tudo de imediato.
3. **`03_indices.sql`** — índices para cliente/data, status/prazo, produto, rota/entrega e estoque.
4. **`04_consultas_analiticas.sql`** — OTIF geral e mensal, custo por rota/km/% de vendas, giro e cobertura, rankings com curva ABC, atrasos e parciais, fila operacional e ruptura.

OTIF = entregue **no prazo** e **completo**, somando os itens do pedido.

## Tecnologias

- SQL padrão testado em SQLite; notas de adaptação para PostgreSQL/MySQL no fim de `04_consultas_analiticas.sql` e nas consultas

## Como rodar

```bash
sqlite3 demo.db < 01_schema.sql
sqlite3 demo.db < 02_dados_exemplo.sql
sqlite3 demo.db < 03_indices.sql
sqlite3 -header -column demo.db < 04_consultas_analiticas.sql
```

Resultado esperado com a massa de exemplo: **8 pedidos entregues, OTIF de 75%**.

## Estrutura

```
.
├── 01_schema.sql
├── 02_dados_exemplo.sql
├── 03_indices.sql
├── 04_consultas_analiticas.sql
├── LICENSE
└── README.md
```

## Autor

**Jhonatan Oliveira** — Supervisor de Operações Logísticas e especialista em dados (Power BI, Excel avançado e SQL). [LinkedIn](https://www.linkedin.com/in/jhonatan-oliveira-2480b0207)

## Licença

MIT — veja [LICENSE](LICENSE).
