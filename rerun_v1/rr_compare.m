function same = rr_compare(dirA, dirB, items)
% Bit-for-bit comparison of two driver outputs (NaN equals NaN).
same = true;
for it = items(:)'
    a = load(fullfile(dirA,['part_' it{1} '.mat'])); b = load(fullfile(dirB,['part_' it{1} '.mat']));
    f = setdiff(fieldnames(a), {'seconds'});
    for k = 1:numel(f)
        if isfield(a.(f{k}),'V'), e = isequaln(a.(f{k}).V, b.(f{k}).V) && isequaln(a.(f{k}).aux, b.(f{k}).aux);
        else, e = isequaln(a.(f{k}), b.(f{k})); end
        same = same && e;
        if ~e, fprintf('DIFFERS: %s %s\n', it{1}, f{k}); end
    end
    fprintf('%s: %d groups compared\n', it{1}, numel(f));
end
fprintf('BIT-IDENTICAL: %d\n', same);
end
