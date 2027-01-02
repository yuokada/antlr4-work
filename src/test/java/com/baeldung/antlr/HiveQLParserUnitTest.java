package com.baeldung.antlr;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

import com.baeldung.antlr.hiveql.HiveQLQueryParser;
import com.baeldung.antlr.hiveql.HiveQLQueryParser.ParseResult;
import java.util.Set;
import org.antlr.v4.runtime.CharStreams;
import org.antlr.v4.runtime.CommonTokenStream;
import org.antlr.v4.runtime.tree.ParseTree;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;

public class HiveQLParserUnitTest {

    private final HiveQLQueryParser queryParser = new HiveQLQueryParser();

    @Test
    public void whenValidSelectWithClauses_thenParsesWithoutErrors() {
        String sql = """
                -- Fetch top active users
                SELECT u.user_id, COUNT(DISTINCT o.order_id) AS order_cnt, SUM(o.amount) AS total_amount
                FROM analytics.users u
                LEFT OUTER JOIN analytics.orders o ON u.user_id = o.user_id
                WHERE u.status = 'ACTIVE'
                  AND o.created_date BETWEEN '2026-01-01' AND '2026-12-31'
                  AND u.email IS NOT NULL
                GROUP BY u.user_id
                HAVING SUM(o.amount) > 100.50
                ORDER BY total_amount DESC NULLS LAST
                LIMIT 20;
                """;

        ParseResult result = queryParser.parse(sql);

        assertTrue(result.isValid(), () -> "Unexpected errors: " + result.syntaxErrors());
        assertEquals(Set.of("analytics.users", "analytics.orders"), result.sourceTables());
        assertTrue(result.targetTables().isEmpty());
    }

    @Test
    public void whenKeywordsUseMixedCase_thenCaseInsensitiveParsingSucceeds() {
        String sql = "select id, Name from My_Db.My_Table where Status in ('A', 'B') limit 10";

        ParseResult result = queryParser.parse(sql);

        assertTrue(result.isValid(), () -> "Unexpected errors: " + result.syntaxErrors());
        assertEquals(Set.of("My_Db.My_Table"), result.sourceTables());
    }

    @Test
    public void whenUsingCteAndUnionAndWindowFunctions_thenParsesAndExcludesCtesFromSourceTables() {
        String sql = """
                WITH recent_events AS (
                    SELECT user_id, event_type, event_ts,
                           ROW_NUMBER() OVER (
                               PARTITION BY user_id
                               ORDER BY event_ts DESC
                               ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
                           ) AS rn
                    FROM raw.events
                    WHERE event_type RLIKE 'click|view'
                ),
                filtered_events AS (
                    SELECT user_id, event_type FROM recent_events WHERE rn = 1
                )
                SELECT user_id, event_type FROM filtered_events
                UNION ALL
                SELECT user_id, 'legacy' AS event_type FROM archive.events
                """;

        ParseResult result = queryParser.parse(sql);

        assertTrue(result.isValid(), () -> "Unexpected errors: " + result.syntaxErrors());
        assertEquals(Set.of("recent_events", "filtered_events"), result.cteNames());
        assertEquals(Set.of("raw.events", "archive.events"), result.sourceTables());
    }

    @Test
    public void whenUsingLateralViewAndComplexExpressions_thenParsesWithoutErrors() {
        String sql = """
                SELECT
                    u.id,
                    tag,
                    u.profile.country,
                    u.scores[0],
                    CAST(u.age AS BIGINT) AS age_bigint,
                    CASE
                        WHEN u.age >= 20 THEN 'adult'
                        ELSE 'minor'
                    END AS segment,
                    IF(u.active = TRUE, 1, 0) AS is_active
                FROM `default`.`user_profiles` u
                LATERAL VIEW OUTER explode(u.tags) exploded_tags AS tag
                DISTRIBUTE BY u.id
                SORT BY u.id ASC
                """;

        ParseResult result = queryParser.parse(sql);

        assertTrue(result.isValid(), () -> "Unexpected errors: " + result.syntaxErrors());
        assertEquals(Set.of("default.user_profiles"), result.sourceTables());
    }

    @Test
    public void whenCreatingExternalPartitionedTableWithComplexTypes_thenParsesWithoutErrors() {
        String sql = """
                CREATE EXTERNAL TABLE IF NOT EXISTS warehouse.events_parquet (
                    event_id BIGINT COMMENT 'unique event id',
                    payload MAP<STRING, STRING>,
                    tags ARRAY<STRING>,
                    actor STRUCT<id:INT, name:STRING>,
                    amount DECIMAL(12, 2)
                )
                COMMENT 'Partitioned events table'
                PARTITIONED BY (dt STRING, region STRING)
                CLUSTERED BY (event_id) SORTED BY (event_id ASC) INTO 16 BUCKETS
                ROW FORMAT DELIMITED
                    FIELDS TERMINATED BY ','
                    COLLECTION ITEMS TERMINATED BY '|'
                    MAP KEYS TERMINATED BY ':'
                    LINES TERMINATED BY '\\n'
                STORED AS PARQUET
                LOCATION 's3://my-bucket/warehouse/events_parquet'
                TBLPROPERTIES ('parquet.compression' = 'SNAPPY', 'external.table.purge' = 'true');
                """;

        ParseResult result = queryParser.parse(sql);

        assertTrue(result.isValid(), () -> "Unexpected errors: " + result.syntaxErrors());
        assertEquals(Set.of("warehouse.events_parquet"), result.targetTables());
        assertTrue(result.sourceTables().isEmpty());
    }

