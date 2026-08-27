function test_icon_wedge_sensitivity
%TEST_ICON_WEDGE_SENSITIVITY Fast test for the book-style wedge experiment.

    p = struct('lambda', 2.5, 'alpha', -2.5, 'beta', 0, ...
        'gamma', 0.9, 'omega', 0, 'n', 3);
    options = struct('iterations', [1 2 8], 'resolution', 64, ...
        'viewLimit', 1.0);
    result = icon_wedge_sensitivity(p, options);
    assert(isequal(size(result.wedgeIndex), [64 64 3]));
    assert(numel(result.rgbImages) == 3);
    assert(all(result.wedgeIndex(:) <= 6));
    assert(result.boundedFraction > 0);
    disp('icon wedge-sensitivity tests passed.');
end
