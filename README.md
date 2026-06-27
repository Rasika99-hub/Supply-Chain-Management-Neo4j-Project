# Tata Steel — Supply Chain Management with Neo4j

A graph-database project modeling Tata Steel's supply chain — from raw-material suppliers all the way to manufacturing plants — and answering real operational questions using Cypher.

**Author:** Rasika Jaiswal (Roll: 23051694`)
**Type:** Collaborative internship project
**Stack:** Neo4j Aura · Cypher · Graph Data Modeling

---

## Why a graph database?

A supply chain is a network, not a table. Material flows **Supplier → Port → Warehouse → Plant**, with shipments, logistics providers, railway routes, and contracts attached along the way. Questions like *"if this port shuts down, which suppliers and how much volume are at risk?"* require following connections across many hops — exactly what a graph database does well and a spreadsheet does badly.

This project loads the supply chain into Neo4j (~46K relationships) and uses Cypher to answer four business use cases.

---

## Graph data model

**Nodes (labels):** `Supplier`, `Port`, `Warehouse`, `Plant`, `Shipment`, `LogisticProvider`, `Contract`, `RailwayNode`, `SupplierPerformance`

**Key relationships:**

| Relationship | Direction | Meaning |
|---|---|---|
| `USES_PORT` | Supplier → Port | Supplier ships through this port |
| `CONNECTED_TO_WAREHOUSE` | Port → Warehouse | Port feeds this warehouse |
| `TO_WAREHOUSE` | Shipment → Warehouse | Shipment destined for warehouse |
| `PROVIDED_BY` | Shipment → LogisticProvider | Who carries the shipment |
| `FROM_SUPPLIER` | Shipment → Supplier | Shipment originates from supplier |
| `HAS_CONTRACT` | Supplier → Contract | Supplier's contract |
| `SUPPLIES_PLANT` | Warehouse → Plant | Warehouse supplies plant |
| `CONNECTS` | RailwayNode → RailwayNode | Railway link |

> Run `CALL db.schema.visualization()` in Neo4j to see the full model as a diagram.

---

## Use cases

**1. Logistics Route Optimization** — Trace end-to-end routes (Supplier → Port → Warehouse), rank ports by vessel wait time, find railway bottlenecks, and run port-disruption impact analysis.

**2. Supplier Performance Scoring** — Rank suppliers by reliability, flag high-risk suppliers (score < 0.85), and map supplier contracts.

**3. Predictive Inventory Management** — Report warehouse stock levels and auto-generate `CRITICAL / WARNING / NORMAL` alerts using a `CASE` expression.

**4. Cost Saving Analysis** — Rank logistics providers by cost per metric ton, summarize shipment cost by status, and surface delayed shipments that leak money.

Each use case has **table queries** (return columns) and **graph queries** (return paths so the visualization draws edges).

---

## How to run

1. Open your Neo4j instance (Aura or Desktop).
2. Run **Step 0** in [`queries.cypher`](./queries.cypher) to confirm the schema loaded.
3. Run **Step 0b** to confirm property names on each node (see note below).
4. Run any use-case query.

---

## A note on debugging (the real lesson)

The first version of these queries failed against the live database with Neo4j warnings `01N50` (label doesn't exist), `01N51` (relationship type doesn't exist), and `01N52` (property doesn't exist) — because the names in the query didn't match the names in the database.

Examples that were corrected:

| Wrong (in draft) | Correct (in DB) |
|---|---|
| `HAS_WAREHOUSE` | `CONNECTED_TO_WAREHOUSE` |
| `DESTINED_FOR_WAREHOUSE` | `TO_WAREHOUSE` |
| `HANDLED_BY` | `PROVIDED_BY` |
| `CONNECTS_TO` | `CONNECTS` |
| `LogisticsProvider` | `LogisticProvider` |
| `quantityMt` | `quantityMetricTon` |
| `avgDelayHour` | `averageDelayHour` |

The fix wasn't guessing harder — it was reading the actual schema first with `CALL db.labels()`, `keys(n)`, and `CALL db.schema.visualization()`, then writing queries against what's really there. **Step 0b in the script does this verification up front.** A few property names (marked `// verify` in the file) follow the database's long-camelCase pattern but should be confirmed against `keys()` before you trust the output.

---

## Files

- [`queries.cypher`](./queries.cypher) — all queries, corrected, grouped by use case, with comments.
- `README.md` — this file.

## Acknowledgement

Completed as part of an internship, in collaboration with a teammate.