    @Test
    public void whenInsertOverwritePartitionFromSelect_thenExtractsTargetAndSourceTables() {
        String sql = """
                /* Daily rollup load */
                INSERT OVERWRITE TABLE mart.daily_sales PARTITION (dt = '2026-06-01')
                SELECT store_id, SUM(amount)
                FROM staging.raw_sales
                LEFT SEMI JOIN staging.active_stores ON raw_sales.store_id = active_stores.store_id
                GROUP BY store_id;
                """;

        ParseResult result = queryParser.parse(sql);

        assertTrue(result.isValid(), () -> "Unexpected errors: " + result.syntaxErrors());
        assertEquals(Set.of("mart.daily_sales"), result.targetTables());
        assertEquals(Set.of("staging.raw_sales", "staging.active_stores"), result.sourceTables());
    }

    @ParameterizedTest
    @ValueSource(strings = {
        "CREATE DATABASE IF NOT EXISTS analytics COMMENT 'Analytics DB' LOCATION '/user/hive/analytics'",
        "DROP DATABASE IF EXISTS old_db CASCADE",
        "USE analytics",
        "CREATE TABLE tmp_summary AS SELECT id, COUNT(*) AS cnt FROM events GROUP BY id",
        "INSERT INTO TABLE audit_log (id, message) VALUES (1, 'started'), (2, 'done')",
        "LOAD DATA LOCAL INPATH '/tmp/data.csv' OVERWRITE INTO TABLE staging.imports PARTITION (dt='2026-01-01')",
        "ALTER TABLE events ADD IF NOT EXISTS PARTITION (dt='2026-01-02') LOCATION '/data/2026-01-02'",
        "ALTER TABLE events ADD COLUMNS (source STRING COMMENT 'origin')",
        "ALTER TABLE events RENAME TO events_v2",
        "ALTER TABLE events SET TBLPROPERTIES ('comment' = 'updated')",
        "TRUNCATE TABLE staging.imports PARTITION (dt='2026-01-01')",
        "DROP TABLE IF EXISTS staging.imports PURGE",
        "CREATE VIEW IF NOT EXISTS active_users AS SELECT id FROM users WHERE active = TRUE",
        "DROP VIEW IF EXISTS active_users",
        "SHOW DATABASES LIKE 'prod*'",
        "SHOW TABLES IN analytics LIKE 'user*'",
        "SHOW PARTITIONS warehouse.events_parquet",
        "DESCRIBE FORMATTED warehouse.events_parquet",
        "EXPLAIN EXTENDED SELECT * FROM analytics.users",
        "SET hive.exec.dynamic.partition.mode = nonstrict"
    })
    public void whenValidDdlDmlAndUtilityStatements_thenParsesWithoutErrors(String sql) {
        ParseResult result = queryParser.parse(sql);

        assertTrue(result.isValid(),
            () -> "Expected valid HiveQL for: " + sql + "\nErrors: " + result.syntaxErrors());
    }

    @Test
    public void whenMultiStatementScript_thenParsesAllStatements() {
        String script = """
                USE analytics;
                SET hive.exec.dynamic.partition = true;
                INSERT INTO TABLE summary SELECT id, total FROM raw_orders;
                SHOW PARTITIONS summary;
                """;

        ParseResult result = queryParser.parse(script);

        assertTrue(result.isValid(), () -> "Unexpected errors: " + result.syntaxErrors());
        assertEquals(Set.of("summary"), result.targetTables());
        assertEquals(Set.of("raw_orders"), result.sourceTables());
    }

    @Test
    public void whenExpressionUsesArithmeticAndLogicalOperators_thenPrecedenceIsPreserved() {
        HiveQLParser arithmeticParser = newParser("1 + 2 * 3");
        ParseTree arithmeticTree = arithmeticParser.valueExpression();
        assertEquals(
            "(valueExpression (valueExpression (primaryExpression (literal 1))) + "
                + "(valueExpression (valueExpression (primaryExpression (literal 2))) * "
                + "(valueExpression (primaryExpression (literal 3)))))",
            arithmeticTree.toStringTree(arithmeticParser)
        );

        HiveQLParser logicalParser = newParser("a = 1 OR b = 2 AND c = 3");
        ParseTree logicalTree = logicalParser.expression();
        assertEquals(
            "(expression (expression (predicate (valueExpression (primaryExpression (columnReference (identifier a)))) = (valueExpression (primaryExpression (literal 1))))) OR "
                + "(expression (expression (predicate (valueExpression (primaryExpression (columnReference (identifier b)))) = (valueExpression (primaryExpression (literal 2))))) AND "
                + "(expression (predicate (valueExpression (primaryExpression (columnReference (identifier c)))) = (valueExpression (primaryExpression (literal 3)))))))",
            logicalTree.toStringTree(logicalParser)
        );
    }

    @ParameterizedTest
    @ValueSource(strings = {
        "SELECT FROM users",
        "SELECT a, b FROM users WHERE",
        "CREATE TABLE (id INT)",
        "INSERT OVERWRITE users SELECT * FROM other",
        "SELECT * FROM users WHERE a = 1 AND (b = 2"
    })
    public void whenInvalidHiveQL_thenReportsSyntaxErrors(String invalidSql) {
        ParseResult result = queryParser.parse(invalidSql);

        assertFalse(result.isValid(), () -> "Expected syntax error for: " + invalidSql);
        assertFalse(result.syntaxErrors().isEmpty());
    }

    private HiveQLParser newParser(String input) {
        HiveQLLexer lexer = new HiveQLLexer(CharStreams.fromString(input));
        CommonTokenStream tokens = new CommonTokenStream(lexer);
        return new HiveQLParser(tokens);
    }
}
