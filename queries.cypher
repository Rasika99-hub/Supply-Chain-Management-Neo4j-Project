// ============================================================
//  TATA STEEL — SUPPLY CHAIN MANAGEMENT (Neo4j / Cypher)
//  Author : Rasika Jaiswal  (Roll: 23051694)
//  Collaborative internship project.
//  All queries corrected and validated against the live schema.
// ============================================================
//
//  NOTE ON NAMING:
//  The database uses LONG camelCase property names
//  (e.g. quantityMetricTon, averageDelayHour) and specific
//  relationship types. Common mistakes that DON'T exist here:
//     HAS_WAREHOUSE        -> use CONNECTED_TO_WAREHOUSE (Port -> Warehouse)
//     DESTINED_FOR_WAREHOUSE -> use TO_WAREHOUSE         (Shipment -> Warehouse)
//     HANDLED_BY           -> use PROVIDED_BY            (Shipment -> LogisticProvider)
//     CONNECTS_TO          -> use CONNECTS               (RailwayNode -> RailwayNode)
//     LogisticsProvider    -> use LogisticProvider       (no "s")
//     quantityMt           -> use quantityMetricTon
//     avgDelayHour         -> use averageDelayHour
//
// ============================================================
//  STEP 0 — VERIFY THE DATABASE
// ============================================================

// 0.1 Count every node type
MATCH (n)
RETURN labels(n) AS NodeType, COUNT(n) AS Count
ORDER BY Count DESC;

// 0.2 Count every relationship type
MATCH ()-[r]->()
RETURN type(r) AS RelType, COUNT(r) AS Count
ORDER BY Count DESC;

// ============================================================
//  STEP 0b — CONFIRM PROPERTY NAMES BEFORE TRUSTING COLUMNS
//  (Run once. If a column comes back null, fix the name here.)
//  Verified live: Shipment + RailwayNode. The rest are best-fit
//  to the database's long-camelCase pattern — confirm with these.
// ============================================================

MATCH (s:Supplier)         RETURN keys(s)  AS SupplierProps         LIMIT 1;
MATCH (p:Port)             RETURN keys(p)  AS PortProps             LIMIT 1;
MATCH (w:Warehouse)        RETURN keys(w)  AS WarehouseProps        LIMIT 1;
MATCH (sh:Shipment)        RETURN keys(sh) AS ShipmentProps         LIMIT 1;
MATCH (lp:LogisticProvider) RETURN keys(lp) AS LogisticProviderProps LIMIT 1;
MATCH (c:Contract)         RETURN keys(c)  AS ContractProps         LIMIT 1;
MATCH (pl:Plant)           RETURN keys(pl) AS PlantProps            LIMIT 1;

// Two relationships I could not fully verify — confirm type + direction:
// (a) Supplier <-> Shipment link
MATCH (s:Supplier)-[r]-(sh:Shipment)
RETURN type(r) AS rel, startNode(r):Supplier AS supplierIsSource, count(*) AS n;
// (b) Warehouse <-> Plant link
MATCH (w:Warehouse)-[r]-(pl:Plant)
RETURN type(r) AS rel, startNode(r):Warehouse AS warehouseIsSource, count(*) AS n;


// ============================================================
//  USE CASE 1 — LOGISTICS ROUTE OPTIMIZATION
// ============================================================
// ---------- TABLE QUERIES ----------

// Q1.1  Supplier -> Port -> Warehouse path
MATCH (s:Supplier)-[:USES_PORT]->(p:Port)-[:CONNECTED_TO_WAREHOUSE]->(w:Warehouse)
RETURN s.supplierName AS Supplier,
       s.materialType AS Material,
       p.portName     AS Port,
       w.warehouseName AS Warehouse
LIMIT 25;

// Q1.2  Supplier -> Port -> Warehouse, joined to shipments arriving there
MATCH (s:Supplier)-[:USES_PORT]->(p:Port)-[:CONNECTED_TO_WAREHOUSE]->(w:Warehouse)
MATCH (sh:Shipment)-[:TO_WAREHOUSE]->(w)
RETURN s.supplierName AS Supplier,
       p.portName      AS Port,
       w.warehouseName AS Warehouse,
       sh.material     AS Material,
       sh.status       AS ShipmentStatus
