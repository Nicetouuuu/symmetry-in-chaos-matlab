function result = symmetric_icon_density(parameters, userOptions)
%SYMMETRIC_ICON_DENSITY Compute a symmetric-icon visit-density image.
%
%   result = symmetric_icon_density(parameters, options)
%
% Required parameter fields:
%   lambda, alpha, beta, gamma, omega, n
%
% Option fields:
%   initialPoint  Complex initial value (default 0.01 + 0.02i)
%   numPoints     Number of recorded iterates (default 350000)
%   burnIn        Number of transient iterates (default 5000)
%   resolution    Histogram size (default 700)
%   escapeRadius  Orbit escape threshold (default 1e6)
%
% The implemented map is
%   F(z) = (lambda + alpha*z*conj(z) + beta*real(z^n) + i*omega)*z
%          + gamma*conj(z)^(n-1).

    if nargin < 2 || isempty(userOptions)
        userOptions = struct();
    end

    parameters = validateParameters(parameters);
    options = mergeOptions(defaultOptions(), userOptions);

    z = complex(options.initialPoint);
    for k = 1:options.burnIn
        z = iconStep(z, parameters);
        assertBounded(z, options.escapeRadius, k, true);
    end

    points = complex(zeros(options.numPoints, 1));
    for k = 1:options.numPoints
        z = iconStep(z, parameters);
        assertBounded(z, options.escapeRadius, k, false);
        points(k) = z;
    end

    coordinateLimit = max(abs([real(points); imag(points)]));
    if ~(isfinite(coordinateLimit) && coordinateLimit > 0)
        error('symmetric_icon_density:DegenerateOrbit', ...
            'The orbit collapsed to the origin or did not produce a usable image.');
    end
    coordinateLimit = 1.035 * coordinateLimit;

    edges = linspace(-coordinateLimit, coordinateLimit, options.resolution + 1);
    centers = (edges(1:end-1) + edges(2:end)) / 2;
    density = histcounts2(imag(points), real(points), edges, edges);
    imageData = toneMap(density);

    if parameters.omega == 0
        symmetry = sprintf('D_%d', parameters.n);
    else
        symmetry = sprintf('Z_%d', parameters.n);
    end

    result = struct();
    result.parameters = parameters;
    result.options = options;
    result.points = points;
    result.density = density;
    result.imageData = imageData;
    result.centers = centers;
    result.coordinateLimit = coordinateLimit;
    result.symmetry = symmetry;
    result.occupiedPixels = nnz(density);
    result.maxPixelHits = max(density, [], 'all');
end

function next = iconStep(z, p)
    coefficient = p.lambda ...
        + p.alpha * abs(z)^2 ...
        + p.beta * real(z^p.n) ...
        + 1i * p.omega;
    next = coefficient * z + p.gamma * conj(z)^(p.n - 1);
end

function parameters = validateParameters(parameters)
    required = {'lambda','alpha','beta','gamma','omega','n'};
    for k = 1:numel(required)
        name = required{k};
        if ~isfield(parameters, name)
            error('symmetric_icon_density:MissingParameter', ...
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
    validateattributes(parameters.n, {'numeric'}, ...
        {'real','scalar','finite','integer','>=',2,'<=',100}, mfilename, 'n');
    parameters.n = double(parameters.n);
end

function options = defaultOptions()
    options = struct();
    options.initialPoint = 0.01 + 0.02i;
    options.numPoints = 350000;
    options.burnIn = 5000;
    options.resolution = 700;
    options.escapeRadius = 1e6;
end

function options = mergeOptions(defaults, supplied)
    options = defaults;
    suppliedNames = fieldnames(supplied);
    validNames = fieldnames(defaults);
    for k = 1:numel(suppliedNames)
        name = suppliedNames{k};
        if ~ismember(name, validNames)
            error('symmetric_icon_density:UnknownOption', ...
                'Unknown option field "%s".', name);
        end
        options.(name) = supplied.(name);
    end

    validateattributes(options.initialPoint, {'numeric'}, {'scalar','finite'});
    validateattributes(options.numPoints, {'numeric'}, ...
        {'real','scalar','integer','>=',1000,'<=',2e7});
    validateattributes(options.burnIn, {'numeric'}, ...
        {'real','scalar','integer','nonnegative','<=',1e7});
    validateattributes(options.resolution, {'numeric'}, ...
        {'real','scalar','integer','>=',64,'<=',3000});
    validateattributes(options.escapeRadius, {'numeric'}, ...
        {'real','scalar','positive','finite'});
end

function assertBounded(z, escapeRadius, iteration, isTransient)
    if isfinite(real(z)) && isfinite(imag(z)) && abs(z) <= escapeRadius
        return
    end

    if isTransient
        stage = 'transient';
    else
        stage = 'recorded';
    end
    error('symmetric_icon_density:EscapingOrbit', ...
        ['The orbit escaped during the %s stage at iteration %d. ' ...
         'Try another parameter set or initial point.'], stage, iteration);
end

function mapped = toneMap(density)
    mapped = log1p(double(density));
    positive = sort(mapped(mapped > 0));
    if isempty(positive)
        error('symmetric_icon_density:EmptyDensity', ...
            'The orbit did not visit any pixels in the plotting window.');
    end
    clipIndex = max(1, round(0.997 * numel(positive)));
    clipValue = positive(clipIndex);
    mapped = min(mapped, clipValue) / clipValue;
end
