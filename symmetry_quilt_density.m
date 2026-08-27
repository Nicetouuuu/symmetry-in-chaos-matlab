function result = symmetry_quilt_density(latticeType, parameters, userOptions)
%SYMMETRY_QUILT_DENSITY Compute a square or hexagonal chaos-quilt image.
%
%   result = symmetry_quilt_density(latticeType, parameters, options)
%
% latticeType is 'square' or 'hexagonal'. Required parameter fields are
% lambda, alpha, beta, gamma, omega, and the integer m. Square quilts also
% use shift = [0;0] or [0.5;0.5].
%
% Option fields:
%   initialPoint  Unit-cell coordinates [u0;v0] (default [0.173;0.419])
%   numPoints     Number of recorded iterates (default 350000)
%   burnIn        Number of transient iterates (default 5000)
%   resolution    Histogram resolution of one cell (default 500)
%   tiles         Number of repeated cells in each direction (default 3)
%
% The omega terms are implemented as 90-degree rotations of the first
% Fourier modes. This preserves Z4/Z6 rotational symmetry while breaking
% reflectional symmetry.

    if nargin < 3 || isempty(userOptions)
        userOptions = struct();
    end

    latticeType = normalizeLatticeType(latticeType);
    parameters = validateParameters(latticeType, parameters);
    options = mergeOptions(defaultOptions(), userOptions);

    switch latticeType
        case 'square'
            [density, finalPoint] = squareDensity(parameters, options);
            symmetry = chooseSymmetry(parameters.omega, 'D4', 'Z4');
        case 'hexagonal'
            [density, finalPoint] = hexagonalDensity(parameters, options);
            symmetry = chooseSymmetry(parameters.omega, 'D6', 'Z6');
    end

    tiledDensity = repmat(density, options.tiles, options.tiles);
    imageData = toneMap(tiledDensity);
    pixelCount = size(tiledDensity, 1);
    centers = ((0:pixelCount-1) + 0.5) / options.resolution;

    result = struct();
    result.latticeType = latticeType;
    result.parameters = parameters;
    result.options = options;
    result.density = density;
    result.imageData = imageData;
    result.centers = centers;
    result.finalPoint = finalPoint;
    result.symmetry = symmetry;
    result.occupiedPixels = nnz(density);
    result.maxPixelHits = max(density, [], 'all');
end

function [density, point] = squareDensity(p, options)
    point = mod(options.initialPoint(:), 1);

    for k = 1:options.burnIn
        point = squareStep(point, p);
    end

    u = zeros(options.numPoints, 1);
    v = zeros(options.numPoints, 1);
    for k = 1:options.numPoints
        point = squareStep(point, p);
        u(k) = point(1);
        v(k) = point(2);
    end

    edges = linspace(0, 1, options.resolution + 1);
    density = histcounts2(v, u, edges, edges);
end

function next = squareStep(point, p)
    x = point(1);
    y = point(2);
    sx = sin(2*pi*x);
    sy = sin(2*pi*y);

    next = p.m * point + p.shift;
    next = next + p.lambda * [sx; sy];
    next = next + p.omega * [-sy; sx];
    next = next + p.alpha * [sx*cos(2*pi*y); sy*cos(2*pi*x)];
    next = next + p.beta * [sin(4*pi*x); sin(4*pi*y)];
    next = next + p.gamma * [sin(6*pi*x)*cos(4*pi*y); ...
                             sin(6*pi*y)*cos(4*pi*x)];
    next = mod(next, 1);
end

function [density, point] = hexagonalDensity(p, options)
    lattice = [1, 0.5; 0, sqrt(3)/2];
    latticeInverse = inv(lattice);
    point = lattice * mod(options.initialPoint(:), 1);
    waves = makeHexWaves();

    for k = 1:options.burnIn
        [point, ~] = hexagonalStep(point, p, waves, lattice, latticeInverse);
    end

    u = zeros(options.numPoints, 1);
    v = zeros(options.numPoints, 1);
    for k = 1:options.numPoints
        [point, uv] = hexagonalStep(point, p, waves, lattice, latticeInverse);
        u(k) = uv(1);
        v(k) = uv(2);
    end

    edges = linspace(0, 1, options.resolution + 1);
    density = histcounts2(v, u, edges, edges);
end

function [next, uv] = hexagonalStep(point, p, waves, lattice, latticeInverse)
    next = p.m * point;

    firstMode = orbitWaveSum(point, waves.N, waves.N);
    next = next + p.lambda * firstMode;
    next = next + p.omega * [-firstMode(2); firstMode(1)];
    next = next + p.alpha * orbitWaveSum(point, waves.M, waves.M);

    amplitude = [p.beta; p.gamma];
    R = waves.rotation;
    F = waves.reflection;
    amplitudes = [amplitude, R*amplitude, R^2*amplitude, ...
                  F*amplitude, R*F*amplitude, R^2*F*amplitude];
    next = next + orbitWaveSum(point, waves.L, amplitudes);

    uv = mod(latticeInverse * next, 1);
    next = lattice * uv;
