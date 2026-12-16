function check_r3_delay(dirn)
% R3 acceptance check on pooled registration delays at 600 s.
p = load(fullfile(dirn,'part_R1.mat')); R = p.dur_600; nm = {'FRS2','FRS3','Zone','HARQ','Threshold','DAARS'};
fprintf('uniform over one 0.1 s step: mean 0.0500 std %.4f\n', 0.1/sqrt(12));
for k = 1:numel(nm)
    i = find(strcmp(R.names, nm{k})); x = [];
    for r = 1:R.N, x = [x; R.aux(r).pool{i}]; end %#ok<AGROW>
    fprintf('%-10s n=%d | old mean %.5f std %.5f | 1 ms grid mean %.5f std %.5f med %.5f p95 %.5f | net mean %.5f std %.5f med %.5f p95 %.5f\n', nm{k}, size(x,1), ...
        mean(x(:,1)), std(x(:,1)), mean(x(:,2)), std(x(:,2)), median(x(:,2)), prctile(x(:,2),95), mean(x(:,3)), std(x(:,3)), median(x(:,3)), prctile(x(:,3),95));
end
end
