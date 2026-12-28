# Deploy and Host QuestDB on Railway

[![Deploy on Railway](https://railway.com/button.svg)](https://railway.com/deploy/questdb-database?referralCode=sLjDXb&utm_medium=integration&utm_source=button&utm_campaign=questdb-database)

[QuestDB](https://github.com/questdb/questdb) is an open-source time-series database for measurements, events and market data. Write rows over HTTPS, then use SQL to group them into time intervals or find the last value for each device or instrument.

## About Hosting QuestDB

The template runs QuestDB Open Source 10.4.0 as one service. It keeps tables and the write-ahead log on a volume at `/var/lib/questdb`. It generates separate passwords for HTTP and PostgreSQL clients, sizes the Java heap and query buffers to the service, and shows a notice on the domain if a password is missing or the volume is unavailable.

Only the web console and HTTP API have a public address. The console assets and display settings load without a password. Queries, exports and writes require sign-in. PostgreSQL clients connect inside the project, and the unauthenticated line protocol listener on port 9009 is disabled.

## Common Use Cases

- Record sensor readings and report hourly averages per device.
- Store trades and join each trade to the most recent quote.
- Find the latest event for each service in an application.

## Dependencies for QuestDB Hosting

- A persistent volume, included in the template
- At least 0.5 GB of memory for small datasets. Use more for large joins, imports or many writers.

### Deployment Dependencies

- [QuestDB source](https://github.com/questdb/questdb)
- [QuestDB documentation](https://questdb.com/docs/)
- [Template source](https://github.com/two-workspaces/questdb-database)

### Implementation Details

**Sign in.** Open the QuestDB service domain. Use `QDB_HTTP_USER` and `QDB_HTTP_PASSWORD` from its Variables tab. In the console, run `SELECT 42` to check the connection. Anyone with these credentials can change or drop tables. Keep them out of client-side code.

**Write a measurement.** Set `QUESTDB_URL` to the HTTPS domain without a trailing slash and set the two HTTP variables in your client environment. This example uses the current time on the server.

```bash
curl --fail --user "$QDB_HTTP_USER:$QDB_HTTP_PASSWORD" \
  --data-binary 'weather,region=eu temperature=21i' \
  "$QUESTDB_URL/write?precision=n"
```

A successful write returns HTTP 204. The database applies committed rows in the background. After a moment, run this query in the console.

```sql
SELECT region, avg(temperature)
FROM weather
SAMPLE BY 1h;
```

**Connect another service.** In an app in the same Railway project, set `DATABASE_URL` to `${{QuestDB.QDB_PRIVATE_PG_URL}}` for the PostgreSQL wire protocol on port 8812. That URL includes the generated `QDB_PG_USER` and `QDB_PG_PASSWORD`. Use a PostgreSQL client that supports QuestDB's SQL dialect. For HTTP, use `${{QuestDB.QDB_PRIVATE_HTTP_URL}}` with the HTTP credentials. The domain targets port 9000. Leave `PORT` at 9003 for the private health check on `/status`.

**Change a password.** Use 16 to 200 characters without spaces. A randomly generated alphanumeric value works in both URLs and connection strings. Update the service variable, redeploy and reconnect clients with the new value. The upstream PostgreSQL password `quest` is refused.

**Durability and backups.** Use WAL tables. The template sets `QDB_CAIRO_COMMIT_MODE=adaptive` and `QDB_CAIRO_ADAPTIVE_COMMIT_GROUP_WINDOW=0`. QuestDB flushes the sequencer log before acknowledging each commit. Batching rows helps with the extra write latency. Non-WAL tables have weaker protection. Read the [commit mode guide](https://questdb.com/docs/concepts/durability/) and schedule [Railway volume backups](https://docs.railway.com/volumes/backups). Watch free space and set a retention period for data you no longer need. If the disk fills, increase the volume and redeploy. Check `SELECT * FROM wal_tables() WHERE suspended` for tables needing attention.

**Memory and cost.** Tests with a small dataset used about 0.23 to 0.32 GB, roughly $2.30 to $3.20 per month for RAM alone at [Railway's usage rates](https://docs.railway.com/pricing). Allow for CPU time, disk space and outbound traffic too. Large sorts and joins can hit the query memory limit on a 0.5 GB service. Try a shorter time range or raise the service limit and redeploy.

## Why Deploy QuestDB on Railway?

A service in the same project can read the database privately while devices send measurements to its HTTPS address. The volume stays attached across redeploys.

Two Workspaces maintains this independent community template. QuestDB Technology Inc. does not sponsor or endorse it. The wrapper uses the MIT licence. QuestDB Open Source uses the Apache License 2.0.
