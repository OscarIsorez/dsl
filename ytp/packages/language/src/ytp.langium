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
interface ReturnStatement extends Statement {
    value?: Expression
}

interface QuantityLiteral extends Expression {
    value: NumberLiteral
    type: @UnitType
}
interface NumberLiteral extends Expression {
    value: Decimal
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
    calls: @FunctionDecl
    arguments: Expression[]
}
interface SensorRead extends Expression {
    sensor: SensorKind
}

type Decimal = number;
type MovementDirection = "forward" | "backward" | "left" | "right";
type RotationDirection = "clockwise" | "counterclockwise";
type UnitSymbol = "mm" | "cm" | "ms" | "s" | "mm/s" | "cm/s";
type BinaryOperator = "+" | "-" | "*" | "/" | "<" | "<=" | ">" | ">=" | "==" | "!=" | "&&" | "||";
type SensorKind = "timestamp" | "distanceAhead";



entry Program returns Program:
    'program' '{'
        (functions+=FunctionDecl)*
    '}';

FunctionDecl returns FunctionDecl:
    'function' name=ID '(' (parameters+=Parameter (',' parameters+=Parameter)*)? ')' ':' returnType=Type
        body=Block;

Parameter returns Parameter:
    name=ID ':' type=Type;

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
    Movement | Rotation | SpeedSetting | VariableDeclaration | Assignment | Loop | Conditional | CallStatement | ReturnStatement;

Movement returns Movement:
    'move' direction=MovementDirection distance=Expression ';';

Rotation returns Rotation:
    'rotate' direction=RotationDirection angle=Expression ';';

SpeedSetting returns SpeedSetting:
    'setSpeed' speed=Expression ';';

VariableDeclaration returns VariableDeclaration:
    'var' name=ID ':' type=Type ('=' initializer=Expression)? ';';

Assignment returns Assignment:
    'assign' writes=[Variable:ID] '=' value=Expression ';';

Loop returns Loop:
    'while' condition=Expression body=Block;

Conditional returns Conditional:
    'if' condition=Expression then=Block (else=Block)?;

CallStatement returns CallStatement:
    'call' call=FunctionCall ';';

ReturnStatement returns ReturnStatement:
    'return' value=Expression?;

Expression returns Expression:
    OrExpression;

OrExpression returns Expression:
    AndExpression ({BinaryExpression.left=current} operator='||' right=AndExpression)*;

AndExpression returns Expression:
    EqualityExpression ({BinaryExpression.left=current} operator='&&' right=EqualityExpression)*;

EqualityExpression returns Expression:
    ComparisonExpression ({BinaryExpression.left=current} operator=('==' | '!=') right=ComparisonExpression)*;

ComparisonExpression returns Expression:
    AdditiveExpression ({BinaryExpression.left=current} operator=('<' | '<=' | '>' | '>=') right=AdditiveExpression)*;

AdditiveExpression returns Expression:
    MultiplicativeExpression ({BinaryExpression.left=current} operator=('+' | '-') right=MultiplicativeExpression)*;

MultiplicativeExpression returns Expression:
    PrimaryExpression ({BinaryExpression.left=current} operator=('*' | '/') right=PrimaryExpression)*;

PrimaryExpression returns Expression:
    QuantityLiteral | NumberLiteral | BooleanLiteral | VariableReference | FunctionCall | SensorRead | '(' Expression ')';

QuantityLiteral returns QuantityLiteral:
    value=NumberLiteral type=[UnitType:UnitSymbol];

NumberLiteral returns NumberLiteral:
    value=DECIMAL;

BooleanLiteral returns BooleanLiteral:
    value=BOOLEAN;

VariableReference returns VariableReference:
    refersTo=[Variable:ID];

FunctionCall returns FunctionCall:
    calls=[FunctionDecl:ID] '(' (arguments+=Expression (',' arguments+=Expression)*)? ')';

SensorRead returns SensorRead:
    sensor=SensorKind;

SensorKind returns SensorKind:
    'timestamp' | 'distanceAhead';

MovementDirection returns MovementDirection:
    'forward' | 'backward' | 'left' | 'right';

RotationDirection returns RotationDirection:
    'clockwise' | 'counterclockwise';

UnitSymbol returns UnitSymbol:
    'mm' | 'cm' | 'ms' | 's' | 'mm/s' | 'cm/s';

Variable returns Variable:
    Parameter | VariableDeclaration;

hidden terminal WS: /\s+/;
terminal ID: /[_a-zA-Z][\w_]*/;
terminal DECIMAL returns number: /[0-9]+(\.[0-9]+)?/;
terminal BOOLEAN returns boolean: /true|false/;

hidden terminal ML_COMMENT: /\/\*[\s\S]*?\*\//;
hidden terminal SL_COMMENT: /\/\/[^\n\r]*/;



