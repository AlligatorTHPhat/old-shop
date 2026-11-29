// Run each statement separately in Neo4j Browser; parameters below are Browser commands.
// Replace product/image IDs and namespace with real values before the focused queries.
:param ns => 'demo-v3-polyglot:g1'
:param pid => 100001
:param token => 'manualneo20261128alpha'

// 1. Find real products in the active namespace, not old restore generations.
CYPHER 5
MATCH (p:Product {namespace:$ns})
WHERE p.deleted=false
RETURN p.product_id,p.seller_id,p.bucket_id,p.visible,p.catalogue_revision,p.metadata_revision
ORDER BY p.product_id LIMIT 20;

// 2. Return graph objects for the Browser graph view.
CYPHER 5
MATCH (u:User)-[:SELLS]->(p:Product {namespace:$ns,product_id:$pid})
OPTIONAL MATCH (p)-[:IN_CATEGORY]->(c:Category)
OPTIONAL MATCH (p)-[:HAS_IMAGE]->(i:Image)
RETURN u,p,c,i;

// 3. Exact projected metadata and revision, compare with Mongo/SQL and the API.
CYPHER 5
MATCH (p:Product {namespace:$ns,product_id:$pid})-[:HAS_IMAGE]->(i:Image)
RETURN p.product_id,p.visible,p.deleted,p.metadata_revision AS product_metadata_revision,
       i.image_id,i.deleted,i.caption,i.description,i.metadata_revision,i.search_text_folded
ORDER BY i.image_id;

// 4. Same full-text procedure as the current application (explicit Cypher 5).
CYPHER 5
CALL db.index.fulltext.queryNodes('image_metadata_text',$token) YIELD node AS i,score
MATCH (p:Product)-[:HAS_IMAGE]->(i)
WHERE i.namespace=$ns AND i.deleted=false AND p.deleted=false AND p.visible=true
RETURN p.product_id,i.image_id,i.caption,score ORDER BY score DESC,i.image_id LIMIT 20;

// 5. Plan and database work for a key lookup. All WHERE clauses still matter.
CYPHER 5 PROFILE
MATCH (p:Product {key:$ns + ':product:' + toString($pid)})-[:HAS_IMAGE]->(i:Image)
WHERE i.deleted=false
RETURN p.product_id,i.image_id;

// 6. Verify constraints and full-text state/definition.
SHOW CONSTRAINTS YIELD name,type,labelsOrTypes,properties
RETURN name,type,labelsOrTypes,properties;

SHOW INDEXES YIELD name,type,state,labelsOrTypes,properties,options
RETURN name,type,state,labelsOrTypes,properties,options;

// 7. Orders/reviews are joined by generation-prefixed keys, not unscoped IDs.
CYPHER 5
MATCH path=(u:User)-[:PLACED]->(o:Order)-[:HAS_ITEM]->(:OrderItem)-[:OF_PRODUCT]->(p:Product)
WHERE p.namespace=$ns AND p.product_id=$pid AND coalesce(o.deleted,false)=false
RETURN path LIMIT 20;

CYPHER 5
MATCH path=(u:User)-[:WROTE]->(r:Review)-[:REVIEWS]->(p:Product)
WHERE p.namespace=$ns AND p.product_id=$pid AND coalesce(r.deleted,false)=false
RETURN path LIMIT 20;
