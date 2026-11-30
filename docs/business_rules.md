# Regras de negócio

Adotei o item do pedido como grão da fato para analisar o desempenho por produto e contar pedidos distintos em cada recorte. O período observado vai de maio de 2011 a junho de 2014. Incluí todos os status no conjunto base.

| Indicador | Cálculo no contexto de filtro |
|---|---|
| Receita bruta | Soma de `quantity × unit_price` |
| Descontos | Soma de `quantity × unit_price × unit_price_discount` |
| Receita líquida comercial | Soma da receita bruta dos itens menos os descontos dos itens |
| Número de pedidos | Contagem distinta de `sales_order_id` |
| Unidades vendidas | Soma de `quantity` |
| Ticket médio | Receita líquida comercial dividida pelos pedidos distintos |
| Taxa de desconto | Descontos divididos pela receita bruta |

Usei a receita líquida como valor total das transações comerciais. Impostos e frete ficam fora do indicador. Os cálculos usam tipos DECIMAL e o arredondamento em centavos ocorre após a agregação. No ticket médio por produto, o denominador inclui os pedidos que contêm o produto dentro do contexto aplicado. Pedidos com vários produtos podem aparecer em mais de um subtotal.

- **Localização** — usei o endereço de entrega. O rótulo `city_label` combina cidade, estado e país. A dimensão tem grão de endereço e um mesmo rótulo pode abranger vários endereços.
- **Clientes** — classifiquei como corporativo quem possui `store_id`. Usei o nome da loja para corporativos e o nome cadastral da pessoa para individuais. O fallback usa `Cliente <customer_id>`.
- **Produtos** — preservei itens do cadastro sem subcategoria ou categoria. As classificações ausentes ficam nulas.
- **Cartões** — usei o tipo de cartão e a chave cadastral. A chave sintética `-1` significa “Não informado” e representa a ausência de cartão registrado.
- **Status** — 1 Em processamento, 2 Aprovado, 3 Aguardando reposição, 4 Rejeitado, 5 Enviado e 6 Cancelado. [Função oficial de status do AdventureWorks](https://github.com/microsoft/sql-server-samples/blob/master/samples/databases/adventure-works/oltp-install-script/instawdb.sql#L5507-L5525)
- **Motivos** — preservei as associações por pedido e incluí `-1` (“Não informado”) para pedidos sem associação. A seleção de vários motivos usa a união dos pedidos associados. Os subtotais por motivo podem compartilhar pedidos. Promotion identifica pedidos associados a uma promoção, independentemente da fração de desconto de cada item.
- **Países** — a linha de Namibia tem chave nula na origem. Mantive a linha bruta e apliquei um teste com advertência. A Bronze preserva a linha. Excluí-a em `int_country_region_valid`, na Silver, onde a chave tem testes de não nulidade e unicidade com severidade de erro.

O teste financeiro de 2011 exige dados presentes, soma válida e igualdade exata com US$ 12.646.112,16 após arredondar o agregado para duas casas. A comparação anual usa valores agregados arredondados a centavos.
