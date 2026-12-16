% table1_regen.m - Regenerated Table I with the corrected per_from_doppler.m
% (Eb/N0 = 8 dB nominal, no fading, delta_f_SCS = 15 kHz, L_bits = 100).
% Also prints the OLD mapping's values for comparison.
addpath(fileparts(mfilename('fullpath')));
EbN0_dB = 8; dfs = 15e3; L = 100;
EsN0_dB = EbN0_dB + 10*log10(2);
fk = [0 0.5 1.5 2.5 4.0 0.95 2.10 3.76];
fprintf('NEW: Eb/N0=%.2f dB -> Es/N0=%.4f dB\n', EbN0_dB, EsN0_dB);
fprintf('TABLE1 %7s %7s %12s %12s %12s %10s %10s\n','fD_kHz','eps','SINR_eff_dB','Degrad_dB','BER','PER_%','oldPER_%');
for f = fk
    e = f*1e3/dfs; if e==0, s=1; else, s = sin(pi*e)/(pi*e); end
    EsN0 = 10^(EsN0_dB/10);
    SINR = s^2*EsN0/(1+EsN0*(1-s^2));
    BER = 0.5*erfc(sqrt(SINR/2));
    PER = per_from_doppler(f*1e3, EbN0_dB, dfs, L);
    assert(abs(PER - (1-(1-BER)^L)) < 1e-12);
    % old mapping internals
    D_dB = 10*log10(1 + 10^(8/10)*(1/s^2-1)); oSNR = 8 - D_dB;
    oBER = 0.5*erfc(sqrt(10^(oSNR/10))); oPER = per_from_doppler_OLD(f*1e3, 8, dfs, L);
    fprintf('TABLE1 %7.2f %7.4f %12.3f %12.3f %12.3e %10.2f %10.2f\n', f, e, 10*log10(SINR), EsN0_dB-10*log10(SINR), BER, 100*PER, 100*oPER);
    fprintf('OLDT1  %7.2f %7.4f SNReff=%7.3f D=%6.3f BER=%10.3e PER=%6.2f%%\n', f, e, oSNR, D_dB, oBER, 100*oPER);
end
