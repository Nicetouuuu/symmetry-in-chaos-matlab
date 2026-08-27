function next = symmetric_icon_step(z, parameters)
%SYMMETRIC_ICON_STEP Apply one standard or nonpolynomial icon-map step.
%
% Standard map:
%   F(z) = (lambda + alpha*|z|^2 + beta*real(z^n) + i*omega)*z
%          + gamma*conj(z)^(n-1)
%
% Nonpolynomial map (parameters.formula = 'nonpolynomial'):
%   the i*omega term is replaced by
%   delta*|z|*real((z/|z|)^(n*p)).

    radial = abs(z);
    coefficient = parameters.lambda ...
        + parameters.alpha .* radial.^2 ...
        + parameters.beta .* real(z.^parameters.n);

    formula = 'standard';
    if isfield(parameters, 'formula') && ~isempty(parameters.formula)
        formula = lower(char(string(parameters.formula)));
    end

    switch formula
        case 'standard'
            coefficient = coefficient + 1i * parameters.omega;
        case {'nonpolynomial','non-poly','nonpoly'}
            nonPolynomial = zeros(size(z));
            nonzero = radial > 0;
            unitDirection = z(nonzero) ./ radial(nonzero);
            nonPolynomial(nonzero) = parameters.delta .* radial(nonzero) .* ...
                real(unitDirection.^(parameters.n * parameters.p));
            coefficient = coefficient + nonPolynomial;
        otherwise
            error('symmetric_icon_step:UnknownFormula', ...
                'Unknown icon formula "%s".', formula);
    end

    next = coefficient .* z + parameters.gamma .* conj(z).^(parameters.n - 1);
end
