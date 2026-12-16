function g = rr_fade_dB(X, K_dB)
% Rician power gain in dB (rician_fading_dB.m) for a given scattered draw X.
K = 10^(K_dB/10);
g = 10*log10(abs(sqrt(K/(K+1)) + sqrt(1/(K+1))*X).^2);
end
