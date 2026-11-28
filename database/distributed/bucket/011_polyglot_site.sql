CREATE INDEX app_event_entity_boundary ON app_event(entity,entity_id,event_id);
CREATE INDEX product_bucket_date ON product(bucket_id,created_at DESC,product_id) WHERE NOT is_deleted;
CREATE VIEW v_bucket_product AS
 SELECT p.product_id,p.seller_id,p.category_id,p.title,p.price,p.quantity,p.status,p.is_deleted,
 p.bucket_id,p.catalogue_revision,p.created_at,p.updated_at,
 i.site_id,l.ownership_epoch
 FROM product p JOIN bucket_lease l USING(bucket_id) CROSS JOIN bucket_installation i
 WHERE l.state='active';
REVOKE ALL ON v_bucket_product FROM PUBLIC;
