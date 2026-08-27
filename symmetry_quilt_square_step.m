function next = symmetry_quilt_square_step(point, parameters, omegaConvention)
%SYMMETRY_QUILT_SQUARE_STEP Apply one square-torus quilt-map step.
%
% omegaConvention is either:
%   'equivariant'  90-degree amplitude rotation; preserves Z4 rotations.
%   'book'         Appendix C printed term -omega*(sin(2*pi*y),sin(2*pi*x)).

    if nargin < 3 || isempty(omegaConvention)
        omegaConvention = 'equivariant';
    end

    point = point(:);
    x = point(1);
    y = point(2);
    sx = sin(2*pi*x);
    sy = sin(2*pi*y);

    next = parameters.m * point + parameters.shift;
    next = next + parameters.lambda * [sx; sy];

    switch lower(char(string(omegaConvention)))
        case {'equivariant','strict'}
            next = next + parameters.omega * [-sy; sx];
        case {'book','printed'}
            next = next - parameters.omega * [sy; sx];
        otherwise
            error('symmetry_quilt_square_step:UnknownOmegaConvention', ...
                'omegaConvention must be ''equivariant'' or ''book''.')
    end

    next = next + parameters.alpha * ...
        [sx*cos(2*pi*y); sy*cos(2*pi*x)];
    next = next + parameters.beta * ...
        [sin(4*pi*x); sin(4*pi*y)];
    next = next + parameters.gamma * ...
        [sin(6*pi*x)*cos(4*pi*y); sin(6*pi*y)*cos(4*pi*x)];
    next = mod(next, 1);
end
