// Read-only. In mongosh/Compass shell: load('/absolute/path/to/this/file')
// Uses real data; does not create/drop/hide indexes or write documents.
(() => {
  const database = db.getSiblingDB('oldshop_polyglot');
  const collection = database.getCollection('product_details');
  print('Database: ' + database.getName());
  printjson(collection.getIndexes());
  const sample = collection.findOne({deleted: false});
  if (!sample) throw new Error('No active product_details document; seed/start the correct target first');

  function planDetails(value, result = {stages: [], indexes: []}) {
    if (!value || typeof value !== 'object') return result;
    if (typeof value.stage === 'string' && !result.stages.includes(value.stage)) result.stages.push(value.stage);
    if (typeof value.indexName === 'string' && !result.indexes.includes(value.indexName)) result.indexes.push(value.indexName);
    Object.values(value).forEach(item => planDetails(item, result));
    return result;
  }

  function explain(label, filter, hint) {
    let cursor = collection.find(filter).limit(20);
    if (hint) cursor = cursor.hint(hint);
    const report = cursor.explain('executionStats');
    const planner = report.queryPlanner || {};
    const stats = report.executionStats || {};
    printjson({label, filter, hint: hint || 'optimizer',
      plan: planDetails(planner.winningPlan), nReturned: stats.nReturned,
      totalKeysExamined: stats.totalKeysExamined, totalDocsExamined: stats.totalDocsExamined,
      executionTimeMillis: stats.executionTimeMillis,
      queryShapeHash: planner.planCacheShapeHash || planner.queryHash || report.queryShapeHash || null});
  }

  print('Same filter: optimizer vs natural scan vs existing unique index');
  const identity = {product_id: sample.product_id};
  explain('ID_AUTO', identity);
  explain('ID_SCAN', identity, {$natural: 1});
  explain('ID_INDEX', identity, 'product_id_1');

  const branded = collection.findOne({deleted: false, 'attributes.brand': {$exists: true}});
  if (branded) {
    const filter = {deleted: false, category_id: branded.category_id, 'attributes.brand': branded.attributes.brand};
    explain('CATEGORY_BRAND_AUTO', filter);
    explain('CATEGORY_BRAND_SCAN', filter, {$natural: 1});
    explain('CATEGORY_BRAND_COMPOUND', filter, 'category_id_1_attributes.brand_1');
    explain('BRAND_WITHOUT_CATEGORY_AUTO', {deleted: false, 'attributes.brand': branded.attributes.brand});
  } else print('SKIP brand demo: no real attributes.brand sample');

  const dynamic = collection.findOne({deleted: false, 'attributes.color': {$exists: true}});
  if (dynamic) explain('WILDCARD_COLOR', {deleted: false, 'attributes.color': dynamic.attributes.color}, 'idx_product_attributes');
  else print('SKIP color demo: no real attributes.color sample');

  print('Cumulative index usage on this Mongo node, since its statistics were reset:');
  printjson(collection.aggregate([{$indexStats: {}}]).toArray());
  print('Keep the results as evidence. Fewer documents examined is evidence of selectivity; one explain is not a production latency benchmark.');
})();
