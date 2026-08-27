function test_all_presets()
%TEST_ALL_PRESETS Exercise every row in Tables A.1-A.5 at low resolution.

    iconIds = {'1.1','1.2','1.8','1.13','1.15','1.17a','1.17b','2.3', ...
        '3.5','3.6','3.7','3.11','3.14','3.15','3.16','5.6','5.13', ...
        '5.14-D6','5.14-Z6','5.15','5.16','2.5','3.4','3.9', ...
        '3.12','3.17','5.13-NP'};
    squareIds = {'2.6','2.12','3.20','3.22','3.23','3.26','3.27','3.28', ...
        '3.29','6.1','6.2','6.3'};
    hexIds = {'2.9','2.13','3.32','6.4','6.5','C.8','C.9'};
    fractalIds = {'7.1','7.2','7.4','7.5','7.8(a)','7.8(c)','7.9','7.10', ...
        '7.11','7.13','7.14','7.15','7.16','7.17','7.18','7.19'};

    options = struct('numPoints', 2500, 'burnIn', 1000, ...
        'resolution', 64, 'visible', false);
    runGroup('icon', iconIds, options);
    runGroup('square', squareIds, options);
    runGroup('hex', hexIds, options);
    options.burnIn = 100;
    runGroup('fractal', fractalIds, options);
    fprintf(['All executable Appendix A presets passed. Figure 1.7 was skipped because ' ...
        'the book does not publish its special initial point.\n']);
end

function runGroup(category, ids, options)
    for k = 1:numel(ids)
        fprintf('Testing %-8s %s\n', category, ids{k});
        result = appendixA_plot(category, ids{k}, options);
        assert(any(result.density(:) > 0), 'Density image is empty.');
        assert(all(isfinite(result.density(:))), 'Density image contains non-finite values.');
        close(result.figure);
    end
end
