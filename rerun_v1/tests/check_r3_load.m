% Where does the DAARS delay at the highest load come from? 1 ms grid, 200 runs.
here = fileparts(fileparts(mfilename('fullpath'))); addpath(here);
a = load(fullfile(here,'results','part_R3.mat')); c = a.load_8.cfg; D = c.daars; D.win = 0;
for s = [rr_scheme('FRS') rr_scheme('DAARS') rr_scheme('DAARS','daars',D,'name','DAARS no window boost')]
    d = []; l = [];
    for r = 1:200
        q = rr_scenario(c,1000,r); g = rr_geometry(c,q.UE_pos); [~,X] = rr_run_scheme(c,q,g,s);
        d = [d; X.d_ms(X.ok)]; l = [l; q.torig(X.ok) > c.dur-30]; %#ok<AGROW>
    end
    l = l > 0; fprintf('LOAD %-22s all %.4f s | arrivals before the last 30 s %.4f s (p95 %.4f) | last 30 s %.3f s (p95 %.3f)\n', s.name, mean(d), mean(d(~l)), prctile(d(~l),95), mean(d(l)), prctile(d(l),95));
end
