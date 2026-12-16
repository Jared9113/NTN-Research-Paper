function rr_paper_set(N, src, out)
% rr_paper_set(200,'results','results_paper')
% One consistent result set for the paper: every cell on the 1 ms scheduling grid.
% R1 and R6 cells already exist in part_R3 (same seeds); the rest is run here.
BASE = 1000; BASE_CAL = 500000; if ~exist(out,'dir'), mkdir(out); end
p = gcp('nocreate'); if isempty(p), parpool('local', 4); end
r3 = load(fullfile(src,'part_R3.mat')); r6 = load(fullfile(src,'part_R6.mat'));
save(fullfile(out,'part_R3.mat'),'-struct','r3','-v7');
t0 = tic; A = struct(); B = struct();
for f = fieldnames(r3)'
    if strncmp(f{1},'hold_',5), B.(f{1}) = r3.(f{1}); B.(f{1}).aux = r6.(f{1}).aux;    % category shares do not depend on the grid
    elseif ~any(strcmp(f{1},{'spread_600','seconds'})), A.(f{1}) = r3.(f{1}); end
end
g = rr_groups('R1',[]); g = g(strcmp({g.id},'dur_600')); g.cfg.grid = '1ms';
g.schemes = g.schemes(~contains({g.schemes.name},'orig-order'));
A.dur_600 = stamp(rr_run_group(g, N, BASE)); n = numel(g.schemes);
for i = 1:n, j = strcmp(r3.dur_600.names, g.schemes(i).name); assert(isequaln(A.dur_600.V(:,i,:), r3.dur_600.V(:,j,:))); end
A.seconds = toc(t0); B.seconds = 0; save(fullfile(out,'part_R1.mat'),'-struct','A','-v7'); save(fullfile(out,'part_R6.mat'),'-struct','B','-v7');
for it = {'R2','R4','R5'}
    t0 = tic; P = struct(); q = [];
    if strcmp(it{1},'R2'), q = rr_calibrate_mix(N, BASE_CAL, '1ms'); P.mixcal = q; end
    for G = rr_groups(it{1}, q), G.cfg.grid = '1ms'; P.(G.id) = stamp(rr_run_group(G, N, BASE)); end
    P.seconds = toc(t0); save(fullfile(out,['part_' it{1} '.mat']),'-struct','P','-v7'); fprintf('PAPER %s %.1f s\n', it{1}, P.seconds);
end
end
function R = stamp(R), R.seconds = NaN; R.date = datestr(now,31); end
