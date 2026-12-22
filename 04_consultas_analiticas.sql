-- Consultas analíticas reutilizáveis (SQLite).
-- Ajuste o período trocando as datas nos filtros quando necessário.

-- 1) OTIF geral: entregue no prazo (On Time) E completo (In Full)
SELECT
    COUNT(*) AS pedidos_entregues,
    SUM(CASE WHEN date(e.data_entrega) <= date(p.data_prevista) THEN 1 ELSE 0 END) AS no_prazo,
    SUM(CASE WHEN agg.qtd_entregue >= agg.qtd_pedida THEN 1 ELSE 0 END) AS completos,
    SUM(CASE WHEN date(e.data_entrega) <= date(p.data_prevista)
              AND agg.qtd_entregue >= agg.qtd_pedida THEN 1 ELSE 0 END) AS otif_pedidos,
    ROUND(100.0 * SUM(CASE WHEN date(e.data_entrega) <= date(p.data_prevista)
              AND agg.qtd_entregue >= agg.qtd_pedida THEN 1 ELSE 0 END) / COUNT(*), 2) AS otif_pct
FROM pedidos p
JOIN entregas e ON e.pedido_id = p.pedido_id
JOIN (
    SELECT pedido_id, SUM(quantidade_pedida) AS qtd_pedida,
           SUM(quantidade_entregue) AS qtd_entregue
    FROM itens_pedido GROUP BY pedido_id
) agg ON agg.pedido_id = p.pedido_id
WHERE p.status = 'entregue' AND e.data_entrega IS NOT NULL;

-- 2) OTIF mensal
SELECT
    strftime('%Y-%m', e.data_entrega) AS mes,
    COUNT(*) AS pedidos,
    ROUND(100.0 * AVG(CASE WHEN date(e.data_entrega) <= date(p.data_prevista)
              AND agg.qtd_entregue >= agg.qtd_pedida THEN 1.0 ELSE 0 END), 2) AS otif_pct,
    ROUND(AVG(julianday(e.data_entrega) - julianday(p.data_prevista)), 2) AS atraso_medio_dias
FROM pedidos p
JOIN entregas e ON e.pedido_id = p.pedido_id
JOIN (
    SELECT pedido_id, SUM(quantidade_pedida) AS qtd_pedida,
           SUM(quantidade_entregue) AS qtd_entregue
    FROM itens_pedido GROUP BY pedido_id
) agg ON agg.pedido_id = p.pedido_id
WHERE p.status = 'entregue' AND e.data_entrega IS NOT NULL
GROUP BY mes ORDER BY mes;

-- 3) Custo por rota (por entrega, por km e % sobre vendas)
SELECT
    r.codigo, r.descricao,
    COUNT(e.entrega_id) AS entregas,
    ROUND(SUM(e.custo_frete), 2) AS custo_frete_total,
    ROUND(AVG(e.custo_frete), 2) AS custo_medio_entrega,
    ROUND(SUM(e.custo_frete) / NULLIF(SUM(e.km_percorrido), 0), 2) AS custo_por_km_real,
    ROUND(100.0 * SUM(e.custo_frete) / NULLIF(SUM(v.valor_pedido), 0), 2) AS frete_sobre_vendas_pct
FROM rotas r
JOIN entregas e ON e.rota_id = r.rota_id AND e.data_entrega IS NOT NULL
JOIN vw_pedidos_resumo v ON v.pedido_id = e.pedido_id
GROUP BY r.rota_id, r.codigo, r.descricao
ORDER BY custo_frete_total DESC;

-- 4) Giro de estoque (últimos 90 dias da maior data de movimento) e cobertura
WITH referencia AS (SELECT MAX(data_movimento) AS data_ref FROM estoque_movimentos),
saidas AS (
    SELECT m.produto_id, SUM(m.quantidade) AS qtd_saida_90d
    FROM estoque_movimentos m, referencia r
    WHERE m.tipo = 'saida'
      AND date(m.data_movimento) > date(r.data_ref, '-90 days')
    GROUP BY m.produto_id
)
SELECT
    s.sku, s.nome, s.saldo_atual, s.estoque_minimo, s.abaixo_minimo,
    COALESCE(sa.qtd_saida_90d, 0) AS saida_90d,
    ROUND(1.0 * COALESCE(sa.qtd_saida_90d, 0) / NULLIF(s.saldo_atual, 0), 2) AS giro_90d,
    ROUND(s.saldo_atual / NULLIF(COALESCE(sa.qtd_saida_90d, 0) / 90.0, 0), 1) AS cobertura_dias
