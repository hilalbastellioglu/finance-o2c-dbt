select count(*) as order_count, min(created_at) as first_order, max(created_at) as last_order
from `bigquery-public-data.thelook_ecommerce.orders`