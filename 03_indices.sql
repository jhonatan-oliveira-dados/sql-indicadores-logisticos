-- Índices para filtros/junções mais comuns. Rode após criar o schema.
-- Em bases grandes, crie índices fora do horário de pico e meça com EXPLAIN QUERY PLAN.

CREATE INDEX IF NOT EXISTS idx_pedidos_cliente_data
    ON pedidos(cliente_id, data_pedido);
CREATE INDEX IF NOT EXISTS idx_pedidos_status_prevista
    ON pedidos(status, data_prevista);
CREATE INDEX IF NOT EXISTS idx_itens_produto_pedido
    ON itens_pedido(produto_id, pedido_id);
CREATE INDEX IF NOT EXISTS idx_entregas_rota_data
    ON entregas(rota_id, data_entrega);
CREATE INDEX IF NOT EXISTS idx_entregas_data_entrega
    ON entregas(data_entrega);
CREATE INDEX IF NOT EXISTS idx_estoque_produto_data_tipo
    ON estoque_movimentos(produto_id, data_movimento, tipo);
CREATE INDEX IF NOT EXISTS idx_clientes_cidade
    ON clientes(cidade, uf);
CREATE INDEX IF NOT EXISTS idx_produtos_categoria
    ON produtos(categoria, ativo);

ANALYZE;
