function test_appendixA()
%TEST_APPENDIXA Fast smoke tests for all four rendering paths.

    options = struct('numPoints', 12000, 'burnIn', 500, ...
        'resolution', 96, 'visible', false);

    cases = {
        'icon', '1.1';
        'icon', '3.4';
        'square', '6.1';
        'hex', '6.4';
        'fractal', '7.14'
    };

    for k = 1:size(cases, 1)
        result = appendixA_plot(cases{k,1}, cases{k,2}, options);
        assert(any(result.density(:) > 0), 'Density image is empty.');
        assert(all(isfinite(result.density(:))), 'Density image contains non-finite values.');
        assert(all(isfinite(result.imageData(:))), 'Mapped image contains non-finite values.');
        close(result.figure);
    end

    probabilityOptions = options;
    probabilityOptions.colorMode = 'probability-classes';
    result = appendixA_plot('fractal', '7.18', probabilityOptions);
    assert(isequal(size(result.imageData), [96 96 3]));
    assert(isequal(size(result.classDensity), [96 96 2]));
    assert(numel(result.groupProbabilities) == 8);
    assert(abs(result.groupProbabilities(2) / result.groupProbabilities(1) - 2) < 1e-12);
    close(result.figure);

    bandOptions = options;
    bandOptions.colorMode = 'book-bands';
    result = appendixA_plot('icon', '1.1', bandOptions);
    assert(all(result.imageData(:) >= 0 & result.imageData(:) <= 1));
    close(result.figure);

    fprintf('appendixA_plot smoke tests passed.\n');
end
