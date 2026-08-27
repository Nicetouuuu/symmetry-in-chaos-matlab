function result = icon_wedge_sensitivity(parameters, userOptions)
%ICON_WEDGE_SENSITIVITY Color initial pixels by a later iterate's wedge.
%
% This implements the experiment illustrated in Figures 5.2-5.5: split the
% plane into 2*n wedges and color each initial pixel according to the wedge
% occupied after the requested iteration counts.

    if nargin < 2 || isempty(userOptions)
        userOptions = struct();
    end
    options = defaultOptions();
    names = fieldnames(userOptions);
    for k = 1:numel(names)
        if ~isfield(options, names{k})
            error('icon_wedge_sensitivity:UnknownOption', ...
                'Unknown option "%s".', names{k});
        end
        options.(names{k}) = userOptions.(names{k});
    end
    validateattributes(options.resolution, {'numeric'}, ...
        {'real','scalar','integer','>=',32,'<=',2000});
    validateattributes(options.iterations, {'numeric'}, ...
        {'real','vector','nonempty','integer','positive','<=',10000});
    validateattributes(options.viewLimit, {'numeric'}, ...
        {'real','scalar','positive','finite'});

    iterations = unique(double(options.iterations(:).'));
    coordinates = linspace(-options.viewLimit, options.viewLimit, options.resolution);
    [x, y] = meshgrid(coordinates, coordinates);
    z = complex(x, y);
    active = true(size(z));
    wedgeIndex = zeros(options.resolution, options.resolution, numel(iterations), 'uint16');
    palette = hsv(2 * parameters.n);
    rgbImages = cell(size(iterations));
    outputIndex = 1;

    for step = 1:max(iterations)
        z(active) = symmetric_icon_step(z(active), parameters);
        active = active & isfinite(real(z)) & isfinite(imag(z)) ...
            & abs(z) <= options.escapeRadius;
        if step == iterations(outputIndex)
            indices = zeros(size(z), 'uint16');
            angles = mod(angle(z(active)), 2*pi);
            indices(active) = uint16(floor(angles/(pi/parameters.n)) + 1);
            wedgeIndex(:,:,outputIndex) = indices;
            rgbImages{outputIndex} = colorize(indices, palette);
            outputIndex = outputIndex + 1;
            if outputIndex > numel(iterations)
                break
            end
        end
    end

    result = struct('parameters', parameters, 'options', options, ...
        'iterations', iterations, 'coordinates', coordinates, ...
        'wedgeIndex', wedgeIndex, 'rgbImages', {rgbImages}, ...
        'palette', palette, 'boundedFraction', nnz(active)/numel(active));
end

function options = defaultOptions()
    options = struct('iterations', [1 2 8 60 120], 'resolution', 500, ...
        'viewLimit', 1.2, 'escapeRadius', 1e6);
end

function rgb = colorize(indices, palette)
    rgb = zeros([size(indices), 3]);
    for k = 1:size(palette, 1)
        mask = indices == k;
        for channel = 1:3
            layer = rgb(:,:,channel);
            layer(mask) = palette(k, channel);
            rgb(:,:,channel) = layer;
        end
    end
end
