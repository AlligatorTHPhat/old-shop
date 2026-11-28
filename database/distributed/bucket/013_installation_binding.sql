-- Bind each owner to one core installation, not just a reusable dataset name.
ALTER TABLE bucket_installation ADD COLUMN core_instance_id uuid;
