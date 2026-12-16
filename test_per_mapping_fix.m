% test_per_mapping_fix.m
% Unit test for the corrected Doppler-to-PER mapping (per_from_doppler.m).
% No fading, Eb/N0 = 8 dB, delta_f_SCS = 15 kHz, L_bits = 100.
% Tolerance: 0.2 percentage points. Do NOT tune constants to pass.
clc; clear;
EbN0_dB = 8; dfs = 15e3; L = 100; tol_pp = 0.2;
fD   = [0, 500, 950, 1500, 2100, 2500, 4000];
pExp = [1.9, 2.6, 5.3, 15.0, 40.1, 62.6, 99.4];
nfail = 0;
fprintf('%8s %10s %10s %8s %s\n','fD(Hz)','PER(%)','exp(%)','diff','status');
for k = 1:numel(fD)
    p = 100*per_from_doppler(fD(k), EbN0_dB, dfs, L);
    ok = abs(p - pExp(k)) <= tol_pp;
    if ~ok, nfail = nfail + 1; end
    fprintf('%8d %10.3f %10.1f %+8.3f %s\n', fD(k), p, pExp(k), p-pExp(k), ternary(ok));
end

% Monotonicity in |fD|, symmetry, range [0,1]
fgrid = 0:10:7500; % up to epsilon = 0.5 (category range of interest is < 3.76 kHz)
P  = arrayfun(@(f) per_from_doppler(f,  EbN0_dB, dfs, L), fgrid);
Pn = arrayfun(@(f) per_from_doppler(-f, EbN0_dB, dfs, L), fgrid);
mono = all(diff(P) >= -1e-15);
symm = max(abs(P - Pn)) < 1e-15;
rng_ok = all(P >= 0 & P <= 1) && all(Pn >= 0 & Pn <= 1);
fprintf('Non-decreasing in |fD| on 0..7500 Hz : %s\n', ternary(mono));
fprintf('Symmetric PER(f)=PER(-f)            : %s (max |diff| = %.3g)\n', ternary(symm), max(abs(P-Pn)));
fprintf('PER within [0,1]                     : %s\n', ternary(rng_ok));
nfail = nfail + ~mono + ~symm + ~rng_ok;

if nfail == 0
    fprintf('ALL TESTS PASSED\n');
else
    error('test_per_mapping_fix: %d check(s) FAILED', nfail);
end

function s = ternary(ok)
if ok, s = 'PASS'; else, s = 'FAIL'; end
end
