package com.baeldung.antlr.hiveql;

import com.baeldung.antlr.HiveQLBaseListener;
import com.baeldung.antlr.HiveQLParser;
import java.util.Collections;
import java.util.LinkedHashSet;
import java.util.Locale;
import java.util.Set;
import java.util.stream.Collectors;

public class HiveQLTableReferenceListener extends HiveQLBaseListener {

    private final Set<String> cteNames = new LinkedHashSet<>();
    private final Set<String> normalizedCteNames = new LinkedHashSet<>();
    private final Set<String> sourceTables = new LinkedHashSet<>();
    private final Set<String> targetTables = new LinkedHashSet<>();

    @Override
    public void enterCteDefinition(HiveQLParser.CteDefinitionContext ctx) {
        String name = normalizeIdentifier(ctx.identifier().getText());
        cteNames.add(name);
        normalizedCteNames.add(name.toLowerCase(Locale.ROOT));
    }

    @Override
    public void enterTableFactor(HiveQLParser.TableFactorContext ctx) {
        if (ctx.tableName() != null) {
            String table = formatTableName(ctx.tableName());
            if (!normalizedCteNames.contains(table.toLowerCase(Locale.ROOT))) {
                sourceTables.add(table);
            }
        }
    }

    @Override
    public void enterInsertStatement(HiveQLParser.InsertStatementContext ctx) {
        if (ctx.tableName() != null) {
            targetTables.add(formatTableName(ctx.tableName()));
        }
    }

    @Override
    public void enterCreateTableStatement(HiveQLParser.CreateTableStatementContext ctx) {
        if (ctx.tableName() != null) {
            targetTables.add(formatTableName(ctx.tableName()));
        }
    }

    @Override
    public void enterCreateViewStatement(HiveQLParser.CreateViewStatementContext ctx) {
        if (ctx.tableName() != null) {
            targetTables.add(formatTableName(ctx.tableName()));
        }
    }

    @Override
    public void enterLoadStatement(HiveQLParser.LoadStatementContext ctx) {
        if (ctx.tableName() != null) {
            targetTables.add(formatTableName(ctx.tableName()));
        }
    }

    @Override
    public void enterDropTableStatement(HiveQLParser.DropTableStatementContext ctx) {
        if (ctx.tableName() != null) {
            targetTables.add(formatTableName(ctx.tableName()));
        }
    }

    @Override
    public void enterDropViewStatement(HiveQLParser.DropViewStatementContext ctx) {
        if (ctx.tableName() != null) {
            targetTables.add(formatTableName(ctx.tableName()));
        }
    }

    @Override
    public void enterTruncateTableStatement(HiveQLParser.TruncateTableStatementContext ctx) {
        if (ctx.tableName() != null) {
            targetTables.add(formatTableName(ctx.tableName()));
        }
    }

    @Override
    public void enterAlterTableStatement(HiveQLParser.AlterTableStatementContext ctx) {
        if (ctx.tableName() != null) {
            targetTables.add(formatTableName(ctx.tableName()));
        }
        if (ctx.alterTableAction() != null && ctx.alterTableAction().tableName() != null) {
            targetTables.add(formatTableName(ctx.alterTableAction().tableName()));
        }
    }

    public Set<String> getSourceTables() {
        return Collections.unmodifiableSet(sourceTables);
    }

    public Set<String> getTargetTables() {
        return Collections.unmodifiableSet(targetTables);
    }

    public Set<String> getCteNames() {
        return Collections.unmodifiableSet(cteNames);
    }

    private static String formatTableName(HiveQLParser.TableNameContext ctx) {
        return ctx.identifier().stream()
            .map(id -> normalizeIdentifier(id.getText()))
            .collect(Collectors.joining("."));
    }

    private static String normalizeIdentifier(String raw) {
        if (raw.length() >= 2 && raw.startsWith("`") && raw.endsWith("`")) {
            return raw.substring(1, raw.length() - 1).replace("``", "`");
        }
        return raw;
    }
}
