package com.baeldung.antlr.hiveql;

import org.antlr.v4.runtime.CharStream;
import org.antlr.v4.runtime.CharStreams;

public class HiveQLMain {
    public static void main(String[] args) throws Exception {
        CharStream input;
        if (args.length > 0) {
            input = CharStreams.fromString(String.join(" ", args));
        } else {
            System.out.print("Enter a HiveQL statement (Press ENTER and then Ctrl+D): ");
            input = CharStreams.fromStream(System.in);
        }

        HiveQLQueryParser queryParser = new HiveQLQueryParser();
        HiveQLQueryParser.ParseResult result = queryParser.parse(input);

        if (!result.isValid()) {
            System.err.println("Syntax errors:");
            result.syntaxErrors().forEach(System.err::println);
            System.exit(1);
        }

        System.out.println("Parse tree: " + result.treeString());
        System.out.println("Source tables: " + result.sourceTables());
        System.out.println("Target tables: " + result.targetTables());
        if (!result.cteNames().isEmpty()) {
            System.out.println("CTEs: " + result.cteNames());
        }
    }
}
