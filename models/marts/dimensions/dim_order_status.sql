-- Tradução do mapeamento de dbo.ufnGetSalesOrderStatusText no AdventureWorks da Microsoft.
select
    {{ surrogate_key('order_status_id') }} as sk_order_status,
    order_status_id,
    order_status_name
from
    values
    (1, 'Em processamento'),
    (2, 'Aprovado'),
    (3, 'Aguardando reposição'),
    (4, 'Rejeitado'),
    (5, 'Enviado'),
    (6, 'Cancelado')
        as status (order_status_id, order_status_name)
