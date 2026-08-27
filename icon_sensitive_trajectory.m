function result = icon_sensitive_trajectory(parameters, z1, initialSeparation, ...
    directionDegrees, numIterations, escapeRadius)
%ICON_SENSITIVE_TRAJECTORY Iterate two nearby points under a symmetric icon map.
%
%   result = icon_sensitive_trajectory(p, z1, d0, angleDeg, iterations)
%
% The second point is z2 = z1 + d0*exp(1i*angleDeg*pi/180). The standard
% symmetric-icon map is
%   F(z) = (lambda + alpha*|z|^2 + beta*real(z^n) + i*omega)*z
%          + gamma*conj(z)^(n-1).

    if nargin < 6 || isempty(escapeRadius)
        escapeRadius = 1e6;
    end

    parameters = validateParameters(parameters);
    validateattributes(z1, {'numeric'}, {'scalar','finite'}, mfilename, 'z1');
    validateattributes(initialSeparation, {'numeric'}, ...
        {'real','scalar','positive','finite'}, mfilename, 'initialSeparation');
    validateattributes(directionDegrees, {'numeric'}, ...
        {'real','scalar','finite'}, mfilename, 'directionDegrees');
    validateattributes(numIterations, {'numeric'}, ...
        {'real','scalar','integer','>=',1,'<=',100000}, mfilename, 'numIterations');
    validateattributes(escapeRadius, {'numeric'}, ...
        {'real','scalar','positive','finite'}, mfilename, 'escapeRadius');

    z1 = complex(double(z1));
    displacement = initialSeparation * exp(1i*pi*directionDegrees/180);
    z2 = z1 + displacement;
    if z2 == z1
        error('icon_sensitive_trajectory:RoundedSeparation', ...
            ['The requested separation rounded to zero in double precision. ' ...
             'Increase the initial separation.']);
    end

    orbit1 = complex(zeros(numIterations + 1, 1));
    orbit2 = complex(zeros(numIterations + 1, 1));
    orbit1(1) = z1;
    orbit2(1) = z2;

    for k = 1:numIterations
        z1 = symmetric_icon_step(z1, parameters);
        z2 = symmetric_icon_step(z2, parameters);
        assertBounded(z1, escapeRadius, k, 'z1');
        assertBounded(z2, escapeRadius, k, 'z2');
        orbit1(k + 1) = z1;
        orbit2(k + 1) = z2;
    end

    distance = abs(orbit2 - orbit1);
    actualInitialSeparation = distance(1);
    separationFactor = distance / actualInitialSeparation;
    logGrowth = log(max(distance, realmin) / actualInitialSeparation);
    [pairGrowthEstimate, fitRange] = estimateInitialGrowth(distance);
    [lyapunovEstimate, lyapunovHistory] = estimateMaxLyapunov( ...
        parameters, orbit1(1), numIterations, escapeRadius);

    result = struct();
    result.parameters = parameters;
    result.iterations = (0:numIterations).';
    result.orbit1 = orbit1;
    result.orbit2 = orbit2;
    result.distance = distance;
    result.separationFactor = separationFactor;
    result.logGrowth = logGrowth;
    result.initialPoint1 = orbit1(1);
    result.initialPoint2 = orbit2(1);
    result.actualInitialSeparation = actualInitialSeparation;
    result.directionDegrees = directionDegrees;
    result.lyapunovEstimate = lyapunovEstimate;
    result.lyapunovHistory = lyapunovHistory;
    result.pairGrowthEstimate = pairGrowthEstimate;
    result.lyapunovFitRange = fitRange;
    if isfinite(lyapunovEstimate) && lyapunovEstimate > 0
        result.doublingTime = log(2) / lyapunovEstimate;
    else
        result.doublingTime = NaN;
    end
end

function [estimate, fitRange] = estimateInitialGrowth(distance)
    d0 = distance(1);
    candidate = find(distance >= 5*d0 & distance <= 1e-3 & distance > 0);
    if numel(candidate) < 6
        candidate = find(distance > 0);
        candidate = candidate(2:min(numel(candidate), 21));
    end

    if numel(candidate) < 3
        estimate = NaN;
        fitRange = [];
        return
    end

    x = candidate - 1;
    coefficients = polyfit(x, log(distance(candidate)), 1);
    estimate = coefficients(1);
    fitRange = [x(1), x(end)];
end

function [estimate, history] = estimateMaxLyapunov(p, z, numIterations, escapeRadius)
% Benettin-style tangent iteration with per-step renormalization. The
% Jacobian is evaluated by centered finite differences in Cartesian space.
    tangent = [1; 0];
    accumulated = 0;
    history = NaN(numIterations, 1);

    for k = 1:numIterations
        scale = max(1, abs(z));
        h = eps^(1/3) * scale;
        fxPlus = symmetric_icon_step(z + h, p);
        fxMinus = symmetric_icon_step(z - h, p);
        fyPlus = symmetric_icon_step(z + 1i*h, p);
        fyMinus = symmetric_icon_step(z - 1i*h, p);
        derivativeX = (fxPlus - fxMinus) / (2*h);
        derivativeY = (fyPlus - fyMinus) / (2*h);
        jacobian = [real(derivativeX), real(derivativeY); ...
                    imag(derivativeX), imag(derivativeY)];

        tangent = jacobian * tangent;
        stretch = norm(tangent);
        if ~(isfinite(stretch) && stretch > 0)
            estimate = NaN;
            return
        end
        accumulated = accumulated + log(stretch);
        history(k) = accumulated / k;
        tangent = tangent / stretch;

        z = symmetric_icon_step(z, p);
        assertBounded(z, escapeRadius, k, 'Lyapunov orbit');
    end
    estimate = history(end);
end

function parameters = validateParameters(parameters)
    required = {'lambda','alpha','beta','gamma','omega','n'};
    for k = 1:numel(required)
        name = required{k};
        if ~isfield(parameters, name)
            error('icon_sensitive_trajectory:MissingParameter', ...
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
        {'real','scalar','integer','>=',2,'<=',100}, mfilename, 'n');
    parameters.n = double(parameters.n);
end

function assertBounded(z, escapeRadius, iteration, pointName)
    if isfinite(real(z)) && isfinite(imag(z)) && abs(z) <= escapeRadius
        return
    end
    error('icon_sensitive_trajectory:EscapingOrbit', ...
        '%s escaped at iteration %d. Try another point or parameter set.', ...
        pointName, iteration);
end
