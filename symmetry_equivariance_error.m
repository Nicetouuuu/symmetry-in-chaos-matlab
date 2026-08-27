function result = symmetry_equivariance_error(category, parameters, userOptions)
%SYMMETRY_EQUIVARIANCE_ERROR Numerically verify rotational/reflectional symmetry.
%
% result = symmetry_equivariance_error('icon', p)
% result = symmetry_equivariance_error('square', p)
% result = symmetry_equivariance_error('hexagonal', p)

    if nargin < 3 || isempty(userOptions)
        userOptions = struct();
    end
    options = struct('numSamples', 200, 'seed', 399, ...
        'omegaConvention', 'equivariant');
    names = fieldnames(userOptions);
    for k = 1:numel(names)
        if ~isfield(options, names{k})
            error('symmetry_equivariance_error:UnknownOption', ...
                'Unknown option "%s".', names{k});
        end
        options.(names{k}) = userOptions.(names{k});
    end
    validateattributes(options.numSamples, {'numeric'}, ...
        {'real','scalar','integer','>=',10,'<=',1e6});
    rng(options.seed, 'twister');

    category = lower(char(string(category)));
    switch category
        case 'icon'
            [rotationError, reflectionError] = iconErrors(parameters, options);
            expected = chooseExpected(parameters.omega, ...
                sprintf('D%d', parameters.n), sprintf('Z%d', parameters.n));
        case {'square','square quilt'}
            [rotationError, reflectionError] = squareErrors(parameters, options);
            expected = chooseExpected(parameters.omega, 'D4', 'Z4');
        case {'hex','hexagonal','hexagonal quilt'}
            [rotationError, reflectionError] = hexErrors(parameters, options);
            if parameters.omega == 0 && isreal(parameters.m)
                expected = 'D6';
            else
                expected = 'Z6';
            end
        otherwise
            error('symmetry_equivariance_error:UnknownCategory', ...
                'Category must be icon, square, or hexagonal.');
    end

    result = struct('category', category, 'expectedSymmetry', expected, ...
        'rotationError', rotationError, 'reflectionError', reflectionError, ...
        'options', options);
end

function [rotationError, reflectionError] = iconErrors(p, options)
    z = 0.8 * rand(options.numSamples, 1) .* ...
        exp(2i*pi*rand(options.numSamples, 1));
    rotation = exp(2i*pi/p.n);
    fz = symmetric_icon_step(z, p);
    rotationError = relativeError( ...
        symmetric_icon_step(rotation*z, p), rotation*fz);
    reflectionError = relativeError( ...
        symmetric_icon_step(conj(z), p), conj(fz));
end

function [rotationError, reflectionError] = squareErrors(p, options)
    rotation = [0 -1; 1 0];
    reflection = [1 0; 0 -1];
    rotationError = 0;
    reflectionError = 0;
    for k = 1:options.numSamples
        point = rand(2,1);
        mapped = symmetry_quilt_square_step(point, p, options.omegaConvention);
        mappedRotation = symmetry_quilt_square_step(rotation*point, p, options.omegaConvention);
        mappedReflection = symmetry_quilt_square_step(reflection*point, p, options.omegaConvention);
        rotationError = max(rotationError, torusDistance(mappedRotation, rotation*mapped));
        reflectionError = max(reflectionError, torusDistance(mappedReflection, reflection*mapped));
    end
end

function [rotationError, reflectionError] = hexErrors(p, options)
    geometry = symmetry_quilt_hex_geometry();
    R = [0.5, -sqrt(3)/2; sqrt(3)/2, 0.5];
    F = geometry.reflection;
    rotationError = 0;
    reflectionError = 0;
    for k = 1:options.numSamples
        point = geometry.lattice * rand(2,1);
        mapped = symmetry_quilt_hex_step(point, p, geometry);
        mappedRotation = symmetry_quilt_hex_step(R*point, p, geometry);
        mappedReflection = symmetry_quilt_hex_step(F*point, p, geometry);
        rotationError = max(rotationError, ...
            hexTorusDistance(mappedRotation, R*mapped, geometry));
        reflectionError = max(reflectionError, ...
            hexTorusDistance(mappedReflection, F*mapped, geometry));
    end
end

function value = relativeError(actual, expected)
    value = max(abs(actual - expected) ./ (1 + abs(expected)), [], 'all');
end

function value = torusDistance(a, b)
    difference = mod(a - b + 0.5, 1) - 0.5;
    value = norm(difference);
end

function value = hexTorusDistance(a, b, geometry)
    difference = geometry.latticeInverse * (a - b);
    difference = mod(difference + 0.5, 1) - 0.5;
    value = norm(difference);
end

function name = chooseExpected(omega, dihedral, cyclic)
    if omega == 0
        name = dihedral;
    else
        name = cyclic;
    end
end
