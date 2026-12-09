grammar Ytp

interface Program {
    functions: FunctionDecl[]
    types: Type[]
}

interface FunctionDecl {
    name: string
    parameters: Parameter[]
    body: Block
    returnType: Type
}

interface Parameter extends Variable {
}

interface Block {
    statements: Statement[]
}

interface Statement {
}
interface Expression {
}

interface Variable {
    name: string
    type: Type
}

interface Type {
}
interface UnitType extends Type {
    symbol: UnitSymbol
}
interface NumberType extends Type {
}
interface BooleanType extends Type {
}
interface VoidType extends Type {
}

interface Movement extends Statement {
    direction: MovementDirection
    distance: Expression
}
interface Rotation extends Statement {
    direction: RotationDirection
    angle: Expression
}
interface SpeedSetting extends Statement {
    speed: Expression
}
interface VariableDeclaration extends Statement, Variable {
    initializer?: Expression
}
interface Assignment extends Statement {
    value: Expression
    writes: @Variable
}
interface Loop extends Statement {
    condition: Expression
    body: Block
}
interface Conditional extends Statement {
    condition: Expression
    then: Block
    else?: Block
}
interface CallStatement extends Statement {
    call: FunctionCall
}
interface PrintStatement extends Statement {
    value: Expression
}
interface ReturnStatement extends Statement {
    value?: Expression
}

interface UnitExpression extends Expression {
    value: Expression
    type: UnitSymbol
}
interface NumberLiteral extends Expression {
    value: Decimal
}
interface StringLiteral extends Expression {
    value: string
}
interface BooleanLiteral extends Expression {
    value: boolean
}
interface VariableReference extends Expression {
    refersTo: @Variable
}
interface BinaryExpression extends Expression {
    operator: BinaryOperator
    left: Expression
    right: Expression
}
interface FunctionCall extends Expression {
    refersTo: @FunctionDecl
    arguments: Expression[]
}
interface SensorRead extends Expression {
    sensor: SensorKind
}

type Decimal = number;
type MovementDirection = "Forward" | "Backward" | "Left" | "Right";
type RotationDirection = "Clockwise" | "Counterclockwise";
type UnitSymbol = "mm" | "cm" | "ms" | "s" | "mm/s" | "cm/s";
type BinaryOperator = "+" | "-" | "*" | "/" | "<" | "<=" | ">" | ">=" | "==" | "!=" | "&&" | "||";
type OrOperator = "||";
type AndOperator = "&&";
type EqualityOperator = "==" | "!=";
type ComparisonOperator = "<" | "<=" | ">" | ">=";
type AdditiveOperator = "+" | "-";
type MultiplicativeOperator = "*" | "/";
type SensorKind = "timestamp" | "distanceAhead";



entry Program returns Program:
    'program' '{'
        (functions+=FunctionDecl)*
    '}';

FunctionDecl returns FunctionDecl:
    'f'  returnType=Type name=ID '(' (parameters+=Parameter (',' parameters+=Parameter)*)? ')' 
        body=Block;

Parameter returns Parameter:
    (type=Type name=ID | name=ID ':' type=Type);

Block returns Block:
    '{' statements+=Statement* '}';

Type returns Type:
    UnitType | NumberType | BooleanType | VoidType;

UnitType returns UnitType:
    'unit' symbol=UnitSymbol;

NumberType returns NumberType:
    {NumberType} 'number';

BooleanType returns BooleanType:
    {BooleanType} 'boolean';

VoidType returns VoidType:
    {VoidType} 'void';


Statement returns Statement:
    Movement | Rotation | SpeedSetting | VariableDeclaration | Assignment | Loop | Conditional | CallStatement | PrintStatement | ReturnStatement;

Movement returns Movement:
    'move' direction=MovementDirection distance=Expression ';'?;

Rotation returns Rotation:
    'rotate' direction=RotationDirection angle=Expression ';'?;

SpeedSetting returns SpeedSetting:
    'setSpeed' '(' speed=Expression ')' ';'?;

