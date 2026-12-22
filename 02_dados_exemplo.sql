-- Dados 100% fictícios para demonstração/testes. Não representam clientes reais.
PRAGMA foreign_keys = ON;

INSERT INTO clientes (cliente_id, nome, segmento, cidade, uf) VALUES
(1,'Mercado Alfa','varejo','São Bernardo do Campo','SP'),
(2,'Distribuidora Beta','atacado','Santo André','SP'),
(3,'Autopeças Gama','autopeças','Diadema','SP'),
(4,'Construtora Delta','construção','Mauá','SP'),
(5,'Farmácia Épsilon','saúde','São Caetano do Sul','SP');

INSERT INTO produtos (produto_id, sku, nome, categoria, preco_venda, custo_unitario, estoque_minimo) VALUES
(1,'SKU-001','Caixa organizadora 20L','embalagens',39.90,22.00,40),
(2,'SKU-002','Filme stretch 500mm','embalagens',54.90,31.50,30),
(3,'SKU-003','Luva nitrílica cx 100','EPI',42.00,24.80,50),
(4,'SKU-004','Óleo lubrificante 1L','automotivo',36.50,21.00,60),
(5,'SKU-005','Parafuso sextavado kit','ferragens',18.90,9.40,100),
(6,'SKU-006','Tinta acrílica 3,6L','construção',119.90,74.00,20);

INSERT INTO rotas (rota_id, codigo, descricao, cidade_origem, cidade_destino, distancia_km, custo_fixo, custo_por_km) VALUES
(1,'R-ABC-01','CD SBC → São Bernardo/Santo André','São Bernardo do Campo','Santo André',18,85,2.40),
(2,'R-ABC-02','CD SBC → Diadema/São Caetano','São Bernardo do Campo','Diadema',14,75,2.30),
(3,'R-ABC-03','CD SBC → Mauá/Ribeirão Pires','São Bernardo do Campo','Mauá',27,110,2.55);

INSERT INTO pedidos (pedido_id, cliente_id, data_pedido, data_prevista, status, canal, desconto_total) VALUES
(1001,1,'2026-11-03','2026-11-05','entregue','direto',0),
(1002,2,'2026-11-04','2026-11-06','entregue','representante',120),
(1003,3,'2026-11-10','2026-11-12','entregue','direto',0),
(1004,4,'2026-11-17','2026-11-19','entregue','direto',200),
(1005,5,'2026-11-24','2026-11-26','entregue','e-commerce',0),
(1006,1,'2026-12-01','2026-12-03','entregue','direto',50),
(1007,2,'2026-12-05','2026-12-08','entregue','representante',0),
(1008,3,'2026-12-10','2026-12-12','entregue','direto',0),
(1009,4,'2026-12-15','2026-12-17','expedido','direto',0),
(1010,5,'2026-12-18','2026-12-21','aberto','e-commerce',0);

INSERT INTO itens_pedido (pedido_id, produto_id, quantidade_pedida, quantidade_entregue, preco_unitario) VALUES
(1001,1,40,40,39.90),(1001,2,20,20,54.90),
(1002,2,80,80,52.00),(1002,3,60,60,40.00),
(1003,4,90,72,36.50),(1003,5,200,200,18.90),       -- entrega parcial
(1004,6,35,35,115.00),(1004,5,150,150,18.00),
(1005,3,120,120,42.00),
(1006,1,55,55,39.90),(1006,2,30,30,54.90),
(1007,2,70,70,52.00),(1007,1,45,45,38.50),          -- entregue com atraso
(1008,4,110,110,36.50),(1008,5,180,180,18.90),
(1009,6,28,0,119.90),
(1010,3,90,0,42.00);

INSERT INTO entregas (entrega_id, pedido_id, rota_id, data_saida, data_entrega, custo_frete, km_percorrido, ocorrencia) VALUES
(1,1001,1,'2026-11-05','2026-11-05',128.20,19.5,NULL),
(2,1002,1,'2026-11-06','2026-11-06',142.00,21.0,NULL),
(3,1003,2,'2026-11-12','2026-11-12',107.20,15.8,'Falta parcial de óleo lubrificante'),
(4,1004,3,'2026-11-19','2026-11-19',178.85,29.4,NULL),
(5,1005,2,'2026-11-25','2026-11-25',103.00,14.2,NULL),
(6,1006,1,'2026-12-03','2026-12-03',131.00,20.1,NULL),
(7,1007,1,'2026-12-09','2026-12-10',139.50,22.7,'Atraso de separação'),
(8,1008,2,'2026-12-12','2026-12-12',109.40,16.0,NULL),
(9,1009,3,'2026-12-17',NULL,175.00,NULL,NULL);

-- Entradas iniciais + saídas aproximadas das vendas entregues.
INSERT INTO estoque_movimentos (produto_id, data_movimento, tipo, quantidade, custo_unitario, referencia) VALUES
(1,'2026-11-01','entrada',260,22.00,'NF-9001'),
(2,'2026-11-01','entrada',320,31.50,'NF-9002'),
(3,'2026-11-01','entrada',420,24.80,'NF-9003'),
(4,'2026-11-01','entrada',300,21.00,'NF-9004'),
(5,'2026-11-01','entrada',900,9.40,'NF-9005'),
(6,'2026-11-01','entrada',110,74.00,'NF-9006'),
(1,'2026-12-10','saida',140,22.00,'vendas nov/dez'),
(2,'2026-12-10','saida',200,31.50,'vendas nov/dez'),
(3,'2026-12-10','saida',180,24.80,'vendas nov/dez'),
(4,'2026-12-12','saida',182,21.00,'vendas nov/dez'),
(5,'2026-12-12','saida',530,9.40,'vendas nov/dez'),
(6,'2026-11-19','saida',35,74.00,'pedido 1004'),
(6,'2026-12-16','ajuste_negativo',8,74.00,'avaria inventário');
