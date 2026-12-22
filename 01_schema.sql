-- Kit SQL/Banco de Dados — vendas, estoque e entregas
-- Compatível com SQLite 3.35+ (testado) e facilmente adaptável para PostgreSQL/MySQL.
-- Convenções: datas em ISO (YYYY-MM-DD), valores monetários em NUMERIC, IDs inteiros.

PRAGMA foreign_keys = ON;

CREATE TABLE IF NOT EXISTS clientes (
    cliente_id      INTEGER PRIMARY KEY,
    nome            TEXT NOT NULL,
    segmento        TEXT,
    cidade          TEXT NOT NULL,
    uf              TEXT NOT NULL CHECK (length(uf) = 2),
    ativo           INTEGER NOT NULL DEFAULT 1 CHECK (ativo IN (0, 1)),
    criado_em       TEXT NOT NULL DEFAULT (date('now'))
);

CREATE TABLE IF NOT EXISTS produtos (
    produto_id      INTEGER PRIMARY KEY,
    sku             TEXT NOT NULL UNIQUE,
    nome            TEXT NOT NULL,
    categoria       TEXT NOT NULL,
    unidade         TEXT NOT NULL DEFAULT 'UN',
    preco_venda     NUMERIC NOT NULL CHECK (preco_venda >= 0),
    custo_unitario  NUMERIC NOT NULL CHECK (custo_unitario >= 0),
    estoque_minimo  NUMERIC NOT NULL DEFAULT 0 CHECK (estoque_minimo >= 0),
    ativo           INTEGER NOT NULL DEFAULT 1 CHECK (ativo IN (0, 1))
);

CREATE TABLE IF NOT EXISTS rotas (
    rota_id         INTEGER PRIMARY KEY,
    codigo          TEXT NOT NULL UNIQUE,
    descricao       TEXT NOT NULL,
    cidade_origem   TEXT NOT NULL,
    cidade_destino  TEXT NOT NULL,
    distancia_km    NUMERIC NOT NULL CHECK (distancia_km > 0),
    custo_fixo      NUMERIC NOT NULL DEFAULT 0 CHECK (custo_fixo >= 0),
    custo_por_km    NUMERIC NOT NULL DEFAULT 0 CHECK (custo_por_km >= 0)
);

CREATE TABLE IF NOT EXISTS pedidos (
    pedido_id       INTEGER PRIMARY KEY,
    cliente_id      INTEGER NOT NULL REFERENCES clientes(cliente_id),
    data_pedido     TEXT NOT NULL,
    data_prevista   TEXT NOT NULL,
    status          TEXT NOT NULL CHECK (status IN ('aberto','separacao','expedido','entregue','cancelado')),
    canal           TEXT NOT NULL DEFAULT 'direto',
    desconto_total  NUMERIC NOT NULL DEFAULT 0 CHECK (desconto_total >= 0),
    CHECK (date(data_prevista) >= date(data_pedido))
);

CREATE TABLE IF NOT EXISTS itens_pedido (
    pedido_id           INTEGER NOT NULL REFERENCES pedidos(pedido_id) ON DELETE CASCADE,
    produto_id          INTEGER NOT NULL REFERENCES produtos(produto_id),
    quantidade_pedida   NUMERIC NOT NULL CHECK (quantidade_pedida > 0),
    quantidade_entregue NUMERIC NOT NULL DEFAULT 0 CHECK (quantidade_entregue >= 0),
    preco_unitario      NUMERIC NOT NULL CHECK (preco_unitario >= 0),
    PRIMARY KEY (pedido_id, produto_id)
);

CREATE TABLE IF NOT EXISTS entregas (
    entrega_id      INTEGER PRIMARY KEY,
    pedido_id       INTEGER NOT NULL UNIQUE REFERENCES pedidos(pedido_id),
    rota_id         INTEGER NOT NULL REFERENCES rotas(rota_id),
    data_saida      TEXT,
    data_entrega    TEXT,
    custo_frete     NUMERIC NOT NULL DEFAULT 0 CHECK (custo_frete >= 0),
    km_percorrido   NUMERIC CHECK (km_percorrido IS NULL OR km_percorrido >= 0),
    ocorrencia      TEXT,
    CHECK (data_entrega IS NULL OR data_saida IS NULL OR date(data_entrega) >= date(data_saida))
);

CREATE TABLE IF NOT EXISTS estoque_movimentos (
    movimento_id    INTEGER PRIMARY KEY,
    produto_id      INTEGER NOT NULL REFERENCES produtos(produto_id),
    data_movimento  TEXT NOT NULL,
    tipo            TEXT NOT NULL CHECK (tipo IN ('entrada','saida','ajuste_positivo','ajuste_negativo')),
    quantidade      NUMERIC NOT NULL CHECK (quantidade > 0),
    custo_unitario  NUMERIC CHECK (custo_unitario IS NULL OR custo_unitario >= 0),
    referencia      TEXT,
    observacao      TEXT
);

-- Saldo atual derivado dos movimentos (evita divergência com um campo manual).
CREATE VIEW IF NOT EXISTS vw_estoque_saldo AS
SELECT
    p.produto_id,
    p.sku,
    p.nome,
    p.categoria,
    COALESCE(SUM(CASE
        WHEN m.tipo IN ('entrada','ajuste_positivo') THEN m.quantidade
        WHEN m.tipo IN ('saida','ajuste_negativo') THEN -m.quantidade
        ELSE 0 END), 0) AS saldo_atual,
    p.estoque_minimo,
    CASE WHEN COALESCE(SUM(CASE
        WHEN m.tipo IN ('entrada','ajuste_positivo') THEN m.quantidade
        WHEN m.tipo IN ('saida','ajuste_negativo') THEN -m.quantidade
        ELSE 0 END), 0) < p.estoque_minimo THEN 1 ELSE 0 END AS abaixo_minimo
FROM produtos p
LEFT JOIN estoque_movimentos m ON m.produto_id = p.produto_id
GROUP BY p.produto_id, p.sku, p.nome, p.categoria, p.estoque_minimo;

CREATE VIEW IF NOT EXISTS vw_pedidos_resumo AS
SELECT
    pe.pedido_id,
    pe.cliente_id,
    c.nome AS cliente,
    pe.data_pedido,
    pe.data_prevista,
    pe.status,
    COALESCE(SUM(ip.quantidade_pedida * ip.preco_unitario), 0) - pe.desconto_total AS valor_pedido,
    COALESCE(SUM(ip.quantidade_pedida), 0) AS qtd_pedida,
    COALESCE(SUM(ip.quantidade_entregue), 0) AS qtd_entregue,
    e.data_entrega,
    e.custo_frete,
    r.codigo AS rota
FROM pedidos pe
JOIN clientes c ON c.cliente_id = pe.cliente_id
LEFT JOIN itens_pedido ip ON ip.pedido_id = pe.pedido_id
LEFT JOIN entregas e ON e.pedido_id = pe.pedido_id
LEFT JOIN rotas r ON r.rota_id = e.rota_id
GROUP BY pe.pedido_id, pe.cliente_id, c.nome, pe.data_pedido, pe.data_prevista,
         pe.status, pe.desconto_total, e.data_entrega, e.custo_frete, r.codigo;
