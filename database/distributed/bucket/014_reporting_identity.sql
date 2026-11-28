CREATE VIEW v_bucket_report_identity AS
 SELECT site_id,dataset_id,contract_digest,core_instance_id FROM bucket_installation;
CREATE VIEW v_bucket_report_lease AS
 SELECT i.site_id,l.bucket_id,l.ownership_epoch,l.state FROM bucket_lease l CROSS JOIN bucket_installation i;
REVOKE ALL ON v_bucket_report_identity,v_bucket_report_lease FROM PUBLIC;
