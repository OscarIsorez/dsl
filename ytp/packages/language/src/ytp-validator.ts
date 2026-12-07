import type { ValidationAcceptor, ValidationChecks } from 'langium';
import type { YtpAstType } from './generated/ast.js';
import type { YtpServices } from './ytp-module.js';

/**
 * Register custom validation checks.
 */
export function registerValidationChecks(services: YtpServices) {
    const registry = services.validation.ValidationRegistry;
    const validator = services.validation.YtpValidator;
    const checks: ValidationChecks<YtpAstType> = {
        Variable: validator.checkVariable,
    };
    registry.register(checks, validator);
}

/**
 * Implementation of custom validations.
 */
export class YtpValidator {

    

    checkVariable(variable: YtpAstType['Variable'], accept: ValidationAcceptor): void {
        if (variable.name === 'forbidden') {
            accept('error', `Variable name '${variable.name}' is forbidden.`, { node: variable });
        }
    }

}
