function PER = rr_per(f, EbN0_dB, df, L)
% Vectorised copy of per_from_doppler.m (Eqs. 11-13); equality is checked in
% tests/test_equivalence.m.
e = f/df; s = ones(size(e)); k = abs(e) >= 1e-12;
s(k) = sin(pi*e(k))./(pi*e(k));
Es = 10.^((EbN0_dB + 10*log10(2))/10);
SINR = s.^2.*Es./(1 + Es.*(1 - s.^2));
PER = 1 - (1 - 0.5*erfc(sqrt(SINR/2))).^L;
end
