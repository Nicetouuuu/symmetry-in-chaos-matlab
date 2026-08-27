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
    assert(torusDistance(symmetry_quilt_square_step(R*point, square), ...
        R*symmetry_quilt_square_step(point, square)) < 1e-12);
    assert(torusDistance(symmetry_quilt_square_step(S*point, square), ...
        S*symmetry_quilt_square_step(point, square)) < 1e-12);

    square.omega = 0.07;
    result = symmetry_quilt_density('square', square, options);
    assert(strcmp(result.symmetry, 'Z4'));
    assert(torusDistance(symmetry_quilt_square_step(R*point, square), ...
        R*symmetry_quilt_square_step(point, square)) < 1e-12);
    assert(torusDistance(symmetry_quilt_square_step(S*point, square), ...
        S*symmetry_quilt_square_step(point, square)) > 1e-5);
    bookOptions = options;
    bookOptions.omegaConvention = 'book';
    bookResult = symmetry_quilt_density('square', square, bookOptions);
    assert(any(bookResult.density(:) > 0));
    bookDiagnostic = symmetry_equivariance_error('square', square, ...
        struct('numSamples', 30, 'omegaConvention', 'book'));
    assert(bookDiagnostic.rotationError > 1e-5);

    hexagonal = struct('lambda', 0.1, 'alpha', -0.076, ...
        'beta', -0.6, 'gamma', 0.1, 'omega', 0, 'm', 0);
    result = symmetry_quilt_density('hexagonal', hexagonal, options);
    assert(strcmp(result.symmetry, 'D6'));
    hexagonal.omega = 0.04;
    result = symmetry_quilt_density('hexagonal', hexagonal, options);
    assert(strcmp(result.symmetry, 'Z6'));
    assert(all(size(result.imageData) == [256 256]));

    hexagonal.omega = 0;
    hexagonal.m = exp(1i*pi/3);
    result = symmetry_quilt_density('hexagonal', hexagonal, options);
    assert(strcmp(result.symmetry, 'Z6'));
    assert(result.maxPixelHits > 0);

    app = symmetry_quilt_designer(false);
    drawnow;
    assert(isvalid(app.Figure));
    close(app.Figure);
    disp('symmetry_quilt tests passed.');
end

function distance = torusDistance(a, b)
    difference = mod(a - b + 0.5, 1) - 0.5;
    distance = norm(difference);
end
