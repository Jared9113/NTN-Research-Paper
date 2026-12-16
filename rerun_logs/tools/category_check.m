% category_check.m - Supplementary check (NOT a simulation rerun): per-attempt
% success probability by residual-Doppler category, old vs new mapping,
% averaged over the same Rician K=7 dB fading draws (one draw per attempt,
% shared by the attempt's Nrep repetitions, exactly as in simulate_*_run.m)
% and over |fD| uniform within the category. Same random draws for both.
addpath(fileparts(mfilename('fullpath')));
rng(12345);
N = 200000; dfs = 15e3; L = 100; SNR0 = 8; K_dB = 7;
cats = {'Clean',[0 0.95],[1 2]; 'Moderate',[0.95 2.10],[2 3]; 'Severe',[2.10 3.76],[3 4]};
fprintf('CAT %-9s %-16s %9s %9s %9s\n','category','attempt','old','new','new-old');
for c = 1:size(cats,1)
    b = cats{c,2}; f = (b(1) + (b(2)-b(1))*rand(N,1))*1e3;
    fad = zeros(N,1); for i=1:N, fad(i) = rician_fading_dB(K_dB); end
    Po = arrayfun(@(i) per_from_doppler_OLD(f(i), SNR0+fad(i), dfs, L), (1:N)');
    Pn = arrayfun(@(i) per_from_doppler(f(i), SNR0+fad(i), dfs, L), (1:N)');
    fprintf('CAT %-9s %-16s %9.4f %9.4f %+9.4f\n', cats{c,1}, 'mean PER', mean(Po), mean(Pn), mean(Pn)-mean(Po));
    labels = {sprintf('DAARS reg Nrep=%d',cats{c,3}(1)), sprintf('DAARS pag Nrep=%d',cats{c,3}(2)), 'FRS Nrep=2', 'FRS Nrep=3'};
    nr = [cats{c,3}, 2, 3];
    for k = 1:4
        so = mean(1-Po.^nr(k)); sn = mean(1-Pn.^nr(k));
        fprintf('CAT %-9s %-16s %9.4f %9.4f %+9.4f\n', cats{c,1}, labels{k}, so, sn, sn-so);
    end
end
