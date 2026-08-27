function test_symmetry_diagnostics
%TEST_SYMMETRY_DIAGNOSTICS Verify Dn/Zn and lattice equivariance metrics.

    icon = struct('lambda', -2.7, 'alpha', 5, 'beta', 1.5, ...
        'gamma', 1, 'omega', 0, 'n', 6);
    diagnostic = symmetry_equivariance_error('icon', icon, ...
        struct('numSamples', 50));
    assert(diagnostic.rotationError < 1e-10);
    assert(diagnostic.reflectionError < 1e-10);

    icon.omega = 0.08;
    diagnostic = symmetry_equivariance_error('icon', icon, ...
        struct('numSamples', 50));
    assert(diagnostic.rotationError < 1e-10);
    assert(diagnostic.reflectionError > 1e-5);

    square = struct('lambda', -0.59, 'alpha', 0.2, 'beta', 0.1, ...
        'gamma', -0.33, 'omega', 0.07, 'm', 2, 'shift', [0;0]);
    diagnostic = symmetry_equivariance_error('square', square, ...
        struct('numSamples', 50));
    assert(diagnostic.rotationError < 1e-10);
    assert(diagnostic.reflectionError > 1e-5);

    hexagonal = struct('lambda', 0.02, 'alpha', -0.1, 'beta', 0.14, ...
        'gamma', 0.052, 'omega', 0, 'm', 0);
    diagnostic = symmetry_equivariance_error('hexagonal', hexagonal, ...
        struct('numSamples', 50));
    assert(diagnostic.rotationError < 1e-10);
    assert(diagnostic.reflectionError < 1e-10);
    disp('symmetry diagnostics tests passed.');
end