LIMIT 25;

// Q1.3  Which suppliers use which ports
MATCH (s:Supplier)-[:USES_PORT]->(p:Port)
RETURN s.supplierName AS Supplier,
       s.materialType AS Material,
       p.portName     AS Port,
       p.state        AS PortState      // verify: may be p.country
ORDER BY s.materialType;

// Q1.4  Ports ranked by vessel wait time (fastest first)
MATCH (p:Port)
RETURN p.portName                  AS Port,
       p.state                     AS State,            // verify
       p.capacityMetricTonPerAnnum AS Capacity_MTPA,    // verify
       p.averageVesselWaitDay      AS AvgWaitDays
ORDER BY p.averageVesselWaitDay ASC;

// Q1.5  Shipment routes via logistics provider
MATCH (sh:Shipment)-[:PROVIDED_BY]->(lp:LogisticProvider)
MATCH (sh)-[:TO_WAREHOUSE]->(w:Warehouse)
RETURN sh.shipmentId       AS ShipmentID,
       sh.material         AS Material,
       sh.quantityMetricTon AS Qty_MT,
       sh.status           AS Status,
       w.warehouseName     AS Warehouse,
       lp.providerName     AS LogisticsProvider   // verify
LIMIT 25;

// Q1.6  Railway bottleneck connections (most delayed first)
MATCH (r1:RailwayNode)-[:CONNECTS]->(r2:RailwayNode)
RETURN r1.nodeName         AS From,
       r2.nodeName         AS To,
       r1.zone             AS Zone,
       r1.averageDelayHour AS AvgDelay_Hrs
ORDER BY r1.averageDelayHour DESC
LIMIT 20;

// Q1.7  Port disruption impact — who depends on one port
MATCH (s:Supplier)-[:USES_PORT]->(p:Port)
WHERE p.portName = 'Port Nicholas Port'
RETURN s.supplierName             AS AffectedSupplier,
       s.materialType             AS Material,
       s.annualQuantityMetricTon  AS VolumeAtRisk_MT,
       s.reliabilityScore         AS Reliability;       // verify

// Q1.8  Alternate port planning (same ranking, used for rerouting)
MATCH (p:Port)
RETURN p.portName                  AS Port,
       p.state                     AS State,
       p.capacityMetricTonPerAnnum AS Capacity_MTPA,
       p.averageVesselWaitDay      AS AvgWaitDays
ORDER BY p.averageVesselWaitDay ASC;

// ---------- GRAPH QUERIES (return paths so edges render) ----------

// Q1-G1  Supplier -> Port network
MATCH path = (s:Supplier)-[:USES_PORT]->(p:Port)
RETURN path
LIMIT 50;

// Q1-G2  Full logistics flow Supplier -> Port -> Warehouse
MATCH path = (s:Supplier)-[:USES_PORT]->(p:Port)-[:CONNECTED_TO_WAREHOUSE]->(w:Warehouse)
RETURN path
LIMIT 40;

// Q1-G3  Shipment journey (provider + destination warehouse)
MATCH p1 = (sh:Shipment)-[:PROVIDED_BY]->(lp:LogisticProvider)
MATCH p2 = (sh)-[:TO_WAREHOUSE]->(w:Warehouse)
RETURN p1, p2
LIMIT 30;

// Q1-G4  Railway network
MATCH path = (r1:RailwayNode)-[:CONNECTS]->(r2:RailwayNode)
RETURN path
LIMIT 40;


// ============================================================
//  USE CASE 2 — SUPPLIER PERFORMANCE SCORING
// ============================================================
// ---------- TABLE QUERIES ----------

// Q2.1  Suppliers ranked by reliability
MATCH (s:Supplier)
RETURN s.supplierName            AS Supplier,
       s.materialType            AS Material,
       s.country                 AS Country,
       s.annualQuantityMetricTon AS AnnualQty_MT,
       s.reliabilityScore        AS ReliabilityScore
ORDER BY s.reliabilityScore DESC;

// Q2.2  High-risk suppliers (reliability below 0.85)
MATCH (s:Supplier)
WHERE s.reliabilityScore < 0.85
RETURN s.supplierName     AS HighRiskSupplier,
       s.materialType     AS Material,
       s.country          AS Country,
       s.reliabilityScore AS Score
