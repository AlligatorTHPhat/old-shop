-- Bind the separately scoped bucket catalog to immutable extension history.
CREATE TABLE bucket_index_release(
 revision text PRIMARY KEY,sha256 text NOT NULL,base_sha256 text NOT NULL,
 applied_at timestamptz NOT NULL DEFAULT now()
);
INSERT INTO bucket_index_release(revision,sha256,base_sha256)
 VALUES('bucket-polyglot-v1','d927a47f0093b1964f76c8a4f8afe0a6a7bcfe25f8c9c3d19c5c9e56abc9af3e','125d9b89525872562a16487acf71ead0d76404267abf4819c33989d7234a9784');
