// Every test collection here shares the same real PostgreSQL `gaming_center_test` database
// (there is no per-collection DbInitializer-seeded isolation), so collections must run
// sequentially — otherwise concurrent `DbInitializer.SeedAsync` calls from different
// `WebApplicationFactory` instances race on role/permission inserts.
[assembly: CollectionBehavior(DisableTestParallelization = true)]