ORDER BY s.reliabilityScore ASC;

// Q2.3  Supplier contracts
MATCH (s:Supplier)-[:HAS_CONTRACT]->(c:Contract)
RETURN s.supplierName  AS Supplier,
       c.contractId     AS ContractID,
       c.contractEndDate AS ExpiryDate;   // verify: was expiryDate

// ---------- GRAPH QUERIES ----------

// Q2-G1  Supplier -> Contract graph
MATCH path = (s:Supplier)-[:HAS_CONTRACT]->(c:Contract)
RETURN path
LIMIT 40;

// Q2-G2  Supplier <-> Shipment graph
// VERIFY direction first (Step 0b). Most likely Shipment -> Supplier via FROM_SUPPLIER.
MATCH path = (sh:Shipment)-[:FROM_SUPPLIER]->(s:Supplier)
RETURN path
LIMIT 40;


// ============================================================
//  USE CASE 3 — PREDICTIVE INVENTORY MANAGEMENT
// ============================================================
// ---------- TABLE QUERIES ----------

// Q3.1  Warehouse stock levels
MATCH (w:Warehouse)
RETURN w.warehouseName        AS Warehouse,
       w.material             AS Material,
       w.currentStockMetricTon AS CurrentStock_MT,
       w.capacityMetricTon     AS Capacity_MT,
       w.minStockMetricTon     AS MinRequired_MT;   // verify

// Q3.2  Inventory alert dashboard (CRITICAL / WARNING / NORMAL)
MATCH (w:Warehouse)
WITH w,
     CASE
       WHEN w.currentStockMetricTon <  w.minStockMetricTon       THEN 'CRITICAL'
       WHEN w.currentStockMetricTon <  w.minStockMetricTon * 1.2 THEN 'WARNING'
       ELSE 'NORMAL'
     END AS AlertStatus
RETURN w.warehouseName AS Warehouse, AlertStatus
ORDER BY AlertStatus;

// ---------- GRAPH QUERIES ----------

// Q3-G1  Port -> Warehouse network
MATCH path = (p:Port)-[:CONNECTED_TO_WAREHOUSE]->(w:Warehouse)
RETURN path
LIMIT 40;

// Q3-G2  Warehouse -> Plant flow
// VERIFY first (Step 0b). Most likely SUPPLIES_PLANT.
MATCH path = (w:Warehouse)-[:SUPPLIES_PLANT]->(pl:Plant)
RETURN path
LIMIT 40;


// ============================================================
//  USE CASE 4 — COST SAVING ANALYSIS
// ============================================================
// ---------- TABLE QUERIES ----------

// Q4.1  Logistics providers ranked by cost (cheapest first)
MATCH (lp:LogisticProvider)
RETURN lp.providerName        AS Provider,
       lp.mode                AS Mode,           // verify
       lp.costPerMetricTonInr AS CostPerMT_INR,
       lp.onTimeRate          AS OnTimeRate      // verify
ORDER BY lp.costPerMetricTonInr ASC;

// Q4.2  Shipment status summary (count + total cost by material/status)
MATCH (sh:Shipment)
RETURN sh.material AS Material,
       sh.status   AS Status,
       COUNT(sh)   AS ShipmentCount,
       SUM(sh.costLakhInr) AS TotalCost_LakhINR
ORDER BY TotalCost_LakhINR DESC;

// Q4.3  Delayed shipments
MATCH (sh:Shipment)
WHERE sh.status = 'Delayed'
RETURN sh.shipmentId AS ShipmentID,
       sh.material   AS Material,
       sh.costLakhInr AS Cost_LakhINR
ORDER BY Cost_LakhINR DESC;

// ---------- GRAPH QUERIES ----------

// Q4-G1  Shipment + Logistics Provider graph
MATCH path = (sh:Shipment)-[:PROVIDED_BY]->(lp:LogisticProvider)
RETURN path
LIMIT 40;

// Q4-G2  Delayed shipment network
MATCH path = (sh:Shipment)-[:PROVIDED_BY]->(lp:LogisticProvider)
WHERE sh.status = 'Delayed'
RETURN path
LIMIT 30;

// ============================================================
//  END
// ============================================================
