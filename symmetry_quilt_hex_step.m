function [next, uv] = symmetry_quilt_hex_step(point, parameters, geometry)
%SYMMETRY_QUILT_HEX_STEP Apply one hexagonal-torus quilt-map step.

    if nargin < 3 || isempty(geometry)
        geometry = symmetry_quilt_hex_geometry();
    end
    point = point(:);

    if isreal(parameters.m)
        next = parameters.m * point;
    else
        multiplier = [real(parameters.m), -imag(parameters.m); ...
                      imag(parameters.m),  real(parameters.m)];
        next = multiplier * point;
    end

    firstMode = orbitWaveSum(point, geometry.N, geometry.N);
    next = next + parameters.lambda * firstMode;
    % A quarter-turn in amplitude space preserves rotations and breaks
    % reflections. Appendix C describes the hexagonal omega change only as
    % analogous, so this convention is explicit and tested here.
    next = next + parameters.omega * [-firstMode(2); firstMode(1)];
    next = next + parameters.alpha * ...
        orbitWaveSum(point, geometry.M, geometry.M);

    amplitude = [parameters.beta; parameters.gamma];
    R = geometry.rotation;
    F = geometry.reflection;
    amplitudes = [amplitude, R*amplitude, R^2*amplitude, ...
                  F*amplitude, R*F*amplitude, R^2*F*amplitude];
    next = next + orbitWaveSum(point, geometry.L, amplitudes);

    uv = mod(geometry.latticeInverse * next, 1);
    next = geometry.lattice * uv;
end

function value = orbitWaveSum(point, waveVectors, amplitudes)
    phases = sin(2*pi*(waveVectors.' * point));
    value = amplitudes * phases;
end
