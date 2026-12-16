function c = rr_cat(f_Hz, b)
% Residual-Doppler category 1..4 (Clean, Moderate, Severe, Critical).
a = abs(f_Hz)/1e3;
c = 1 + (a >= b(1)) + (a >= b(2)) + (a >= b(3));
end
