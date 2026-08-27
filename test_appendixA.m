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
        close(result.figure);
    end

    fprintf('appendixA_plot smoke tests passed.\n');
end
