import type { AstNode, ValidationAcceptor, ValidationChecks } from 'langium';
import {
    isBinaryExpression,
    isBooleanLiteral,
    isBooleanType,
    isConditional,
    isLoop,
    isNumberLiteral,
    isNumberType,
    isProgram,
    isReturnStatement,
    isSensorRead,
    isStringLiteral,
    isUnitExpression,
    isUnitType,
    isVariableReference,
    isVoidType,
} from './generated/ast.js';
import type { YtpAstType } from './generated/ast.js';
import type { YtpServices } from './ytp-module.js';

const RESERVED_FUNCTION_NAMES = new Set(['setSpeed', 'getTimestamp', 'getDistance']);
const FORBIDDEN_NAME_PATTERNS: readonly RegExp[] = [/forbidden/i];
const CAMEL_CASE_NAME_PATTERN = /^[a-z][A-Za-z0-9]*$/;

/**
 * Register custom validation checks.
 */
export function registerValidationChecks(services: YtpServices) {
    const registry = services.validation.ValidationRegistry;
    const validator = services.validation.YtpValidator;
    const checks: ValidationChecks<YtpAstType> = {
        Variable: validator.checkVariable,
        FunctionCall: [validator.checkFunctionCallisDefined],
        FunctionDecl: [
            validator.checkFunctionName,
            validator.checkReservedFunctionName,
            validator.checkUniqueFunctionNames,
            validator.checkFunctionReturnType,
        ],
    };
    registry.register(checks, validator);
}

/**
 * Implementation of custom validations.
 */
export class YtpValidator {


    checkVariable(variable: YtpAstType['Variable'], accept: ValidationAcceptor): void {
        this.checkName(variable.name, 'Variable', variable, accept);
    }



    checkReservedFunctionName(functionDecl: YtpAstType['FunctionDecl'], accept: ValidationAcceptor): void {
        if (RESERVED_FUNCTION_NAMES.has(functionDecl.name)) {
            accept('error', `Function name '${functionDecl.name}' is reserved.`, { node: functionDecl });
        }
    }

    checkUniqueFunctionNames(functionDecl: YtpAstType['FunctionDecl'], accept: ValidationAcceptor): void {
        const functionName = functionDecl.name;
        const duplicateFunctions = functionDecl.$container.functions.filter(func => func.name === functionName);
        if (duplicateFunctions.length > 1) {
            accept('error', `Function name '${functionName}' is not unique.`, { node: functionDecl });
        }
    }
    checkFunctionReturnType(functionDecl: YtpAstType['FunctionDecl'], accept: ValidationAcceptor): void {
        const expectedType = this.getTypeName(functionDecl.returnType);
        const returnStatements = this.getReturnStatements(functionDecl.body);

        for (const returnStatement of returnStatements) {
            if (!returnStatement.value) {
                if (expectedType !== 'void') {
                    accept('error', `Function '${functionDecl.name}' must return a value of type '${expectedType}'.`, { node: returnStatement });
                }
                continue;
            }

            if (expectedType === 'void') {
                accept('error', `Void function '${functionDecl.name}' cannot return a value.`, { node: returnStatement });
                continue;
            }

            const actualType = this.getExpressionType(returnStatement.value);
            if (actualType && actualType !== expectedType) {
                accept('error', `Return type '${actualType}' does not match function return type '${expectedType}'.`, { node: returnStatement });
            }
        }
    }

    private getReturnStatements(block: YtpAstType['Block']): YtpAstType['ReturnStatement'][] {
        const returnStatements: YtpAstType['ReturnStatement'][] = [];

        for (const statement of block.statements) {
            if (isReturnStatement(statement)) {
                returnStatements.push(statement);
            } else if (isConditional(statement)) {
                returnStatements.push(...this.getReturnStatements(statement.then));
                if (statement.else) {
                    returnStatements.push(...this.getReturnStatements(statement.else));
                }
            } else if (isLoop(statement)) {
                returnStatements.push(...this.getReturnStatements(statement.body));
            }
        }

        return returnStatements;
    }

    private getExpressionType(expression: YtpAstType['Expression']): string | undefined {
        if (isNumberLiteral(expression)) {
            return 'number';
        }
        if (isBooleanLiteral(expression)) {
            return 'boolean';
        }
        if (isStringLiteral(expression)) {
            return 'string';
        }
        if (isUnitExpression(expression)) {
            return `unit:${expression.type}`;
        }
        if (isVariableReference(expression)) {
            const variable = expression.refersTo.ref;
            return variable ? this.getTypeName(variable.type) : undefined;
        }
        if (isSensorRead(expression)) {
            return 'number';
        }
        if (isBinaryExpression(expression)) {
            const operator = expression.operator;
            if (['<', '<=', '>', '>=', '==', '!=', '&&', '||'].includes(operator)) {
                return 'boolean';
            }

            const leftType = this.getExpressionType(expression.left);
            const rightType = this.getExpressionType(expression.right);
            if (leftType === rightType && (operator === '+' || operator === '-')) {
                return leftType;
            }
            if (leftType === 'number' && rightType === 'number') {
                return 'number';
            }
        }
        return undefined;
    }

    private getTypeName(type: YtpAstType['Type']): string {
        if (isNumberType(type)) {
            return 'number';
        }
        if (isBooleanType(type)) {
            return 'boolean';
        }
        if (isVoidType(type)) {
            return 'void';
        }
        if (isUnitType(type)) {
            return `unit:${type.symbol}`;
        }
        return 'unknown';
    }

    checkFunctionCallisDefined(functionCall: YtpAstType['FunctionCall'], accept: ValidationAcceptor): void {
        const functionName = functionCall.refersTo.ref?.name;
        const program = this.getProgram(functionCall);

        if (!functionName) {
            accept('error', `Function call does not refer to a valid function.`, { node: functionCall });
            return;
        }
        if (program && !RESERVED_FUNCTION_NAMES.has(functionName) &&
            !program.functions.some(func => func.name === functionName)) {
            accept('error', `Function '${functionName}' is not defined.`, { node: functionCall });
        }
    }

    checkFunctionName(functionDecl: YtpAstType['FunctionDecl'], accept: ValidationAcceptor): void {
        this.checkName(functionDecl.name, 'Function', functionDecl, accept);
    }

    private checkName(
        name: string,
        kind: 'Variable' | 'Function',
        node: YtpAstType['Variable'] | YtpAstType['FunctionDecl'],
        accept: ValidationAcceptor,
    ): void {
        for (const pattern of FORBIDDEN_NAME_PATTERNS) {
            pattern.lastIndex = 0;
            if (pattern.test(name)) {
                accept('error', `${kind} name '${name}' is forbidden by pattern '${pattern}'.`, { node });
            }
        }

        if (!CAMEL_CASE_NAME_PATTERN.test(name)) {
            accept('warning', `${kind} name '${name}' should use camelCase.`, { node });
        }
    }

    private getProgram(node: AstNode | undefined): YtpAstType['Program'] | undefined {
        while (node) {
            if (isProgram(node)) {
                return node;
            }
            node = node.$container;
        }
        return undefined;
    }
}