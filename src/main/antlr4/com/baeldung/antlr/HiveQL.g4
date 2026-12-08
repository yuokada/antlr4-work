// HiveQL.g4
grammar HiveQL;

options {
    caseInsensitive = true;
}

// ============================================================================
// Parser Rules
// ============================================================================

script
    : statement (SEMICOLON statement)* SEMICOLON? EOF
    ;

statement
    : selectStatement
    | insertStatement
    | loadStatement
    | createDatabaseStatement
    | dropDatabaseStatement
    | useStatement
    | createTableStatement
    | dropTableStatement
    | truncateTableStatement
    | alterTableStatement
    | createViewStatement
    | dropViewStatement
    | showStatement
    | describeStatement
    | explainStatement
    | setStatement
    ;

// ----------------------------------------------------------------------------
// DQL: SELECT
// ----------------------------------------------------------------------------

selectStatement
    : withClause? queryTerm (UNION (ALL | DISTINCT)? queryTerm)*
      orderByClause?
      clusterByClause?
      distributeByClause?
      sortByClause?
      limitClause?
    ;

withClause
    : WITH cteDefinition (COMMA cteDefinition)*
    ;

cteDefinition
    : identifier AS LPAREN selectStatement RPAREN
    ;

queryTerm
    : querySpecification
    | LPAREN selectStatement RPAREN
    ;

querySpecification
    : SELECT (ALL | DISTINCT)? selectList
      fromClause?
      whereClause?
      groupByClause?
      havingClause?
    ;

selectList
    : selectItem (COMMA selectItem)*
    ;

selectItem
    : expression (AS? identifier)?
    | tableName DOT STAR
    | STAR
    ;

fromClause
    : FROM tableSource (COMMA tableSource)*
    ;

tableSource
    : tableFactor (joinClause | lateralViewClause)*
    ;

tableFactor
    : tableName (AS? identifier)?
    | LPAREN selectStatement RPAREN (AS? identifier)?
    ;

joinClause
    : joinType? JOIN tableFactor joinCondition?
    ;

joinType
    : INNER
    | CROSS
    | LEFT OUTER?
    | RIGHT OUTER?
    | FULL OUTER?
    | LEFT SEMI
    ;

joinCondition
    : ON expression
    | USING LPAREN identifierList RPAREN
    ;

lateralViewClause
    : LATERAL VIEW OUTER? functionCall identifier? AS identifierList
    ;

whereClause
    : WHERE expression
    ;

groupByClause
    : GROUP BY expressionList
    ;

havingClause
    : HAVING expression
    ;

orderByClause
    : ORDER BY orderItem (COMMA orderItem)*
    ;

sortByClause
    : SORT BY orderItem (COMMA orderItem)*
    ;

distributeByClause
    : DISTRIBUTE BY expressionList
    ;

clusterByClause
    : CLUSTER BY expressionList
    ;

orderItem
    : expression (ASC | DESC)? (NULLS (FIRST | LAST))?
    ;

limitClause
    : LIMIT INTEGER_LITERAL (COMMA INTEGER_LITERAL)?
    ;

// ----------------------------------------------------------------------------
// DML: INSERT / LOAD
// ----------------------------------------------------------------------------

insertStatement
    : withClause? INSERT OVERWRITE TABLE tableName partitionSpec? selectStatement
    | withClause? INSERT INTO TABLE? tableName partitionSpec? (LPAREN identifierList RPAREN)?
      (selectStatement | valuesClause)
    ;

valuesClause
    : VALUES valueRow (COMMA valueRow)*
    ;

valueRow
    : LPAREN expressionList RPAREN
    ;

loadStatement
    : LOAD DATA LOCAL? INPATH STRING_LITERAL OVERWRITE? INTO TABLE tableName partitionSpec?
    ;

// ----------------------------------------------------------------------------
// DDL: DATABASE / TABLE / VIEW
// ----------------------------------------------------------------------------

createDatabaseStatement
    : CREATE (DATABASE | SCHEMA) (IF NOT EXISTS)? identifier
      (COMMENT STRING_LITERAL)?
      (LOCATION STRING_LITERAL)?
      (WITH DBPROPERTIES LPAREN propertyList RPAREN)?
    ;

dropDatabaseStatement
    : DROP (DATABASE | SCHEMA) (IF EXISTS)? identifier (RESTRICT | CASCADE)?
    ;

useStatement
    : USE identifier
    ;

