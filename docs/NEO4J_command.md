# Chọn sản phẩm # 
```
CYPHER 5
MATCH (p:Product)
WHERE p.deleted = false AND p.visible = true
RETURN p.namespace AS namespace,
       p.key AS product_key,
       p.product_id AS product_id,
       p.title AS title
ORDER BY namespace, product_id
LIMIT 20;

:param ns => "contract-trial-2fbdcebe:g1";
:param pkey => 'contract-trial-2fbdcebe:g1:product:100004';

CYPHER 5
RETURN $ns AS namespace, $pkey AS product_key;

CYPHER 5
MATCH (p:Product {key: $pkey})
RETURN p.product_id AS product_id,
       p.title AS title,
       p.namespace AS namespace;

CYPHER 5
MATCH (p:Product {key: $pkey})
OPTIONAL MATCH (u:User)-[s:SELLS]->(p)
OPTIONAL MATCH (p)-[cRel:IN_CATEGORY]->(c:Category)
OPTIONAL MATCH (p)-[h:HAS_IMAGE]->(i:Image)
RETURN p, u, s, c, cRel, i, h;

```


# Tìm ảnh #

```
SHOW INDEXES
YIELD name, type, state, labelsOrTypes, properties
WHERE name IN ['bucket_product_key', 'image_metadata_text']
RETURN name, type, state, labelsOrTypes, properties;

CYPHER 5
PROFILE
MATCH (p:Product {key: $pkey})
RETURN p.product_id, p.title;

CYPHER 5
MATCH (p:Product {namespace: $ns})-[:HAS_IMAGE]->(i:Image)
WHERE p.deleted = false
  AND p.visible = true
  AND i.deleted = false
RETURN p.product_id AS product_id,
       p.title AS title,
       i.image_id AS image_id,
       i.caption AS caption,
       i.description AS description,
       i.search_text_folded AS van_ban_bo_dau
LIMIT 10;

:param token => 'tu lieu so 12';

CYPHER 5
CALL db.index.fulltext.queryNodes('image_metadata_text', $token)
YIELD node AS i, score
MATCH (p:Product)-[:HAS_IMAGE]->(i)
WHERE i.namespace = $ns
  AND i.deleted = false
  AND p.deleted = false
  AND p.visible = true
RETURN p.product_id AS product_id,
       p.title AS title,
       i.image_id AS image_id,
       i.caption AS caption,
       i.description AS description,
       score
ORDER BY score DESC, image_id ASC
LIMIT 20;
```

# Tìm các node #
```
SHOW INDEXES
YIELD name, type, state, labelsOrTypes, properties
WHERE name IN ['bucket_product_key', 'image_metadata_text']
RETURN name, type, state, labelsOrTypes, properties;

CYPHER 5
PROFILE
MATCH (p:Product {key: $pkey})
RETURN p.product_id, p.title;

CYPHER 5
MATCH (p:Product {namespace: $ns})-[:HAS_IMAGE]->(i:Image)
WHERE p.deleted = false
  AND p.visible = true
  AND i.deleted = false
RETURN p.product_id AS product_id,
       p.title AS title,
       i.image_id AS image_id,
       i.caption AS caption,
       i.description AS description,
       i.search_text_folded AS van_ban_bo_dau
LIMIT 10;

:param token => 'tu lieu so 12';

CYPHER 5
CALL db.index.fulltext.queryNodes('image_metadata_text', $token)
YIELD node AS i, score
MATCH (p:Product)-[:HAS_IMAGE]->(i)
WHERE i.namespace = $ns
  AND i.deleted = false
  AND p.deleted = false
  AND p.visible = true
RETURN p.product_id AS product_id,
       p.title AS title,
       i.image_id AS image_id,
       i.caption AS caption,
       i.description AS description,
       score
ORDER BY score DESC, image_id ASC
LIMIT 20;
```
