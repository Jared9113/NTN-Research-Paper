function rr_merge(dirn)
% Collects the part files and all derived statistics into <dirn>/results.mat.
for it = {'R1','R2','R3','R4','R5','R6'}, A.(it{1}) = load(fullfile(dirn,['part_' it{1} '.mat'])); end
R1 = A.R1; R2 = A.R2; m = rr_metric_names(); su = strcmp(m,'succ'); ut = strcmp(m,'util');
% pre-specified comparisons with Holm correction over the whole list
C = {'DAARS','FRS2';'DAARS','FRS3';'DAARS','Threshold';'Threshold','FRS2'}; P = [];
for d = {'30','600','862p1'}
    for k = 1:4, s = rr_paired(R1.(['dur_' d{1}]),C{k,1},R1.(['dur_' d{1}]),C{k,2},'succ'); s.dur = R1.(['dur_' d{1}]).cfg.dur; P = [P s]; end %#ok<AGROW>
end
[ps, o] = sort([P.p]); K = numel(ps); adj = min(1, cummax(ps.*(K:-1:1)));
for k = 1:K, P(o(k)).p_holm = adj(k); end
A.stats.prespecified = P;
% budget-matched FRS
M = [];
for q = R2.mixcal
    id = strrep(num2str(q.dur),'.','p'); D = R1.(['dur_' id]); X = R2.(['mix_' id]);
    e = struct('dur',q.dur,'n',q.n,'q',q.q,'q34',q.q34,'succ',rr_paired(D,'DAARS',X,'FRS-mix','succ'), ...
        'slots',rr_paired(D,'DAARS',X,'FRS-mix','slots_per_gen'),'pag',rr_paired(D,'DAARS',X,'FRS-mix','succ_pag'), ...
        'reg',rr_paired(D,'DAARS',X,'FRS-mix','succ_reg'),'thr',rr_paired(D,'Threshold',X,'FRS-mix','succ')); M = [M e]; %#ok<AGROW>
end
A.stats.budget = M;
% gap to the FRS line (N = 2,3,4,5), per run, on the slot-utilisation axis
for a = {'hold_100km','hold_400km','hold_800km'}
    R = A.R6.(a{1}); f = cellfun(@(x) find(strcmp(R.names,x)), {'FRS2','FRS3','FRS4','FRS5'});
    nS = numel(R.names); G = nan(R.N,nS); G23 = G;
    for r = 1:R.N
        u = R.V(r,f,ut); y = R.V(r,f,su); x = R.V(r,:,ut);
        G(r,:) = R.V(r,:,su) - interp1(u, y, x);                                  % piecewise linear, NaN outside
        G23(r,:) = R.V(r,:,su) - interp1(u(1:2), y(1:2), x, 'linear', 'extrap');  % straight line through N=2,3
    end
    G(:,f) = NaN; G23(:,f) = NaN; A.stats.gap.(a{1}) = G; A.stats.gap23.(a{1}) = G23;
end
A.meta = struct('created',datestr(now,31),'matlab',version,'metrics',{m},'defaults',rr_defaults());
A.r3.status = '0.1 s grid failed the acceptance check; delays rerun on a 1 ms scheduling grid (part R3)';
save(fullfile(dirn,'results.mat'),'-struct','A','-v7');
end