createTableStatement
    : CREATE TEMPORARY? EXTERNAL? TABLE (IF NOT EXISTS)? tableName
      (LPAREN columnDefinitionList RPAREN)?
      (COMMENT STRING_LITERAL)?
      (PARTITIONED BY LPAREN columnDefinitionList RPAREN)?
      (CLUSTERED BY LPAREN identifierList RPAREN
        (SORTED BY LPAREN orderItem (COMMA orderItem)* RPAREN)?
        INTO INTEGER_LITERAL BUCKETS)?
      rowFormatClause?
      storedAsClause?
      (LOCATION STRING_LITERAL)?
      (TBLPROPERTIES LPAREN propertyList RPAREN)?
      (AS selectStatement)?
    ;

columnDefinitionList
    : columnDefinition (COMMA columnDefinition)*
    ;

columnDefinition
    : identifier dataType (COMMENT STRING_LITERAL)?
    ;

rowFormatClause
    : ROW FORMAT DELIMITED
      (FIELDS TERMINATED BY STRING_LITERAL (ESCAPED BY STRING_LITERAL)?)?
      (COLLECTION ITEMS TERMINATED BY STRING_LITERAL)?
      (MAP KEYS TERMINATED BY STRING_LITERAL)?
      (LINES TERMINATED BY STRING_LITERAL)?
      (NULL DEFINED AS STRING_LITERAL)?
    | ROW FORMAT SERDE STRING_LITERAL (WITH SERDEPROPERTIES LPAREN propertyList RPAREN)?
    ;

storedAsClause
    : STORED AS fileFormat
    ;

fileFormat
    : TEXTFILE
    | SEQUENCEFILE
    | ORC
    | PARQUET
    | AVRO
    | RCFILE
    | JSONFILE
    | identifier
    ;

propertyList
    : property (COMMA property)*
    ;

property
    : STRING_LITERAL EQ STRING_LITERAL
    ;

dropTableStatement
    : DROP TABLE (IF EXISTS)? tableName PURGE?
    ;

truncateTableStatement
    : TRUNCATE TABLE tableName partitionSpec?
    ;

alterTableStatement
    : ALTER TABLE tableName alterTableAction
    ;

alterTableAction
    : RENAME TO tableName
    | ADD COLUMNS LPAREN columnDefinitionList RPAREN
    | REPLACE COLUMNS LPAREN columnDefinitionList RPAREN
    | ADD (IF NOT EXISTS)? partitionSpec (LOCATION STRING_LITERAL)?
    | DROP (IF EXISTS)? partitionSpec PURGE?
    | SET TBLPROPERTIES LPAREN propertyList RPAREN
    ;

createViewStatement
    : CREATE VIEW (IF NOT EXISTS)? tableName
      (LPAREN identifierList RPAREN)?
      (COMMENT STRING_LITERAL)?
      (TBLPROPERTIES LPAREN propertyList RPAREN)?
      AS selectStatement
    ;

dropViewStatement
    : DROP VIEW (IF EXISTS)? tableName
    ;

partitionSpec
    : PARTITION LPAREN partitionKeyVal (COMMA partitionKeyVal)* RPAREN
    ;

partitionKeyVal
    : identifier (EQ literal)?
    ;

// ----------------------------------------------------------------------------
// Utility Statements
// ----------------------------------------------------------------------------

showStatement
    : SHOW (DATABASES | SCHEMAS) (LIKE STRING_LITERAL)?
    | SHOW TABLES ((IN | FROM) identifier)? (LIKE? STRING_LITERAL)?
    | SHOW PARTITIONS tableName partitionSpec?
    | SHOW CREATE TABLE tableName
    ;

describeStatement
    : (DESCRIBE | DESC) (EXTENDED | FORMATTED)? tableName (DOT identifier)?
    ;

explainStatement
    : EXPLAIN (EXTENDED | DEPENDENCY | AUTHORIZATION)? statement
    ;

setStatement
    : SET (setKey (EQ setValue)?)?
    ;

setKey
    : setKeyPart (DOT setKeyPart)*
    ;

setValue
    : literal
    | setKeyPart (DOT setKeyPart)*
    ;

