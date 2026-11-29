-- Run in pgAdmin Query Tool on BOTH Site A and Site B; all statements are read-only.
SELECT current_database(),inet_server_addr(),inet_server_port(),current_user;
SELECT instance_id,kind,site_id,dataset_id,contract_digest,core_instance_id FROM bucket_installation;
SELECT state,count(*) FROM bucket_lease GROUP BY state ORDER BY state;

-- Includes retained shadows. Do not sum physical row counts to get live inventory.
SELECT bucket_id,count(*) AS physical_products,sum(quantity) AS physical_quantity
FROM product GROUP BY bucket_id ORDER BY bucket_id;

-- Active owner rows only. Compare with core directory, FDW, and the same deletion filter.
SELECT p.bucket_id,l.ownership_epoch,count(*) AS owner_products,
       count(*) FILTER(WHERE NOT p.is_deleted) AS not_deleted_products
FROM product p JOIN bucket_lease l USING(bucket_id)
WHERE l.state='active' GROUP BY p.bucket_id,l.ownership_epoch ORDER BY p.bucket_id;

SELECT p.product_id,p.seller_id,p.bucket_id,l.state,l.ownership_epoch,
       p.title,p.price,p.quantity,p.status,p.catalogue_revision
FROM product p JOIN bucket_lease l USING(bucket_id)
ORDER BY p.product_id LIMIT 30;

SELECT p.product_id,i.image_id,i.image_url,i.is_primary,i.display_order
FROM product p JOIN product_image i USING(product_id) ORDER BY p.product_id,i.image_id LIMIT 30;

SELECT reservation_id,product_id,buyer_id,quantity,state,expires_at
FROM stock_reservation ORDER BY created_at DESC LIMIT 20;

-- Inventory of real index definitions on THIS database.
SELECT tablename,indexname,indexdef FROM pg_indexes
WHERE schemaname='public' AND tablename IN ('product','product_image','app_event','app_delivery')
ORDER BY tablename,indexname;
