function check_r3_ms(dirn)
% R3 acceptance on the 1 ms scheduling grid: pooled registration delays at 600 s,
% and the change in success / repetitions against the 0.1 s scheduler (R1, R6).
p = load(fullfile(dirn,'part_R3.mat')); q = load(fullfile(dirn,'part_R1.mat')); h = load(fullfile(dirn,'part_R6.mat'));
fprintf('signature of a uniform delay over one 0.1 s step: mean 0.05000 std %.5f\n', 0.1/sqrt(12));
for g = {'dur_600','spread_600'}
    R = p.(g{1}); ok = true;
    for i = 1:numel(R.names)
        x = []; for r = 1:R.N, x = [x; R.aux(r).pool{i}]; end %#ok<AGROW>
        d = x(:,2); bad = abs(mean(d)-0.05) < 0.005 && abs(std(d)-0.1/sqrt(12)) < 0.003; ok = ok && ~bad;
        fprintf('%-10s %-10s n=%d | mean %.5f std %.5f median %.5f p95 %.5f p99 %.5f max %.5f | signature %d\n', g{1}, R.names{i}, numel(d), mean(d), std(d), median(d), prctile(d,[95 99]), max(d), bad);
    end
    fprintf('ACCEPT R3 %s: %d\n', g{1}, ok);
end
w = [0 0]; nw = {'',''};
for f = fieldnames(p)'
    if ~isfield(p.(f{1}),'V') || strcmp(f{1},'spread_600'), continue; end
    R = p.(f{1}); if isfield(q,f{1}), B = q.(f{1}); else, B = h.(f{1}); end
    for i = 1:numel(R.names)
        j = find(strcmp(B.names,R.names{i})); if isempty(j), continue; end
        d = R.V(:,i,1) - B.V(:,j,1); u = R.V(:,i,5) - B.V(:,j,5);
        if abs(mean(d)) > abs(w(1)), w(1) = mean(d); nw{1} = [f{1} ' ' R.names{i} sprintf(' (+-%.5f)',1.96*std(d)/sqrt(R.N))]; end
        if abs(mean(u)) > abs(w(2)), w(2) = mean(u); nw{2} = [f{1} ' ' R.names{i}]; end
        if strcmp(f{1},'dur_600') || abs(mean(d)) > 5e-4, fprintf('success change %-12s %-22s %+.5f +- %.5f | slots/gen %+.5f\n', f{1}, R.names{i}, mean(d), 1.96*std(d)/sqrt(R.N), mean(u)); end
    end
end
fprintf('LARGEST change in success %+.5f (%s); in slots/generated %+.5f (%s)\n', w(1), nw{1}, w(2), nw{2});
end