setKeyPart
    : identifier
    | PARTITION
    | TABLE
    | JOIN
    | GROUP
    | ORDER
    | SORT
    | LIMIT
    | IN
    | BY
    | AS
    | ALL
    | DISTINCT
    | UNION
    | SET
    | USE
    | SHOW
    | CREATE
    | DROP
    | ALTER
    | INSERT
    | LOAD
    | VALUES
    | OVERWRITE
    | INTO
    | LEFT
    | RIGHT
    | FULL
    | INNER
    | OUTER
    | CROSS
    | SEMI
    | ON
    | WHERE
    | FROM
    | SELECT
    | HAVING
    | DISTRIBUTE
    | CLUSTER
    | LATERAL
    | ASC
    | DESC
    | AND
    | OR
    | NOT
    | IS
    | BETWEEN
    | LIKE
    | RLIKE
    | REGEXP
    | CASE
    | WHEN
    | THEN
    | ELSE
    | END
    | CAST
    | OVER
    | IF
    | EXISTS
    | ADD
    | RENAME
    | TO
    | WITH
    | TRUNCATE
    | DESCRIBE
    | EXPLAIN
    | USING
    | DIV
    | TRUE
    | FALSE
    | NULL
    ;

// ----------------------------------------------------------------------------
// Data Types
// ----------------------------------------------------------------------------

dataType
    : primitiveType
    | arrayType
    | mapType
    | structType
    ;

primitiveType
    : TINYINT
    | SMALLINT
    | INT
    | INTEGER
    | BIGINT
    | FLOAT
    | DOUBLE
    | BOOLEAN
    | STRING
    | BINARY
    | DATE
    | TIMESTAMP
    | DECIMAL (LPAREN INTEGER_LITERAL (COMMA INTEGER_LITERAL)? RPAREN)?
    | VARCHAR LPAREN INTEGER_LITERAL RPAREN
    | CHAR LPAREN INTEGER_LITERAL RPAREN
    ;

arrayType
    : ARRAY LT dataType GT
    ;

mapType
    : MAP LT dataType COMMA dataType GT
    ;

structType
    : STRUCT LT structField (COMMA structField)* GT
    ;

structField
    : identifier COLON dataType (COMMENT STRING_LITERAL)?
    ;

// ----------------------------------------------------------------------------
// Expressions
// ----------------------------------------------------------------------------

expressionList
    : expression (COMMA expression)*
    ;

expression
    : predicate                                                              # predicateExpr
    | (NOT | BANG) expression                                                # notExpr
    | expression AND expression                                              # andExpr
    | expression OR expression                                               # orExpr
    ;

predicate
    : valueExpression                                                        # valueExprPredicate
    | valueExpression IS NOT? NULL                                           # isNullPredicate
    | valueExpression NOT? IN LPAREN (selectStatement | expressionList) RPAREN # inPredicate
    | valueExpression NOT? BETWEEN valueExpression AND valueExpression       # betweenPredicate
    | valueExpression NOT? op=(LIKE | RLIKE | REGEXP) valueExpression        # likePredicate
    | valueExpression op=(EQ | EQ_EQ | NEQ | LT_GT | NULL_SAFE_EQ | LT | LTE | GT | GTE) valueExpression # comparisonPredicate
    ;

valueExpression
    : primaryExpression                                                      # primaryExpr
    | valueExpression LBRACKET expression RBRACKET                           # subscriptExpr
    | valueExpression DOT identifier                                         # fieldAccessExpr
    | op=(PLUS | MINUS | TILDE) valueExpression                              # unarySignExpr
    | valueExpression op=(STAR | SLASH | PERCENT | DIV) valueExpression      # multiplicativeExpr
    | valueExpression op=(PLUS | MINUS) valueExpression                      # additiveExpr
    | valueExpression op=(CONCAT | AMP | PIPE | CARET) valueExpression       # bitwiseOrConcatExpr
    ;

primaryExpression
    : literal
    | caseExpression
    | castExpression
    | functionCall windowSpec?
    | columnReference
    | LPAREN selectStatement RPAREN
    | LPAREN expression RPAREN
    ;

caseExpression
    : CASE expression? (WHEN expression THEN expression)+ (ELSE expression)? END
    ;

castExpression
    : CAST LPAREN expression AS dataType RPAREN
    ;

functionCall
    : functionName LPAREN (STAR | (ALL | DISTINCT)? expressionList)? RPAREN
    ;

functionName
    : identifier
    | LEFT
    | RIGHT
    | IF
    | COALESCE
    ;

windowSpec
    : OVER LPAREN
        (PARTITION BY expressionList)?
        orderByClause?
        windowFrame?
      RPAREN
    ;

windowFrame
    : (ROWS | RANGE) (BETWEEN frameBound AND frameBound | frameBound)
    ;

