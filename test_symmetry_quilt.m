function test_symmetry_quilt
%TEST_SYMMETRY_QUILT Smoke tests and square-map equivariance checks.

    options = struct('numPoints', 20000, 'burnIn', 1000, ...
        'resolution', 128, 'tiles', 2);

    square = struct('lambda', -0.59, 'alpha', 0.2, 'beta', 0.1, ...
        'gamma', -0.33, 'omega', 0, 'm', 2, 'shift', [0;0]);
    result = symmetry_quilt_density('square', square, options);
    assert(strcmp(result.symmetry, 'D4'));
    assert(result.maxPixelHits > 0);

    point = [0.173;0.419];
    R = [0 -1;1 0];
    S = [1 0;0 -1];
    assert(torusDistance(squareStep(R*point, square), ...
        R*squareStep(point, square)) < 1e-12);
    assert(torusDistance(squareStep(S*point, square), ...
        S*squareStep(point, square)) < 1e-12);

    square.omega = 0.07;
    result = symmetry_quilt_density('square', square, options);
    assert(strcmp(result.symmetry, 'Z4'));
    assert(torusDistance(squareStep(R*point, square), ...
        R*squareStep(point, square)) < 1e-12);
    assert(torusDistance(squareStep(S*point, square), ...
        S*squareStep(point, square)) > 1e-5);

    hexagonal = struct('lambda', 0.1, 'alpha', -0.076, ...
        'beta', -0.6, 'gamma', 0.1, 'omega', 0, 'm', 0);
    result = symmetry_quilt_density('hexagonal', hexagonal, options);
    assert(strcmp(result.symmetry, 'D6'));
    hexagonal.omega = 0.04;
    result = symmetry_quilt_density('hexagonal', hexagonal, options);
    assert(strcmp(result.symmetry, 'Z6'));
    assert(all(size(result.imageData) == [256 256]));

    app = symmetry_quilt_designer(false);
    drawnow;
    assert(isvalid(app.Figure));
    close(app.Figure);
    disp('symmetry_quilt tests passed.');
end

function next = squareStep(point, p)
    x = point(1);
    y = point(2);
    sx = sin(2*pi*x);
    sy = sin(2*pi*y);
    next = p.m * point + p.shift;
    next = next + p.lambda * [sx;sy] + p.omega * [-sy;sx];
    next = next + p.alpha * [sx*cos(2*pi*y);sy*cos(2*pi*x)];
    next = next + p.beta * [sin(4*pi*x);sin(4*pi*y)];
    next = next + p.gamma * [sin(6*pi*x)*cos(4*pi*y); ...
                             sin(6*pi*y)*cos(4*pi*x)];
    next = mod(next, 1);
end

function distance = torusDistance(a, b)
    difference = mod(a - b + 0.5, 1) - 0.5;
    distance = norm(difference);
end
