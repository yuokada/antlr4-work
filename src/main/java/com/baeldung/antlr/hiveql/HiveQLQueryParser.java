package com.baeldung.antlr.hiveql;

import com.baeldung.antlr.HiveQLLexer;
import com.baeldung.antlr.HiveQLParser;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.Set;
import org.antlr.v4.runtime.BaseErrorListener;
import org.antlr.v4.runtime.CharStream;
import org.antlr.v4.runtime.CharStreams;
import org.antlr.v4.runtime.CommonTokenStream;
import org.antlr.v4.runtime.RecognitionException;
import org.antlr.v4.runtime.Recognizer;
import org.antlr.v4.runtime.tree.ParseTree;
import org.antlr.v4.runtime.tree.ParseTreeWalker;

public class HiveQLQueryParser {

    public ParseResult parse(String sql) {
        return parse(CharStreams.fromString(sql));
    }

    public ParseResult parse(CharStream input) {
        SyntaxErrorCollector errors = new SyntaxErrorCollector();

        HiveQLLexer lexer = new HiveQLLexer(input);
        lexer.removeErrorListeners();
        lexer.addErrorListener(errors);

        CommonTokenStream tokens = new CommonTokenStream(lexer);
        HiveQLParser parser = new HiveQLParser(tokens);
        parser.removeErrorListeners();
        parser.addErrorListener(errors);

        ParseTree tree = parser.script();

        HiveQLTableReferenceListener tableListener = new HiveQLTableReferenceListener();
        ParseTreeWalker.DEFAULT.walk(tableListener, tree);

        return new ParseResult(
            tree,
            tree.toStringTree(parser),
            errors.getMessages(),
            tableListener.getSourceTables(),
            tableListener.getTargetTables(),
            tableListener.getCteNames()
        );
    }

    public record ParseResult(
        ParseTree tree,
        String treeString,
        List<String> syntaxErrors,
        Set<String> sourceTables,
        Set<String> targetTables,
        Set<String> cteNames
    ) {
        public boolean isValid() {
            return syntaxErrors.isEmpty();
        }
    }

    private static class SyntaxErrorCollector extends BaseErrorListener {
        private final List<String> messages = new ArrayList<>();

        @Override
        public void syntaxError(Recognizer<?, ?> recognizer, Object offendingSymbol, int line,
            int charPositionInLine, String msg, RecognitionException e) {
            messages.add("line %d:%d %s".formatted(line, charPositionInLine, msg));
        }

        public List<String> getMessages() {
            return Collections.unmodifiableList(messages);
        }
    }
}