frameBound
    : UNBOUNDED (PRECEDING | FOLLOWING)
    | CURRENT ROW
    | INTEGER_LITERAL (PRECEDING | FOLLOWING)
    ;

columnReference
    : identifier (DOT identifier)*
    ;

tableName
    : identifier (DOT identifier)?
    ;

identifierList
    : identifier (COMMA identifier)*
    ;

literal
    : INTEGER_LITERAL
    | DECIMAL_LITERAL
    | STRING_LITERAL
    | TRUE
    | FALSE
    | NULL
    ;

identifier
    : ID
    | BACKTICK_ID
    | nonReserved
    ;

nonReserved
    : DATABASE
    | DATABASES
    | SCHEMA
    | SCHEMAS
    | COMMENT
    | LOCATION
    | DATA
    | LOCAL
    | INPATH
    | EXTERNAL
    | TEMPORARY
    | STORED
    | FORMAT
    | DELIMITED
    | FIELDS
    | TERMINATED
    | ESCAPED
    | COLLECTION
    | ITEMS
    | KEYS
    | LINES
    | DEFINED
    | SERDE
    | SERDEPROPERTIES
    | TBLPROPERTIES
    | DBPROPERTIES
    | BUCKETS
    | SORTED
    | CLUSTERED
    | PARTITIONED
    | PURGE
    | RESTRICT
    | CASCADE
    | EXTENDED
    | FORMATTED
    | DEPENDENCY
    | AUTHORIZATION
    | TABLES
    | PARTITIONS
    | VIEW
    | COLUMNS
    | REPLACE
    | DATE
    | TIMESTAMP
    | STRING
    | BINARY
    | BOOLEAN
    | TINYINT
    | SMALLINT
    | INT
    | INTEGER
    | BIGINT
    | FLOAT
    | DOUBLE
    | DECIMAL
    | VARCHAR
    | CHAR
    | ARRAY
    | MAP
    | STRUCT
    | TEXTFILE
    | SEQUENCEFILE
    | ORC
    | PARQUET
    | AVRO
    | RCFILE
    | JSONFILE
    | ROWS
    | RANGE
    | UNBOUNDED
    | PRECEDING
    | FOLLOWING
    | CURRENT
    | ROW
    | FIRST
    | LAST
    | NULLS
    | COALESCE
    ;

// ============================================================================
// Lexer Rules
// ============================================================================

// Keywords
SELECT          : 'select';
FROM            : 'from';
WHERE           : 'where';
GROUP           : 'group';
BY              : 'by';
HAVING          : 'having';
ORDER           : 'order';
SORT            : 'sort';
DISTRIBUTE      : 'distribute';
CLUSTER         : 'cluster';
LIMIT           : 'limit';
AS              : 'as';
ALL             : 'all';
DISTINCT        : 'distinct';
UNION           : 'union';
WITH            : 'with';
JOIN            : 'join';
INNER           : 'inner';
LEFT            : 'left';
RIGHT           : 'right';
FULL            : 'full';
OUTER           : 'outer';
SEMI            : 'semi';
CROSS           : 'cross';
ON              : 'on';
USING           : 'using';
LATERAL         : 'lateral';
VIEW            : 'view';
ASC             : 'asc';
DESC            : 'desc';
NULLS           : 'nulls';
FIRST           : 'first';
LAST            : 'last';

INSERT          : 'insert';
OVERWRITE       : 'overwrite';
INTO            : 'into';
VALUES          : 'values';
LOAD            : 'load';
DATA            : 'data';
LOCAL           : 'local';
INPATH          : 'inpath';

CREATE          : 'create';
DROP            : 'drop';
ALTER           : 'alter';
TRUNCATE        : 'truncate';
USE             : 'use';
SHOW            : 'show';
DESCRIBE        : 'describe';
EXPLAIN         : 'explain';
SET             : 'set';

