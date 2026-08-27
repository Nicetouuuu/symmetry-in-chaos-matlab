function geometry = symmetry_quilt_hex_geometry()
%SYMMETRY_QUILT_HEX_GEOMETRY Shared lattice and Fourier-wave geometry.

    geometry.lattice = [1, 0.5; 0, sqrt(3)/2];
    geometry.latticeInverse = inv(geometry.lattice);
    geometry.rotation = [-0.5, -sqrt(3)/2; sqrt(3)/2, -0.5];
    geometry.reflection = [1, 0; 0, -1];

    N = [1; -1/sqrt(3)];
    M = [2; 0];
    L = [3; 1/sqrt(3)];
    R = geometry.rotation;
    F = geometry.reflection;
    geometry.N = [N, R*N, R^2*N];
    geometry.M = [M, R*M, R^2*M];
    geometry.L = [L, R*L, R^2*L, F*L, R*F*L, R^2*F*L];
end
