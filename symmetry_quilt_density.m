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
            if parameters.omega == 0 && isreal(parameters.m)
                symmetry = 'D6';
            else
                symmetry = 'Z6';
            end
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
        point = symmetry_quilt_square_step(point, p, options.omegaConvention);
    end

    density = zeros(options.resolution, options.resolution);
    for k = 1:options.numPoints
        point = symmetry_quilt_square_step(point, p, options.omegaConvention);
        column = min(options.resolution, floor(point(1)*options.resolution) + 1);
        row = min(options.resolution, floor(point(2)*options.resolution) + 1);
        density(row, column) = density(row, column) + 1;
    end
end

function [density, point] = hexagonalDensity(p, options)
    geometry = symmetry_quilt_hex_geometry();
    point = geometry.lattice * mod(options.initialPoint(:), 1);

    for k = 1:options.burnIn
        [point, ~] = symmetry_quilt_hex_step(point, p, geometry);
    end

    density = zeros(options.resolution, options.resolution);
    for k = 1:options.numPoints
        [point, uv] = symmetry_quilt_hex_step(point, p, geometry);
        column = min(options.resolution, floor(uv(1)*options.resolution) + 1);
        row = min(options.resolution, floor(uv(2)*options.resolution) + 1);
        density(row, column) = density(row, column) + 1;
    end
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

    if strcmp(latticeType, 'square')
        validateattributes(parameters.m, {'numeric'}, ...
            {'real','scalar','finite','integer'}, mfilename, 'm');
        parameters.m = double(parameters.m);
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
        validateattributes(parameters.m, {'numeric'}, ...
            {'scalar','finite'}, mfilename, 'm');
        parameters.m = double(parameters.m);
        if ~isAllowedHexMultiplier(parameters.m)
            error('symmetry_quilt_density:InvalidHexMultiplier', ...
                ['Hexagonal m must be an integer multiple of a sixth root ' ...
                 'of unity.']);
        end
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
    options.omegaConvention = 'equivariant';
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
    convention = lower(char(string(options.omegaConvention)));
    if ~ismember(convention, {'equivariant','strict','book','printed'})
        error('symmetry_quilt_density:InvalidOmegaConvention', ...
            'omegaConvention must be ''equivariant'' or ''book''.');
    end
    options.omegaConvention = convention;
end

function allowed = isAllowedHexMultiplier(value)
    tolerance = 1e-10 * max(1, abs(value));
    allowed = false;
    for exponent = 0:5
        coefficient = value / exp(1i*pi*exponent/3);
        if abs(imag(coefficient)) <= tolerance && ...
                abs(real(coefficient) - round(real(coefficient))) <= tolerance
            allowed = true;
            return
        end
    end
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