DATABASE        : 'database';
DATABASES       : 'databases';
SCHEMA          : 'schema';
SCHEMAS         : 'schemas';
TABLE           : 'table';
TABLES          : 'tables';
TEMPORARY       : 'temporary';
EXTERNAL        : 'external';
IF              : 'if';
EXISTS          : 'exists';
COMMENT         : 'comment';
LOCATION        : 'location';
DBPROPERTIES    : 'dbproperties';
TBLPROPERTIES   : 'tblproperties';
SERDEPROPERTIES : 'serdeproperties';
PARTITION       : 'partition';
PARTITIONS      : 'partitions';
PARTITIONED     : 'partitioned';
CLUSTERED       : 'clustered';
SORTED          : 'sorted';
BUCKETS         : 'buckets';
ROW             : 'row';
ROWS            : 'rows';
RANGE           : 'range';
FORMAT          : 'format';
DELIMITED       : 'delimited';
FIELDS          : 'fields';
TERMINATED      : 'terminated';
ESCAPED         : 'escaped';
COLLECTION      : 'collection';
ITEMS           : 'items';
KEYS            : 'keys';
LINES           : 'lines';
DEFINED         : 'defined';
SERDE           : 'serde';
STORED          : 'stored';
PURGE           : 'purge';
RESTRICT        : 'restrict';
CASCADE         : 'cascade';
RENAME          : 'rename';
TO              : 'to';
ADD             : 'add';
REPLACE         : 'replace';
COLUMNS         : 'columns';
EXTENDED        : 'extended';
FORMATTED       : 'formatted';
DEPENDENCY      : 'dependency';
AUTHORIZATION   : 'authorization';

// File formats
TEXTFILE        : 'textfile';
SEQUENCEFILE    : 'sequencefile';
ORC             : 'orc';
PARQUET         : 'parquet';
AVRO            : 'avro';
RCFILE          : 'rcfile';
JSONFILE        : 'jsonfile';

// Data types
TINYINT         : 'tinyint';
SMALLINT        : 'smallint';
INT             : 'int';
INTEGER         : 'integer';
BIGINT          : 'bigint';
FLOAT           : 'float';
DOUBLE          : 'double';
BOOLEAN         : 'boolean';
STRING          : 'string';
BINARY          : 'binary';
DATE            : 'date';
TIMESTAMP       : 'timestamp';
DECIMAL         : 'decimal';
VARCHAR         : 'varchar';
CHAR            : 'char';
ARRAY           : 'array';
MAP             : 'map';
STRUCT          : 'struct';

// Expression / Window keywords
AND             : 'and';
OR              : 'or';
NOT             : 'not';
IS              : 'is';
IN              : 'in';
BETWEEN         : 'between';
LIKE            : 'like';
RLIKE           : 'rlike';
REGEXP          : 'regexp';
DIV             : 'div';
CASE            : 'case';
WHEN            : 'when';
THEN            : 'then';
ELSE            : 'else';
END             : 'end';
CAST            : 'cast';
COALESCE        : 'coalesce';
OVER            : 'over';
UNBOUNDED       : 'unbounded';
PRECEDING       : 'preceding';
FOLLOWING       : 'following';
CURRENT         : 'current';
TRUE            : 'true';
FALSE           : 'false';
NULL            : 'null';

// Operators & Punctuation
NULL_SAFE_EQ    : '<=>';
EQ_EQ           : '==';
NEQ             : '!=';
LT_GT           : '<>';
LTE             : '<=';
GTE             : '>=';
CONCAT          : '||';
EQ              : '=';
LT              : '<';
GT              : '>';
PLUS            : '+';
MINUS           : '-';
STAR            : '*';
SLASH           : '/';
PERCENT         : '%';
AMP             : '&';
PIPE            : '|';
CARET           : '^';
TILDE           : '~';
BANG            : '!';
LPAREN          : '(';
RPAREN          : ')';
LBRACKET        : '[';
RBRACKET        : ']';
COMMA           : ',';
DOT             : '.';
SEMICOLON       : ';';
COLON           : ':';

// Literals
DECIMAL_LITERAL
    : [0-9]+ '.' [0-9]* ('e' [+-]? [0-9]+)?
    | '.' [0-9]+ ('e' [+-]? [0-9]+)?
    | [0-9]+ 'e' [+-]? [0-9]+
    ;

INTEGER_LITERAL
    : [0-9]+
    ;

STRING_LITERAL
    : '\'' ( '\\' . | '\'\'' | ~['\\] )* '\''
    | '"' ( '\\' . | '""' | ~["\\] )* '"'
    ;

// Identifiers
BACKTICK_ID
    : '`' ( '``' | ~'`' )+ '`'
    ;

ID
    : [a-z_] [a-z0-9_]*
    ;

// Comments & Whitespace
LINE_COMMENT
    : '--' ~[\r\n]* -> skip
    ;

BLOCK_COMMENT
    : '/*' .*? '*/' -> skip
    ;

WS
    : [ \t\r\n]+ -> skip
    ;
