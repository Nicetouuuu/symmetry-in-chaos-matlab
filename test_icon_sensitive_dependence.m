function test_icon_sensitive_dependence
%TEST_ICON_SENSITIVE_DEPENDENCE Smoke tests for the nearby-orbit experiment.

    p = struct('lambda', -2.7, 'alpha', 5, 'beta', 1.5, ...
        'gamma', 1, 'omega', 0, 'n', 6);
    z1 = -0.2663785920993562 + 0.1539823295034087i;
    result = icon_sensitive_trajectory(p, z1, 1e-9, 0.37*180/pi, 80);

    assert(numel(result.orbit1) == 81);
    assert(numel(result.orbit2) == 81);
    assert(abs(result.distance(1) - 1e-9) < 1e-14);
    assert(result.distance(41) > 1e-4);
    assert(result.distance(81) > 0.1);
    assert(result.lyapunovEstimate > 0);
    assert(result.pairGrowthEstimate > 0);
    assert(numel(result.lyapunovHistory) == 80);

    app = icon_sensitive_dependence_designer(false);
    drawnow;
    assert(isvalid(app.Figure));
    assert(isvalid(app.IconAxes));
    assert(isvalid(app.DistanceAxes));
    assert(isvalid(app.IterationSelector));
    close(app.Figure);

    disp('icon sensitive-dependence tests passed.');
end
