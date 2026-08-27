function appendixA_demo(outputDirectory)
%APPENDIXA_DEMO Generate one verified example from each formula family.

    if nargin < 1 || isempty(outputDirectory)
        outputDirectory = fullfile(pwd, 'appendixA_output');
    end
    if ~exist(outputDirectory, 'dir')
        mkdir(outputDirectory);
    end

    quick = struct('numPoints', 350000, 'burnIn', 5000, ...
        'resolution', 600, 'visible', false, 'exportDPI', 180);

    quick.savePath = fullfile(outputDirectory, 'icon_1_1_halloween.png');
    result = appendixA_plot('icon', '1.1', quick);
    close(result.figure);

    quick.savePath = fullfile(outputDirectory, 'icon_3_4_gothic_medallion.png');
    result = appendixA_plot('icon', '3.4', quick);
    close(result.figure);

    quick.tiles = 3;
    quick.savePath = fullfile(outputDirectory, 'square_6_1_gyroscopes.png');
    result = appendixA_plot('square', '6.1', quick);
    close(result.figure);

    quick.resolution = 420;
    quick.savePath = fullfile(outputDirectory, 'hex_6_4_sundial_mosaic.png');
    result = appendixA_plot('hex', '6.4', quick);
    close(result.figure);

    quick.resolution = 600;
    quick.tiles = 1;
    quick.burnIn = 100;
    quick.savePath = fullfile(outputDirectory, 'fractal_7_14_snowflake.png');
    result = appendixA_plot('fractal', '7.14', quick);
    close(result.figure);

    fprintf('Five example images were written to:\n  %s\n', outputDirectory);
end
