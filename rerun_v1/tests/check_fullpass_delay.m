% Why is mean delay higher on the full pass? Splits messages of the 862.1 s runs
% by whether the UE was already linked at the first step after arrival.
addpath(fileparts(fileparts(mfilename('fullpath'))));
for dur = [862.1 865.2]
    c = rr_defaults(); c.dur = dur; a = []; b = []; st = [];
    for r = 1:200
        s = rr_scenario(c,1000,r); g = rr_geometry(c,s.UE_pos); [~,S] = rr_run_scheme(c,s,g,rr_scheme('FRS'));
        k = find(S.ok); w = g.link(S.a0(k)+(s.ue(k)-1)*g.T);
        a = [a; S.d_old(k(w))]; b = [b; S.d_old(k(~w))]; st = [st; s.torig(k(~w))]; %#ok<AGROW>
    end
    fprintf('%.1f s FRS2: linked on arrival n=%d mean %.4f | not yet linked n=%d (%.2f%%) mean wait %.3f s, arrival times %.1f-%.1f s | all %.4f\n', ...
        dur, numel(a), mean(a), numel(b), 100*numel(b)/(numel(a)+numel(b)), mean(b), min(st), max(st), mean([a;b]));
end