end

function waves = makeHexWaves()
    R = [-0.5, -sqrt(3)/2; sqrt(3)/2, -0.5];
    F = [1, 0; 0, -1];
    N = [1; -1/sqrt(3)];
    M = [2; 0];
    L = [3; 1/sqrt(3)];

    waves.rotation = R;
    waves.reflection = F;
    waves.N = [N, R*N, R^2*N];
    waves.M = [M, R*M, R^2*M];
    waves.L = [L, R*L, R^2*L, F*L, R*F*L, R^2*F*L];
end

function value = orbitWaveSum(point, waveVectors, amplitudes)
    phases = sin(2*pi*(waveVectors.' * point));
    value = amplitudes * phases;
end

function latticeType = normalizeLatticeType(latticeType)
    latticeType = lower(strtrim(char(string(latticeType))));
    switch latticeType
        case {'square','square quilt','正方形'}
            latticeType = 'square';
        case {'hex','hexagonal','hexagonal quilt','六角形','六角晶格'}
            latticeType = 'hexagonal';
        otherwise
            error('symmetry_quilt_density:UnknownLattice', ...
                'latticeType must be ''square'' or ''hexagonal''.');
    end
end

function parameters = validateParameters(latticeType, parameters)
    required = {'lambda','alpha','beta','gamma','omega','m'};
    for k = 1:numel(required)
        name = required{k};
        if ~isfield(parameters, name)
            error('symmetry_quilt_density:MissingParameter', ...
                'Missing parameter field "%s".', name);
        end
    end

    realNames = {'lambda','alpha','beta','gamma','omega'};
    for k = 1:numel(realNames)
        name = realNames{k};
        validateattributes(parameters.(name), {'numeric'}, ...
            {'real','scalar','finite'}, mfilename, name);
        parameters.(name) = double(parameters.(name));
    end

    validateattributes(parameters.m, {'numeric'}, ...
        {'real','scalar','finite','integer'}, mfilename, 'm');
    parameters.m = double(parameters.m);

    if strcmp(latticeType, 'square')
        if ~isfield(parameters, 'shift')
            parameters.shift = [0;0];
        end
        validateattributes(parameters.shift, {'numeric'}, ...
            {'real','vector','numel',2,'finite'}, mfilename, 'shift');
        parameters.shift = parameters.shift(:);
        allowed = isequal(parameters.shift, [0;0]) || ...
                  isequal(parameters.shift, [0.5;0.5]);
        if ~allowed
            error('symmetry_quilt_density:InvalidShift', ...
                'Square-quilt shift must be [0;0] or [0.5;0.5].');
        end
    else
        parameters.shift = [0;0];
    end
end

function options = defaultOptions()
    options = struct();
    options.initialPoint = [0.173;0.419];
    options.numPoints = 350000;
    options.burnIn = 5000;
    options.resolution = 500;
    options.tiles = 3;
end

function options = mergeOptions(defaults, supplied)
    options = defaults;
    suppliedNames = fieldnames(supplied);
    validNames = fieldnames(defaults);
    for k = 1:numel(suppliedNames)
        name = suppliedNames{k};
        if ~ismember(name, validNames)
            error('symmetry_quilt_density:UnknownOption', ...
                'Unknown option field "%s".', name);
        end
        options.(name) = supplied.(name);
    end

    validateattributes(options.initialPoint, {'numeric'}, ...
        {'real','vector','numel',2,'finite'});
    options.initialPoint = options.initialPoint(:);
    validateattributes(options.numPoints, {'numeric'}, ...
        {'real','scalar','integer','>=',1000,'<=',2e7});
    validateattributes(options.burnIn, {'numeric'}, ...
        {'real','scalar','integer','nonnegative','<=',1e7});
    validateattributes(options.resolution, {'numeric'}, ...
        {'real','scalar','integer','>=',64,'<=',2500});
    validateattributes(options.tiles, {'numeric'}, ...
        {'real','scalar','integer','>=',1,'<=',8});
end

function symmetry = chooseSymmetry(omega, dihedralName, cyclicName)
    if omega == 0
        symmetry = dihedralName;
    else
        symmetry = cyclicName;
    end
end

function mapped = toneMap(density)
    mapped = log1p(double(density));
    positive = sort(mapped(mapped > 0));
    if isempty(positive)
        error('symmetry_quilt_density:EmptyDensity', ...
            'The orbit did not visit any histogram pixels.');
    end
    clipIndex = max(1, round(0.997 * numel(positive)));
    clipValue = positive(clipIndex);
    mapped = min(mapped, clipValue) / clipValue;
end
