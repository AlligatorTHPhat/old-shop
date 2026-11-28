-- Additive extension: worker health and reference visibility propagation.
CREATE TABLE bucket_worker_state (
 name text PRIMARY KEY, updated_at timestamptz NOT NULL DEFAULT now(), details jsonb NOT NULL DEFAULT '{}'
);
CREATE TRIGGER bucket_category_event AFTER UPDATE ON category
 FOR EACH ROW EXECUTE FUNCTION core_graph_event('category','category_id');
CREATE TRIGGER bucket_user_event AFTER UPDATE ON user_core
 FOR EACH ROW EXECUTE FUNCTION core_graph_event('user','user_id');
CREATE INDEX catalogue_directory_seller ON catalogue_directory(seller_id,product_id);
CREATE INDEX app_event_entity_boundary ON app_event(entity,entity_id,event_id);