VariableDeclaration returns VariableDeclaration:
    'var' (type=Type name=ID | name=ID ':' type=Type) ('=' initializer=Expression)? ';'?;

Assignment returns Assignment:
    'assign' writes=[Variable:ID] '=' value=Expression ';'?;

Loop returns Loop:
    ('while' | 'loop') condition=Expression body=Block;

Conditional returns Conditional:
    'if' condition=Expression then=Block ('else' else=Block)?;

CallStatement returns CallStatement:
    call=FunctionCall ';'?;

PrintStatement returns PrintStatement:
    'print' '(' value=Expression ')' ';'?;

ReturnStatement returns ReturnStatement:
    'return' value=Expression? ';'?;

Expression returns Expression:
    OrExpression;

OrExpression returns Expression:
    AndExpression ({BinaryExpression.left=current} operator=OrOperator right=AndExpression)*;

AndExpression returns Expression:
    EqualityExpression ({BinaryExpression.left=current} operator=AndOperator right=EqualityExpression)*;

EqualityExpression returns Expression:
    ComparisonExpression ({BinaryExpression.left=current} operator=EqualityOperator right=ComparisonExpression)*;

ComparisonExpression returns Expression:
    AdditiveExpression ({BinaryExpression.left=current} operator=ComparisonOperator right=AdditiveExpression)*;

AdditiveExpression returns Expression:
    MultiplicativeExpression ({BinaryExpression.left=current} operator=AdditiveOperator right=MultiplicativeExpression)*;

MultiplicativeExpression returns Expression:
    PrimaryExpression ({BinaryExpression.left=current} operator=MultiplicativeOperator right=PrimaryExpression)*;

OrOperator returns OrOperator:
    '||';

AndOperator returns AndOperator:
    '&&';

EqualityOperator returns EqualityOperator:
    '==' | '!=';

ComparisonOperator returns ComparisonOperator:
    '<' | '<=' | '>' | '>=';

AdditiveOperator returns AdditiveOperator:
    '+' | '-';

MultiplicativeOperator returns MultiplicativeOperator:
    '*' | '/';

PrimaryExpression returns Expression:
    UnitExpression | NumberLiteral | StringLiteral | BooleanLiteral | FunctionCall | VariableReference | SensorRead | '(' Expression ')';

UnitExpression returns UnitExpression:
    value=(NumberLiteral | FunctionCall | VariableReference) 'in'? type=UnitSymbol;

NumberLiteral returns NumberLiteral:
    value=DECIMAL;

StringLiteral returns StringLiteral:
    value=STRING;

BooleanLiteral returns BooleanLiteral:
    value=BOOLEAN;

VariableReference returns VariableReference:
    refersTo=[Variable:ID];

FunctionCall returns FunctionCall:
    refersTo=[FunctionDecl:ID] '(' (arguments+=Expression (',' arguments+=Expression)*)? ')';

SensorRead returns SensorRead:
    sensor=SensorKind;

SensorKind returns SensorKind:
    'timestamp' | 'distanceAhead';

MovementDirection returns MovementDirection:
    'Forward' | 'Backward' | 'Left' | 'Right';

RotationDirection returns RotationDirection:
    'Clockwise' | 'Counterclockwise';

UnitSymbol returns UnitSymbol:
    'mm' | 'cm' | 'ms' | 's' | 'mm/s' | 'cm/s';

Variable returns Variable:
    Parameter | VariableDeclaration;

hidden terminal WS: /\s+/;
terminal DECIMAL returns number: /[0-9]+(\.[0-9]+)?/;
terminal STRING returns string: /"(\\.|[^"\\])*"/;
terminal BOOLEAN returns boolean: /true|false/;
terminal ID: /[_a-zA-Z][\w_]*/;

hidden terminal ML_COMMENT: /\/\*[\s\S]*?\*\//;
hidden terminal SL_COMMENT: /\/\/[^\n\r]*/;