FROM vw_estoque_saldo s
LEFT JOIN saidas sa ON sa.produto_id = s.produto_id
ORDER BY giro_90d DESC;

-- 5) Ranking de clientes por faturamento e margem bruta estimada
SELECT
    c.nome AS cliente, c.cidade,
    COUNT(DISTINCT p.pedido_id) AS pedidos,
    ROUND(SUM(ip.quantidade_entregue * ip.preco_unitario), 2) AS faturamento_entregue,
    ROUND(SUM(ip.quantidade_entregue * (ip.preco_unitario - pr.custo_unitario)), 2) AS margem_bruta,
    ROUND(100.0 * SUM(ip.quantidade_entregue * (ip.preco_unitario - pr.custo_unitario))
          / NULLIF(SUM(ip.quantidade_entregue * ip.preco_unitario), 0), 2) AS margem_pct,
    RANK() OVER (ORDER BY SUM(ip.quantidade_entregue * ip.preco_unitario) DESC) AS ranking
FROM clientes c
JOIN pedidos p ON p.cliente_id = c.cliente_id AND p.status = 'entregue'
JOIN itens_pedido ip ON ip.pedido_id = p.pedido_id
JOIN produtos pr ON pr.produto_id = ip.produto_id
GROUP BY c.cliente_id, c.nome, c.cidade
ORDER BY faturamento_entregue DESC;

-- 6) Ranking de produtos (curva por faturamento acumulado)
WITH vendas AS (
    SELECT pr.sku, pr.nome, pr.categoria,
           SUM(ip.quantidade_entregue) AS qtd_entregue,
           SUM(ip.quantidade_entregue * ip.preco_unitario) AS faturamento
    FROM itens_pedido ip
    JOIN pedidos p ON p.pedido_id = ip.pedido_id AND p.status = 'entregue'
    JOIN produtos pr ON pr.produto_id = ip.produto_id
    GROUP BY pr.produto_id, pr.sku, pr.nome, pr.categoria
)
SELECT *,
       ROUND(100.0 * faturamento / SUM(faturamento) OVER (), 2) AS participacao_pct,
       ROUND(100.0 * SUM(faturamento) OVER (ORDER BY faturamento DESC
             ROWS UNBOUNDED PRECEDING) / SUM(faturamento) OVER (), 2) AS acumulado_pct,
       RANK() OVER (ORDER BY faturamento DESC) AS ranking
FROM vendas ORDER BY faturamento DESC;

-- 7) Atrasos e entregas parciais (detalhe acionável)
SELECT
    p.pedido_id, c.nome AS cliente, p.data_prevista, e.data_entrega,
    CAST(julianday(e.data_entrega) - julianday(p.data_prevista) AS INTEGER) AS dias_atraso,
    agg.qtd_pedida, agg.qtd_entregue,
    ROUND(100.0 * agg.qtd_entregue / NULLIF(agg.qtd_pedida, 0), 1) AS atendimento_pct,
    e.ocorrencia
FROM pedidos p
JOIN clientes c ON c.cliente_id = p.cliente_id
JOIN entregas e ON e.pedido_id = p.pedido_id
JOIN (
    SELECT pedido_id, SUM(quantidade_pedida) AS qtd_pedida,
           SUM(quantidade_entregue) AS qtd_entregue
    FROM itens_pedido GROUP BY pedido_id
) agg ON agg.pedido_id = p.pedido_id
WHERE e.data_entrega IS NOT NULL
  AND (date(e.data_entrega) > date(p.data_prevista) OR agg.qtd_entregue < agg.qtd_pedida)
ORDER BY dias_atraso DESC, atendimento_pct ASC;

-- 8) Pedidos abertos/expedidos vencendo ou vencidos (fila operacional)
SELECT pedido_id, cliente, data_pedido, data_prevista, status, valor_pedido, rota
FROM vw_pedidos_resumo
WHERE status IN ('aberto','separacao','expedido')
ORDER BY data_prevista;

-- 9) Produtos abaixo do estoque mínimo
SELECT sku, nome, categoria, saldo_atual, estoque_minimo,
       estoque_minimo - saldo_atual AS qtd_repor_minima
FROM vw_estoque_saldo
WHERE abaixo_minimo = 1
ORDER BY qtd_repor_minima DESC;
