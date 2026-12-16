function PER = per_from_doppler(fD_residual, EbN0_dB, delta_f_SCS, L_bits)
% Doppler-to-PER mapping for QPSK/OFDM with residual carrier offset.
% fD_residual : RESIDUAL Doppler in Hz (after per-beam pre-compensation).
% EbN0_dB     : per-bit SNR in dB, including any fading draw added by the caller.
% Es/N0 = Eb/N0 + 10*log10(2) dB for QPSK (2 bits per symbol).
% ICI from the carrier offset is treated as additional Gaussian interference:
%   SINR = s^2*EsN0 / (1 + EsN0*(1 - s^2)),   s = sinc(epsilon) = sin(pi*eps)/(pi*eps)
% QPSK BER = 0.5*erfc(sqrt(SINR/2));  PER = 1 - (1 - BER)^L_bits.
epsilon = fD_residual / delta_f_SCS;
if abs(epsilon) < 1e-12
    s = 1;
else
    s = sin(pi*epsilon) / (pi*epsilon);
end
EsN0 = 10^((EbN0_dB + 10*log10(2)) / 10);
SINR = s^2 * EsN0 / (1 + EsN0 * (1 - s^2));
BER  = 0.5 * erfc(sqrt(SINR / 2));
PER  = 1 - (1 - BER)^L_bits;
end
